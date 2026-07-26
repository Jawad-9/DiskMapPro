unit uScanEngine;

interface

uses
  System.SysUtils, System.Classes,
  uScanSummary,
  uFolderInfo,
  uScanResult;

type
  // Shared control + progress state for one scan. Lives for the duration
  // of a scan and is the ONLY channel between the UI thread and the scan
  // thread.
  //
  // THREADING CONTRACT (deliberately minimal):
  //   Flags (FCancelled, FPaused):
  //     written by the UI thread (Cancel/PauseScan/ResumeScan),
  //     read by the scan thread (in the walker loop).
  //     A Boolean read/write is atomic on all Windows targets, so no lock.
  //
  //   Progress counters (FFilesScanned, FFoldersScanned):
  //     written by the scan thread (incremented during the walk),
  //     read by the UI thread (via a polling timer, for display only).
  //     On Win32 an Int64 read is not atomic, so a read could in theory be
  //     torn for a single 150ms display frame, then self-correct on the
  //     next poll. That is cosmetically harmless for a progress number and
  //     avoids any locking. The AUTHORITATIVE counts come from the finished
  //     TScanSummary after the thread has terminated, which is fully safe.
  //
  //   No callbacks, no Synchronize, no Queue. The UI polls; the thread scans.
  TScanContext = class
  private
    FCancelled: Boolean;
    FPaused: Boolean;
    FFilesScanned: Int64;
    FFoldersScanned: Int64;
  public
    constructor Create;

    // Called by the UI thread.
    procedure Cancel;
    procedure PauseScan;
    procedure ResumeScan;

    // Called by the scan thread as it walks.
    procedure IncFiles;
    procedure IncFolders;

    property Cancelled: Boolean read FCancelled;
    property Paused: Boolean read FPaused;

    // Read by the UI thread for the live progress display.
    property FilesScanned: Int64 read FFilesScanned;
    property FoldersScanned: Int64 read FFoldersScanned;
  end;

  // The scan engine.
  //
  // Phase 5: Scan returns a TScanResult holding the raw filesystem model
  //   and the scan summary. Single-pass traversal.
  // Phase 8/12: after the walk, hands the tree to TStatisticsEngine for
  //   recursive stats and top-N lists. Pure in-memory, no disk I/O.
  // Polish (Commit A): the walker now checks the context's Cancel/Pause
  //   flags and updates its progress counters as it goes.
  //
  // Never touches VCL, TreeView, or ListView.
  TScanEngine = class
  private
    FSummary: TScanSummary;
    FContext: TScanContext;
    procedure ScanDirectory(const APath: string; AFolder: TFolderInfo;
      ADepth: Integer);
    procedure ProcessFile(const AParentPath: string; AParentFolder: TFolderInfo;
      const ASearchRec: TSearchRec);
    procedure ProcessFolder(const AParentPath: string; AParentFolder: TFolderInfo;
      const ASearchRec: TSearchRec; ADepth: Integer);
    function IsReparsePoint(const ASearchRec: TSearchRec): Boolean;
    function IsDotEntry(const AName: string): Boolean;
    // Blocks while the context is paused, returning when resumed or
    // cancelled. Returns immediately if not paused.
    procedure HandlePause;
  public
    function Scan(const ARootPath: string; AContext: TScanContext = nil): TScanResult;
  end;

  TScanThread = class(TThread)
  private
    FEngine: TScanEngine;
    FContext: TScanContext;
    FRootPath: string;
    FScanResult: TScanResult;
  protected
    procedure Execute; override;
  public
    constructor Create(const ARootPath: string);
    destructor Destroy; override;
    function DetachResult: TScanResult;

    // Exposed so the UI can drive Pause/Resume/Cancel and poll progress.
    property Context: TScanContext read FContext;
  end;

implementation

uses
  Winapi.Windows,
  System.Diagnostics,
  uFileInfo,
  uStatisticsEngine;

{ TScanContext }

constructor TScanContext.Create;
begin
  inherited;
  FCancelled := False;
  FPaused := False;
  FFilesScanned := 0;
  FFoldersScanned := 0;
end;

procedure TScanContext.Cancel;
begin
  FCancelled := True;
  // If paused when cancelled, clearing Paused lets the walker's pause loop
  // exit so it can notice the cancel and unwind.
  FPaused := False;
end;

procedure TScanContext.PauseScan;
begin
  FPaused := True;
end;

procedure TScanContext.ResumeScan;
begin
  FPaused := False;
end;

procedure TScanContext.IncFiles;
begin
  Inc(FFilesScanned);
end;

procedure TScanContext.IncFolders;
begin
  Inc(FFoldersScanned);
end;

{ TScanEngine }

function TScanEngine.IsDotEntry(const AName: string): Boolean;
begin
  Result := (AName = '.') or (AName = '..');
end;

function TScanEngine.IsReparsePoint(const ASearchRec: TSearchRec): Boolean;
begin
  Result := (ASearchRec.FindData.dwFileAttributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0;
end;

procedure TScanEngine.HandlePause;
// While paused, sleep in short slices re-checking the flag. Exits when the
// UI resumes (FPaused cleared) or cancels (Cancel also clears FPaused).
// A crude sleep-loop is intentional: no condition variables, no extra
// synchronization primitives, matching the "conservative threading" goal.
begin
  if FContext = nil then Exit;
  while FContext.Paused do
  begin
    Sleep(50);
    if FContext.Cancelled then Exit;
  end;
end;

procedure TScanEngine.ProcessFile(const AParentPath: string;
  AParentFolder: TFolderInfo; const ASearchRec: TSearchRec);
var
  FullPath: string;
  FileObj: TFileInfo;
begin
  Inc(FSummary.TotalFiles);
  Inc(FSummary.TotalBytes, ASearchRec.Size);
  if ASearchRec.Size > FSummary.LargestFileSize then
  begin
    FullPath := IncludeTrailingPathDelimiter(AParentPath) + ASearchRec.Name;
    FSummary.LargestFileSize := ASearchRec.Size;
    FSummary.LargestFileName := FullPath;
  end;

  FileObj := TFileInfo.Create(
    AParentFolder,
    AParentPath,
    ASearchRec.Name,
    ASearchRec.Size,
    ASearchRec.TimeStamp,
    ASearchRec.Attr);
  AParentFolder.AddFile(FileObj);

  // Progress counter for the live display.
  if FContext <> nil then
    FContext.IncFiles;
end;

procedure TScanEngine.ProcessFolder(const AParentPath: string;
  AParentFolder: TFolderInfo; const ASearchRec: TSearchRec; ADepth: Integer);
var
  SubPath: string;
  SubFolder: TFolderInfo;
begin
  if IsReparsePoint(ASearchRec) then
  begin
    Inc(FSummary.SkippedFolders);
    Exit;
  end;

  Inc(FSummary.TotalFolders);

  SubPath := IncludeTrailingPathDelimiter(AParentPath) + ASearchRec.Name;
  SubFolder := TFolderInfo.Create(AParentFolder, SubPath, ASearchRec.Name);
  AParentFolder.AddChildFolder(SubFolder);

  if FContext <> nil then
    FContext.IncFolders;

  ScanDirectory(SubPath, SubFolder, ADepth + 1);
end;

procedure TScanEngine.ScanDirectory(const APath: string; AFolder: TFolderInfo;
  ADepth: Integer);
const
  MAX_DEPTH = 40;
var
  SearchRec: TSearchRec;
  FindResult: Integer;
  SearchPattern: string;
begin
  if ADepth > MAX_DEPTH then
  begin
    Inc(FSummary.SkippedFolders);
    Exit;
  end;

  // Cancellation / pause checkpoint at the top of each directory. Cheap
  // (one Boolean test in the common case) and frequent enough that Stop
  // feels responsive without being so tight it slows the scan.
  if FContext <> nil then
  begin
    if FContext.Paused then
      HandlePause;
    if FContext.Cancelled then Exit;
  end;

  SearchPattern := IncludeTrailingPathDelimiter(APath) + '*';
  try
    FindResult := FindFirst(SearchPattern, faAnyFile, SearchRec);
    try
      while FindResult = 0 do
      begin
        // Also honor cancellation within a large directory so Stop doesn't
        // have to wait for a huge folder to finish enumerating.
        if (FContext <> nil) and FContext.Cancelled then Break;

        if not IsDotEntry(SearchRec.Name) then
        begin
          if (SearchRec.Attr and faDirectory) <> 0 then
            ProcessFolder(APath, AFolder, SearchRec, ADepth)
          else
            ProcessFile(APath, AFolder, SearchRec);
        end;
        FindResult := FindNext(SearchRec);
      end;
    finally
      System.SysUtils.FindClose(SearchRec);
    end;
  except
    on E: Exception do
      Inc(FSummary.AccessDeniedCount);
  end;
end;

function TScanEngine.Scan(const ARootPath: string;
  AContext: TScanContext = nil): TScanResult;
var
  Stopwatch: TStopwatch;
  RootFolder: TFolderInfo;
  RootName: string;
  StatsEngine: TStatisticsEngine;
  WasCancelled: Boolean;
begin
  FContext := AContext;
  FSummary.Reset;
  FSummary.RootPath := ARootPath;

  Result := TScanResult.Create;

  RootName := ExtractFileName(ExcludeTrailingPathDelimiter(ARootPath));
  if RootName = '' then
    RootName := ARootPath;
  RootFolder := TFolderInfo.Create(nil, ARootPath, RootName);
  Result.SetRootFolder(RootFolder);

  Stopwatch := TStopwatch.StartNew;
  try
    try
      if not DirectoryExists(ARootPath) then
      begin
        FSummary.Completed := False;
        Exit;
      end;

      ScanDirectory(ARootPath, RootFolder, 0);

      WasCancelled := (FContext <> nil) and FContext.Cancelled;

      if WasCancelled then
      begin
        // Cancelled: skip the statistics passes entirely (they'd waste time
        // on data we're about to throw away) and mark not-completed. The
        // caller discards the whole result.
        FSummary.Completed := False;
      end
      else
      begin
        StatsEngine := TStatisticsEngine.Create;
        try
          StatsEngine.Compute(RootFolder);
          StatsEngine.ComputeTopFiles(RootFolder, Result.Statistics);
          StatsEngine.ComputeTopFolders(RootFolder, Result.Statistics);
        finally
          StatsEngine.Free;
        end;
        FSummary.Completed := True;
      end;
    except
      on E: Exception do
        FSummary.Completed := False;
    end;
  finally
    Stopwatch.Stop;
    FSummary.ElapsedSeconds := Stopwatch.Elapsed.TotalSeconds;
    Result.Summary := FSummary;
  end;
end;

{ TScanThread }

constructor TScanThread.Create(const ARootPath: string);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FRootPath := ARootPath;
  FContext := TScanContext.Create;
  FEngine := TScanEngine.Create;
  FScanResult := nil;
end;

destructor TScanThread.Destroy;
begin
  FScanResult.Free;
  FEngine.Free;
  FContext.Free;
  inherited;
end;

function TScanThread.DetachResult: TScanResult;
begin
  Result := FScanResult;
  FScanResult := nil;
end;

procedure TScanThread.Execute;
begin
  FScanResult := FEngine.Scan(FRootPath, FContext);
end;

end.
