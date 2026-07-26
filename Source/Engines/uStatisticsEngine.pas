unit uStatisticsEngine;

interface

uses
  System.Generics.Collections,
  uFileInfo,
  uFolderInfo,
  uStatisticsResult;

const
  // Default number of items to keep in the "largest" lists.
  // Later this becomes a Settings value; the public API stays the same.
  DEFAULT_TOP_N = 100;

type
  // Computes analytics over an already-built scan tree.
  //
  // ARCHITECTURE:
  //   Works purely on the in-memory model. Never touches disk. Called AFTER
  //   TScanEngine has built the tree.
  //
  //   Compute (Phase 8): fills recursive statistics on each folder.
  //   ComputeTopFiles/ComputeTopFolders (Phase 12): fill top-N lists.
  //
  //   Future analytics belong here too - extension breakdowns, duplicate
  //   detection, oldest/newest, empty-folder detection.
  TStatisticsEngine = class
  private
    procedure ComputeFolderRecursive(AFolder: TFolderInfo;
      out ASize: Int64; out AFileCount, AFolderCount: Int64);

    // Recursive traversal helpers for the top-N methods. Each just walks
    // the tree pushing weak references into the target list.
    procedure CollectAllFiles(AFolder: TFolderInfo;
      ACollector: TList<TFileInfo>);
    procedure CollectAllFolders(AFolder: TFolderInfo;
      ACollector: TList<TFolderInfo>);
  public
    // Phase 8: populates RecursiveSize / RecursiveFileCount / RecursiveFolderCount
    // on every folder in the tree.
    procedure Compute(ARoot: TFolderInfo);

    // Phase 12: populates AStatistics.TopFiles with weak references to the
    // N largest TFileInfo objects across the whole tree, sorted descending
    // by Size. Existing contents of the list are replaced.
    procedure ComputeTopFiles(ARoot: TFolderInfo;
      AStatistics: TStatisticsResult; ATopN: Integer = DEFAULT_TOP_N);

    // Phase 12: populates AStatistics.TopFolders with weak references to the
    // N largest TFolderInfo objects across the whole tree, sorted descending
    // by RecursiveSize. Existing contents of the list are replaced.
    //
    // The root folder itself is included in the candidate set. If the user
    // scanned an entire drive, the root will typically be the top entry.
    procedure ComputeTopFolders(ARoot: TFolderInfo;
      AStatistics: TStatisticsResult; ATopN: Integer = DEFAULT_TOP_N);
  end;

implementation

uses
  System.Generics.Defaults;

// ============================================================================
// Phase 8 - Compute recursive statistics
// ============================================================================

procedure TStatisticsEngine.ComputeFolderRecursive(AFolder: TFolderInfo;
  out ASize: Int64; out AFileCount, AFolderCount: Int64);
var
  FileEntry: TFileInfo;
  ChildFolder: TFolderInfo;
  ChildSize: Int64;
  ChildFileCount, ChildFolderCount: Int64;
begin
  ASize := 0;
  AFileCount := 0;
  AFolderCount := 0;

  for FileEntry in AFolder.Files do
  begin
    Inc(ASize, FileEntry.Size);
    Inc(AFileCount);
  end;

  for ChildFolder in AFolder.ChildFolders do
  begin
    ComputeFolderRecursive(ChildFolder, ChildSize, ChildFileCount, ChildFolderCount);
    Inc(ASize, ChildSize);
    Inc(AFileCount, ChildFileCount);
    Inc(AFolderCount, 1 + ChildFolderCount);
  end;

  AFolder.SetRecursiveStats(ASize, AFileCount, AFolderCount);
end;

procedure TStatisticsEngine.Compute(ARoot: TFolderInfo);
var
  RootSize: Int64;
  RootFileCount, RootFolderCount: Int64;
begin
  if not Assigned(ARoot) then Exit;
  ComputeFolderRecursive(ARoot, RootSize, RootFileCount, RootFolderCount);
end;

// ============================================================================
// Phase 12 - Top-N largest files and folders
// ============================================================================

procedure TStatisticsEngine.CollectAllFiles(AFolder: TFolderInfo;
  ACollector: TList<TFileInfo>);
// Post-order traversal collecting every file reference into ACollector.
// Pointer copies only - no allocation cost per file.
var
  FileEntry: TFileInfo;
  ChildFolder: TFolderInfo;
begin
  for FileEntry in AFolder.Files do
    ACollector.Add(FileEntry);
  for ChildFolder in AFolder.ChildFolders do
    CollectAllFiles(ChildFolder, ACollector);
end;

procedure TStatisticsEngine.CollectAllFolders(AFolder: TFolderInfo;
  ACollector: TList<TFolderInfo>);
// Includes AFolder itself, then all descendants.
var
  ChildFolder: TFolderInfo;
begin
  ACollector.Add(AFolder);
  for ChildFolder in AFolder.ChildFolders do
    CollectAllFolders(ChildFolder, ACollector);
end;

procedure TStatisticsEngine.ComputeTopFiles(ARoot: TFolderInfo;
  AStatistics: TStatisticsResult; ATopN: Integer = DEFAULT_TOP_N);
// Full traversal, sort descending by size, keep top N. Chosen for
// simplicity over a streaming heap-based top-N: for portfolio-scale
// scans (~1M files) this completes in well under a second and the code
// stays trivially auditable.
var
  AllFiles: TList<TFileInfo>;
  I, Limit: Integer;
begin
  AStatistics.TopFiles.Clear;
  if not Assigned(ARoot) then Exit;

  AllFiles := TList<TFileInfo>.Create;
  try
    CollectAllFiles(ARoot, AllFiles);

    // Descending by Size. CompareValue in Generics.Defaults returns
    // -1/0/1 like a standard comparator, so we swap A/B for descending.
    AllFiles.Sort(TComparer<TFileInfo>.Construct(
      function(const A, B: TFileInfo): Integer
      begin
        if B.Size > A.Size then Result := 1
        else if B.Size < A.Size then Result := -1
        else Result := 0;
      end));

    Limit := ATopN;
    if AllFiles.Count < Limit then
      Limit := AllFiles.Count;
    for I := 0 to Limit - 1 do
      AStatistics.TopFiles.Add(AllFiles[I]);
  finally
    AllFiles.Free;
  end;
end;

procedure TStatisticsEngine.ComputeTopFolders(ARoot: TFolderInfo;
  AStatistics: TStatisticsResult; ATopN: Integer = DEFAULT_TOP_N);
var
  AllFolders: TList<TFolderInfo>;
  I, Limit: Integer;
begin
  AStatistics.TopFolders.Clear;
  if not Assigned(ARoot) then Exit;

  AllFolders := TList<TFolderInfo>.Create;
  try
    CollectAllFolders(ARoot, AllFolders);

    // Descending by RecursiveSize.
    AllFolders.Sort(TComparer<TFolderInfo>.Construct(
      function(const A, B: TFolderInfo): Integer
      begin
        if B.RecursiveSize > A.RecursiveSize then Result := 1
        else if B.RecursiveSize < A.RecursiveSize then Result := -1
        else Result := 0;
      end));

    Limit := ATopN;
    if AllFolders.Count < Limit then
      Limit := AllFolders.Count;
    for I := 0 to Limit - 1 do
      AStatistics.TopFolders.Add(AllFolders[I]);
  finally
    AllFolders.Free;
  end;
end;

end.
