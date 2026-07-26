unit MainForm;

interface

uses
  Winapi.Windows, Winapi.Messages, Winapi.ShellAPI, Winapi.CommCtrl,
  System.SysUtils, System.Classes, System.Generics.Collections,
  System.Generics.Defaults, System.IOUtils, System.Diagnostics,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.Menus,
  Vcl.ComCtrls, Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.FileCtrl,
  uDriveInfo, uFileSystemService,
  uScanSummary, uFileInfo, uFolderInfo, uScanResult, uStatisticsResult,
  uScanEngine,
  uShellIcons, uFormatting, uComparators, uExportEngine, uSearchEngine,
  ExportDialog;

type
  // ListView display modes.
  //   vmFolderView     - contents of the selected tree folder
  //   vmLargestFiles   - top-N files across the scan
  //   vmLargestFolders - top-N folders across the scan
  //   vmSearchResults  - matches for the current search query
  TViewMode = (vmFolderView, vmLargestFiles, vmLargestFolders, vmSearchResults);

  TViewSortState = record
    Column: Integer;
    Ascending: Boolean;
  end;

  TMain = class(TForm)
    MainMenu1: TMainMenu;
    mnuFile: TMenuItem;
    mnuScan: TMenuItem;
    mnuExport: TMenuItem;
    mnuFileSep: TMenuItem;
    mnuExit: TMenuItem;
    mnuEdit: TMenuItem;
    mnuSearch: TMenuItem;
    mnuView: TMenuItem;
    mnuFolderView: TMenuItem;
    mnuLargestFiles: TMenuItem;
    mnuLargestFolders: TMenuItem;
    mnuHelp: TMenuItem;
    mnuAbout: TMenuItem;
    pnlToolbar: TPanel;
    Panel2: TPanel;
    DriveLbl: TLabel;
    cmbDrives: TComboBox;
    btnBrowse: TButton;
    pnlTree: TPanel;
    tvFolders: TTreeView;
    lblTreeEmpty: TLabel;
    Splitter1: TSplitter;
    pnlList: TPanel;
    lvFiles: TListView;
    lblListEmpty: TLabel;
    Label1: TLabel;
    ProgressBar1: TProgressBar;
    StatusBar1: TStatusBar;
    btnScan: TButton;
    btnPause: TButton;
    btnStop: TButton;
    btnExport: TButton;
    btnViewFolders: TButton;
    btnViewLargestFiles: TButton;
    btnViewLargestFolders: TButton;
    SearchLbl: TLabel;
    edtSearch: TEdit;
    btnClearSearch: TButton;
    chkSearchPaths: TCheckBox;
    SearchDebounce: TTimer;
    ProgressTimer: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure btnPauseClick(Sender: TObject);
    procedure btnStopClick(Sender: TObject);
    procedure ProgressTimerTimer(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormResize(Sender: TObject);
    procedure Splitter1Moved(Sender: TObject);
    procedure mnuScanClick(Sender: TObject);
    procedure mnuExportClick(Sender: TObject);
    procedure mnuExitClick(Sender: TObject);
    procedure mnuSearchClick(Sender: TObject);
    procedure mnuFolderViewClick(Sender: TObject);
    procedure mnuLargestFilesClick(Sender: TObject);
    procedure mnuLargestFoldersClick(Sender: TObject);
    procedure mnuAboutClick(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure cmbDrivesChange(Sender: TObject);
    procedure btnBrowseClick(Sender: TObject);
    procedure btnScanClick(Sender: TObject);
    procedure tvFoldersExpanding(Sender: TObject; Node: TTreeNode;
      var AllowExpansion: Boolean);
    procedure tvFoldersChange(Sender: TObject; Node: TTreeNode);
    procedure btnViewFoldersClick(Sender: TObject);
    procedure btnViewLargestFilesClick(Sender: TObject);
    procedure btnViewLargestFoldersClick(Sender: TObject);
    procedure lvFilesDblClick(Sender: TObject);
    procedure lvFilesColumnClick(Sender: TObject; Column: TListColumn);
    procedure btnExportClick(Sender: TObject);
    procedure edtSearchChange(Sender: TObject);
    procedure btnClearSearchClick(Sender: TObject);
    procedure chkSearchPathsClick(Sender: TObject);
    procedure SearchDebounceTimer(Sender: TObject);
  private
    // Model / scan state
    FDrives: TObjectList<TDriveInfo>;
    FSelectedFolder: string;
    FScanThread: TScanThread;
    FLastScanResult: TScanResult;
    FViewMode: TViewMode;
    FScanning: Boolean;

    // True while a scan is paused (drives the Pause/Resume button caption).
    FScanPaused: Boolean;
    // Measures wall-clock time for the live "elapsed" display during a scan.
    // The authoritative final time still comes from the scan summary.
    FScanStopwatch: TStopwatch;

    // View to fall back to when a search is cleared.
    FPreviousViewMode: TViewMode;

    // Current search results (owned; freed when replaced or on destroy).
    FSearchResult: TSearchResult;

    // Windows shell icons (owned)
    FShellIcons: TShellIconProvider;

    // Per-view sort state
    FSortStates: array [TViewMode] of TViewSortState;

    // Drive / scan helpers
    procedure LoadDrives;
    function DriveTypeName(AType: TDriveType): string;
    function BuildDisplayName(const ADrive: TDriveInfo): string;
    procedure ShowScanSummary(const ASummary: TScanSummary);
    procedure ScanThreadTerminate(Sender: TObject);

    // TreeView
    procedure PopulateTreeFromScan;
    function CreateFolderNode(AParentNode: TTreeNode;
      AFolder: TFolderInfo; AIsRoot: Boolean): TTreeNode;
    procedure PopulateChildNodes(ATreeNode: TTreeNode; AFolder: TFolderInfo);
    function NodeNeedsLoading(ANode: TTreeNode): Boolean;

    // ListView
    procedure ClearList;
    procedure PopulateListForFolder(AFolder: TFolderInfo);
    procedure AddFolderRow(AFolder: TFolderInfo);
    procedure AddFileRow(AFile: TFileInfo);
    procedure ShowFolderInStatusBar(AFolder: TFolderInfo);

    // View modes
    procedure SetViewMode(AMode: TViewMode);
    procedure SetListColumnCaptions(AMode: TViewMode);
    procedure PopulateListForLargestFiles;
    procedure PopulateListForLargestFolders;
    procedure NavigateToFolder(AFolder: TFolderInfo);
    procedure HighlightFileInList(AFile: TFileInfo);

    // Shell / state
    procedure InitializeShellIcons;
    procedure ReleaseShellIcons;
    procedure OpenFileInExplorer(const APath: string);
    procedure UpdateUIState;
    procedure UpdateEmptyStateText;

    // Column sorting
    procedure ResetSortStates;
    function GetDefaultAscendingForColumn(AColumn: Integer;
      AMode: TViewMode): Boolean;
    function GetFileComparerForColumn(AColumn: Integer;
      AAscending: Boolean): IComparer<TFileInfo>;
    function GetFolderComparerForColumn(AColumn: Integer;
      AAscending: Boolean; AMode: TViewMode): IComparer<TFolderInfo>;
    procedure UpdateHeaderSortIndicator;

    // Export
    function BuildDefaultExportFilename(const ARootPath: string): string;
    procedure ShowPostExportPrompt(const AGeneratedFiles: TArray<string>);
    procedure OpenExportLocationInExplorer(const AGeneratedFiles: TArray<string>);

    // Search
    procedure RunSearch;
    procedure PopulateListForSearchResults;
    procedure EnterSearchMode;
    procedure ExitSearchMode;
    procedure UpdateSearchStatusBar;

    // Scan control + live progress (Commit A)
    procedure StartScan(const ARootPath: string);
    procedure UpdateScanControls;
    procedure ShowLiveProgress;

    // Keyboard navigation (Commit B)
    procedure NavigateToParentFolder;
    procedure AutoSizePathColumn;
  public
    { Public declarations }
  end;

var
  Main: TMain;

implementation

{$R *.dfm}

const
  PLACEHOLDER_CAPTION = '...';
  FOLDER_TYPE_CAPTION = 'File Folder';

  COL_NAME     = 0;
  COL_SIZE     = 1;
  COL_TYPE     = 2;
  COL_MODIFIED = 3;
  COL_PATH     = 4;

  EMPTY_TREE_TEXT           = 'No scan available.'#13#10'Click Scan to begin.';
  EMPTY_LIST_FOLDER_VIEW    = 'This folder contains no files or subfolders.';
  EMPTY_LIST_LARGEST_FILES  = 'Run a scan to view the largest files.';
  EMPTY_LIST_LARGEST_FOLDERS = 'Run a scan to view the largest folders.';
  EMPTY_LIST_SEARCH         = 'No items match your search.';

  // Search tuning
  SEARCH_MIN_CHARS   = 2;
  SEARCH_MAX_RESULTS = 1000;
  SEARCH_DEBOUNCE_MS = 200;

  // Live progress polling interval (ms). Within the 100-200ms target.
  PROGRESS_POLL_MS = 150;

// ============================================================================
// Form lifetime
// ============================================================================

procedure TMain.FormCreate(Sender: TObject);
begin
  FDrives := TObjectList<TDriveInfo>.Create(True);
  FLastScanResult := nil;
  FSearchResult := nil;
  FScanning := False;
  FScanPaused := False;
  FViewMode := vmFolderView;
  FPreviousViewMode := vmFolderView;

  ResetSortStates;
  InitializeShellIcons;
  SetListColumnCaptions(vmFolderView);

  SearchDebounce.Interval := SEARCH_DEBOUNCE_MS;
  SearchDebounce.Enabled := False;

  ProgressTimer.Interval := PROGRESS_POLL_MS;
  ProgressTimer.Enabled := False;

  LoadDrives;
  cmbDrivesChange(nil);
  UpdateScanControls;
  UpdateUIState;
  AutoSizePathColumn;
end;

procedure TMain.FormDestroy(Sender: TObject);
begin
  ProgressTimer.Enabled := False;

  if Assigned(FScanThread) then
  begin
    FScanThread.OnTerminate := nil;
    // Ask the scan to stop so shutdown is quick even mid-scan, then wait
    // for the thread to actually exit before freeing it.
    if Assigned(FScanThread.Context) then
      FScanThread.Context.Cancel;
    FScanThread.WaitFor;
    FreeAndNil(FScanThread);
  end;

  FreeAndNil(FSearchResult);
  FreeAndNil(FLastScanResult);
  ReleaseShellIcons;
  FDrives.Free;
end;

procedure TMain.InitializeShellIcons;
begin
  FShellIcons := TShellIconProvider.Create;
  tvFolders.Images := FShellIcons.SystemImageList;
  lvFiles.SmallImages := FShellIcons.SystemImageList;
end;

procedure TMain.ReleaseShellIcons;
begin
  tvFolders.Images := nil;
  lvFiles.SmallImages := nil;
  FreeAndNil(FShellIcons);
end;

// ============================================================================
// UI state management
// ============================================================================

procedure TMain.UpdateUIState;
var
  HasResult: Boolean;
  TreeHasContent: Boolean;
  ListHasContent: Boolean;
begin
  HasResult := Assigned(FLastScanResult);
  TreeHasContent := tvFolders.Items.Count > 0;
  ListHasContent := lvFiles.Items.Count > 0;

  btnScan.Enabled := not FScanning;
  btnBrowse.Enabled := not FScanning;
  cmbDrives.Enabled := not FScanning;
  btnViewFolders.Enabled := not FScanning;
  btnViewLargestFiles.Enabled := not FScanning and HasResult;
  btnViewLargestFolders.Enabled := not FScanning and HasResult;
  btnExport.Enabled := not FScanning and HasResult;

  // Search controls need a completed scan and no scan in progress.
  edtSearch.Enabled := not FScanning and HasResult;
  chkSearchPaths.Enabled := not FScanning and HasResult;
  btnClearSearch.Enabled := not FScanning and HasResult and (edtSearch.Text <> '');

  // Mirror the enable states on the menu items so their shortcuts
  // (F5 Scan, Ctrl+E Export, Ctrl+F Search) are automatically ignored
  // when the underlying feature is unavailable.
  mnuScan.Enabled := not FScanning;
  mnuExport.Enabled := not FScanning and HasResult;
  mnuSearch.Enabled := not FScanning and HasResult;
  mnuFolderView.Enabled := not FScanning;
  mnuLargestFiles.Enabled := not FScanning and HasResult;
  mnuLargestFolders.Enabled := not FScanning and HasResult;

  if FScanning then
    Screen.Cursor := crAppStart
  else
    Screen.Cursor := crDefault;

  ProgressBar1.Visible := FScanning;

  UpdateEmptyStateText;

  tvFolders.Visible := TreeHasContent;
  lblTreeEmpty.Visible := not TreeHasContent;
  lvFiles.Visible := ListHasContent;
  lblListEmpty.Visible := not ListHasContent;

  if FScanning then
    StatusBar1.Panels[1].Text := 'Scanning...'
  else if HasResult then
    StatusBar1.Panels[1].Text := 'Ready'
  else
    StatusBar1.Panels[1].Text := 'Idle';

  if ListHasContent then
    StatusBar1.Panels[2].Text := Format('%s items',
      [TFormatting.FormatCount(lvFiles.Items.Count)])
  else
    StatusBar1.Panels[2].Text := '';
end;

procedure TMain.UpdateEmptyStateText;
begin
  lblTreeEmpty.Caption := EMPTY_TREE_TEXT;
  case FViewMode of
    vmFolderView:     lblListEmpty.Caption := EMPTY_LIST_FOLDER_VIEW;
    vmLargestFiles:   lblListEmpty.Caption := EMPTY_LIST_LARGEST_FILES;
    vmLargestFolders: lblListEmpty.Caption := EMPTY_LIST_LARGEST_FOLDERS;
    vmSearchResults:  lblListEmpty.Caption := EMPTY_LIST_SEARCH;
  end;
end;

// ============================================================================
// Sort state
// ============================================================================

procedure TMain.ResetSortStates;
begin
  FSortStates[vmFolderView].Column := COL_NAME;
  FSortStates[vmFolderView].Ascending := True;

  FSortStates[vmLargestFiles].Column := COL_SIZE;
  FSortStates[vmLargestFiles].Ascending := False;

  FSortStates[vmLargestFolders].Column := COL_SIZE;
  FSortStates[vmLargestFolders].Ascending := False;

  // Search results default to size descending too - biggest matches first
  // is the most useful default for a disk analyzer.
  FSortStates[vmSearchResults].Column := COL_SIZE;
  FSortStates[vmSearchResults].Ascending := False;
end;

function TMain.GetDefaultAscendingForColumn(AColumn: Integer;
  AMode: TViewMode): Boolean;
begin
  if AMode = vmLargestFolders then
  begin
    case AColumn of
      COL_NAME, COL_PATH: Result := True;
      COL_SIZE, COL_TYPE, COL_MODIFIED: Result := False;
    else
      Result := True;
    end;
  end
  else
  begin
    case AColumn of
      COL_NAME, COL_TYPE, COL_PATH: Result := True;
      COL_SIZE, COL_MODIFIED: Result := False;
    else
      Result := True;
    end;
  end;
end;

function TMain.GetFileComparerForColumn(AColumn: Integer;
  AAscending: Boolean): IComparer<TFileInfo>;
begin
  case AColumn of
    COL_NAME:     Result := TFileComparers.ByName(AAscending);
    COL_SIZE:     Result := TFileComparers.BySize(AAscending);
    COL_TYPE:     Result := TFileComparers.ByExtension(AAscending);
    COL_MODIFIED: Result := TFileComparers.ByModified(AAscending);
    COL_PATH:     Result := TFileComparers.ByFullPath(AAscending);
  else
    Result := TFileComparers.ByName(True);
  end;
end;

function TMain.GetFolderComparerForColumn(AColumn: Integer;
  AAscending: Boolean; AMode: TViewMode): IComparer<TFolderInfo>;
begin
  if AMode = vmLargestFolders then
  begin
    case AColumn of
      COL_NAME:     Result := TFolderComparers.ByName(AAscending);
      COL_SIZE:     Result := TFolderComparers.ByRecursiveSize(AAscending);
      COL_TYPE:     Result := TFolderComparers.ByRecursiveFileCount(AAscending);
      COL_MODIFIED: Result := TFolderComparers.ByRecursiveFolderCount(AAscending);
      COL_PATH:     Result := TFolderComparers.ByFullPath(AAscending);
    else
      Result := TFolderComparers.ByName(True);
    end;
  end
  else
  begin
    case AColumn of
      COL_NAME:     Result := TFolderComparers.ByName(AAscending);
      COL_SIZE:     Result := TFolderComparers.ByRecursiveSize(AAscending);
      COL_PATH:     Result := TFolderComparers.ByFullPath(AAscending);
    else
      Result := TFolderComparers.ByName(True);
    end;
  end;
end;

procedure TMain.UpdateHeaderSortIndicator;
var
  HeaderHandle: HWND;
  Item: THDItem;
  I: Integer;
  SortState: TViewSortState;
begin
  HeaderHandle := ListView_GetHeader(lvFiles.Handle);
  if HeaderHandle = 0 then Exit;

  for I := 0 to lvFiles.Columns.Count - 1 do
  begin
    FillChar(Item, SizeOf(Item), 0);
    Item.Mask := HDI_FORMAT;
    SendMessage(HeaderHandle, HDM_GETITEM, WPARAM(I), LPARAM(@Item));
    Item.fmt := Item.fmt and not (HDF_SORTUP or HDF_SORTDOWN);
    SendMessage(HeaderHandle, HDM_SETITEM, WPARAM(I), LPARAM(@Item));
  end;

  SortState := FSortStates[FViewMode];
  if (SortState.Column < 0) or (SortState.Column >= lvFiles.Columns.Count) then
    Exit;

  FillChar(Item, SizeOf(Item), 0);
  Item.Mask := HDI_FORMAT;
  SendMessage(HeaderHandle, HDM_GETITEM, WPARAM(SortState.Column), LPARAM(@Item));
  if SortState.Ascending then
    Item.fmt := Item.fmt or HDF_SORTUP
  else
    Item.fmt := Item.fmt or HDF_SORTDOWN;
  SendMessage(HeaderHandle, HDM_SETITEM, WPARAM(SortState.Column), LPARAM(@Item));
end;

procedure TMain.lvFilesColumnClick(Sender: TObject; Column: TListColumn);
var
  State: TViewSortState;
  SelectedNode: TTreeNode;
  Folder: TFolderInfo;
begin
  State := FSortStates[FViewMode];

  if State.Column = Column.Index then
    State.Ascending := not State.Ascending
  else
  begin
    State.Column := Column.Index;
    State.Ascending := GetDefaultAscendingForColumn(Column.Index, FViewMode);
  end;
  FSortStates[FViewMode] := State;

  case FViewMode of
    vmFolderView:
      begin
        SelectedNode := tvFolders.Selected;
        if Assigned(SelectedNode) and Assigned(SelectedNode.Data) then
        begin
          Folder := TFolderInfo(SelectedNode.Data);
          PopulateListForFolder(Folder);
        end;
      end;
    vmLargestFiles:   PopulateListForLargestFiles;
    vmLargestFolders: PopulateListForLargestFolders;
    vmSearchResults:  PopulateListForSearchResults;
  end;
end;

// ============================================================================
// Drive detection and combo
// ============================================================================

procedure TMain.LoadDrives;
var
  ServiceDrives: TObjectList<TDriveInfo>;
  Drive: TDriveInfo;
  I: Integer;
begin
  ServiceDrives := TFileSystemService.GetAvailableDrives;
  try
    ServiceDrives.OwnsObjects := False;
    cmbDrives.Items.BeginUpdate;
    try
      cmbDrives.Items.Clear;
      FDrives.Clear;
      for I := 0 to ServiceDrives.Count - 1 do
      begin
        Drive := ServiceDrives[I];
        FDrives.Add(Drive);
        cmbDrives.Items.Add(BuildDisplayName(Drive));
      end;
    finally
      cmbDrives.Items.EndUpdate;
    end;
    if cmbDrives.Items.Count > 0 then
      cmbDrives.ItemIndex := 0
    else
      cmbDrives.Text := '';
  finally
    ServiceDrives.Free;
  end;
end;

function TMain.DriveTypeName(AType: TDriveType): string;
begin
  case AType of
    dtFixed:     Result := 'Local Disk';
    dtRemovable: Result := 'Removable Disk';
    dtCDROM:     Result := 'CD Drive';
    dtNetwork:   Result := 'Network Drive';
    dtRAMDisk:   Result := 'RAM Disk';
  else
    Result := 'Drive';
  end;
end;

function TMain.BuildDisplayName(const ADrive: TDriveInfo): string;
var
  LabelText: string;
begin
  if ADrive.VolumeName <> '' then
    LabelText := ADrive.VolumeName
  else
    LabelText := DriveTypeName(ADrive.DriveType);
  Result := Format('%s (%s)', [LabelText, ADrive.DriveLetter]);
end;

procedure TMain.cmbDrivesChange(Sender: TObject);
var
  Drive: TDriveInfo;
begin
  if cmbDrives.ItemIndex < 0 then
  begin
    StatusBar1.Panels[0].Text := 'Ready';
    Exit;
  end;
  Drive := FDrives[cmbDrives.ItemIndex];
  StatusBar1.Panels[0].Text := Format(
    'Selected: %s - %s total, %s free',
    [BuildDisplayName(Drive),
     TFormatting.FormatBytes(Drive.TotalSize),
     TFormatting.FormatBytes(Drive.FreeSpace)]);
end;

procedure TMain.btnBrowseClick(Sender: TObject);
var
  StartPath: string;
  SelectedPath: string;
begin
  if cmbDrives.ItemIndex >= 0 then
    StartPath := FDrives[cmbDrives.ItemIndex].DriveLetter + '\'
  else
    StartPath := GetHomePath;

  SelectedPath := StartPath;
  if SelectDirectory('Select a folder to scan', '', SelectedPath,
    [sdShowEdit, sdNewUI, sdValidateDir]) then
  begin
    FSelectedFolder := SelectedPath;
    StatusBar1.Panels[0].Text := 'Selected folder: ' + FSelectedFolder;
  end;
end;

// ============================================================================
// Scan lifecycle
// ============================================================================

procedure TMain.ShowScanSummary(const ASummary: TScanSummary);
var
  LargestDisplay: string;
  Warnings: string;
  Caption: string;
begin
  if ASummary.LargestFileName <> '' then
    LargestDisplay := Format('%s (%s)',
      [ExtractFileName(ASummary.LargestFileName),
       TFormatting.FormatBytes(ASummary.LargestFileSize)])
  else
    LargestDisplay := '-';

  Caption := Format(
    'Files: %s     Folders: %s     Total Size: %s     Largest File: %s     Scan Time: %.2fs',
    [TFormatting.FormatCount(ASummary.TotalFiles),
     TFormatting.FormatCount(ASummary.TotalFolders),
     TFormatting.FormatBytes(ASummary.TotalBytes),
     LargestDisplay,
     ASummary.ElapsedSeconds]);

  Warnings := '';
  if ASummary.AccessDeniedCount > 0 then
    Warnings := Warnings + Format('     Access denied: %s folders',
      [TFormatting.FormatCount(ASummary.AccessDeniedCount)]);
  if ASummary.SkippedFolders > 0 then
    Warnings := Warnings + Format('     Skipped junctions: %s',
      [TFormatting.FormatCount(ASummary.SkippedFolders)]);

  Label1.Caption := Caption + Warnings;
end;

procedure TMain.btnScanClick(Sender: TObject);
var
  RootPath: string;
begin
  // Free a previous thread if one lingers (freeing inside OnTerminate would
  // deadlock, so cleanup is deferred to here).
  if Assigned(FScanThread) then
  begin
    FScanThread.WaitFor;
    FreeAndNil(FScanThread);
  end;

  if FSelectedFolder <> '' then
    RootPath := FSelectedFolder
  else if cmbDrives.ItemIndex >= 0 then
    RootPath := FDrives[cmbDrives.ItemIndex].DriveLetter + '\'
  else
  begin
    MessageDlg('Please select a drive or click Browse to pick a folder first.',
      mtInformation, [mbOK], 0);
    Exit;
  end;

  StartScan(RootPath);
end;

procedure TMain.StartScan(const ARootPath: string);
// Central scan-start path used by both the Scan button and F5 rescan.
// Clears prior state, resets progress, launches the thread, and starts the
// polling timer.
begin
  // Clear any active search from a prior scan.
  SearchDebounce.Enabled := False;
  edtSearch.Text := '';
  FreeAndNil(FSearchResult);

  tvFolders.Items.BeginUpdate;
  try
    tvFolders.Items.Clear;
  finally
    tvFolders.Items.EndUpdate;
  end;
  ClearList;
  FreeAndNil(FLastScanResult);

  ResetSortStates;

  FScanning := True;
  FScanPaused := False;
  FScanStopwatch := TStopwatch.StartNew;

  FScanThread := TScanThread.Create(ARootPath);
  FScanThread.OnTerminate := ScanThreadTerminate;
  FScanThread.Start;

  // Begin polling the thread's progress counters for the live display.
  ProgressTimer.Enabled := True;

  StatusBar1.Panels[0].Text := 'Scanning ' + ARootPath + ' ...';
  UpdateScanControls;
  UpdateUIState;
end;

procedure TMain.ProgressTimerTimer(Sender: TObject);
begin
  ShowLiveProgress;
end;

procedure TMain.ShowLiveProgress;
// Polls the scan thread's counters (write-by-thread, read-by-UI, display
// only) and shows them in the status bar. Runs every 150ms while scanning.
var
  Files, Folders: Int64;
  Elapsed: Double;
  StateText: string;
begin
  if not Assigned(FScanThread) then Exit;
  if not Assigned(FScanThread.Context) then Exit;

  Files := FScanThread.Context.FilesScanned;
  Folders := FScanThread.Context.FoldersScanned;
  Elapsed := FScanStopwatch.Elapsed.TotalSeconds;

  if FScanPaused then
    StateText := 'Paused'
  else
    StateText := 'Scanning';

  StatusBar1.Panels[0].Text := Format(
    '%s - %s files, %s folders, %.1fs',
    [StateText,
     TFormatting.FormatCount(Files),
     TFormatting.FormatCount(Folders),
     Elapsed]);
end;

procedure TMain.btnPauseClick(Sender: TObject);
// Toggles pause/resume through the scan context. Button caption flips.
begin
  if not Assigned(FScanThread) then Exit;
  if not Assigned(FScanThread.Context) then Exit;

  if FScanPaused then
  begin
    FScanThread.Context.ResumeScan;
    FScanPaused := False;
  end
  else
  begin
    FScanThread.Context.PauseScan;
    FScanPaused := True;
  end;

  UpdateScanControls;
  ShowLiveProgress; // reflect the Paused/Scanning label immediately
end;

procedure TMain.btnStopClick(Sender: TObject);
// Requests cancellation. The thread notices the flag, unwinds, and fires
// OnTerminate where the partial result is discarded.
begin
  if not Assigned(FScanThread) then Exit;
  if not Assigned(FScanThread.Context) then Exit;

  FScanThread.Context.Cancel;
  StatusBar1.Panels[0].Text := 'Cancelling...';
  // Leave the rest to ScanThreadTerminate.
end;

procedure TMain.UpdateScanControls;
// Enables/disables and re-captions the scan control buttons based on
// whether a scan is running and whether it's paused. Kept separate from
// UpdateUIState so the scan buttons have one clear owner.
begin
  btnPause.Enabled := FScanning;
  btnStop.Enabled := FScanning;

  if FScanPaused then
    btnPause.Caption := 'Resume'
  else
    btnPause.Caption := 'Pause';
end;

procedure TMain.ScanThreadTerminate(Sender: TObject);
var
  WasCancelled: Boolean;
  Detached: TScanResult;
begin
  // Stop the progress polling first.
  ProgressTimer.Enabled := False;
  FScanStopwatch.Stop;

  // A scan that completed normally has Summary.Completed = True. A cancelled
  // (or failed) scan has it False - in that case we discard the partial
  // result entirely and return to the pre-scan state.
  Detached := FScanThread.DetachResult;
  WasCancelled := (not Assigned(Detached)) or (not Detached.Summary.Completed);

  if WasCancelled then
  begin
    // Discard partial data.
    if Assigned(Detached) then Detached.Free;
    FLastScanResult := nil;

    tvFolders.Items.BeginUpdate;
    try
      tvFolders.Items.Clear;
    finally
      tvFolders.Items.EndUpdate;
    end;
    ClearList;

    Label1.Caption := 'Scan cancelled.';
    StatusBar1.Panels[0].Text := 'Scan cancelled';
    StatusBar1.Panels[2].Text := '';
  end
  else
  begin
    FLastScanResult := Detached;
    ShowScanSummary(FLastScanResult.Summary);

    FViewMode := vmFolderView;
    FPreviousViewMode := vmFolderView;
    SetListColumnCaptions(vmFolderView);
    PopulateTreeFromScan;

    StatusBar1.Panels[2].Text := Format('Scan: %.2fs',
      [FLastScanResult.Summary.ElapsedSeconds]);
  end;

  FScanning := False;
  FScanPaused := False;
  UpdateScanControls;
  UpdateUIState;
end;

// ============================================================================
// TreeView population
// ============================================================================

procedure TMain.PopulateTreeFromScan;
var
  RootNode: TTreeNode;
begin
  if not Assigned(FLastScanResult) then Exit;
  if not Assigned(FLastScanResult.RootFolder) then Exit;

  tvFolders.Visible := True;

  tvFolders.Items.BeginUpdate;
  try
    tvFolders.Items.Clear;
    RootNode := CreateFolderNode(nil, FLastScanResult.RootFolder, True);
    RootNode.Expand(False);
    tvFolders.Selected := RootNode;
  finally
    tvFolders.Items.EndUpdate;
  end;
end;

function TMain.CreateFolderNode(AParentNode: TTreeNode;
  AFolder: TFolderInfo; AIsRoot: Boolean): TTreeNode;
var
  Caption: string;
  Placeholder: TTreeNode;
  FolderIcon: Integer;
begin
  if AIsRoot then
    Caption := AFolder.FullPath
  else
    Caption := AFolder.Name;

  Result := tvFolders.Items.AddChild(AParentNode, Caption);
  Result.Data := AFolder;

  FolderIcon := FShellIcons.GetFolderIconIndex;
  Result.ImageIndex := FolderIcon;
  Result.SelectedIndex := FolderIcon;

  if AFolder.DirectFolderCount > 0 then
  begin
    Placeholder := tvFolders.Items.AddChild(Result, PLACEHOLDER_CAPTION);
    Placeholder.Data := nil;
  end;
end;

function TMain.NodeNeedsLoading(ANode: TTreeNode): Boolean;
begin
  Result := (ANode.Count = 1) and (ANode.Item[0].Data = nil);
end;

procedure TMain.PopulateChildNodes(ATreeNode: TTreeNode; AFolder: TFolderInfo);
var
  Children: TArray<TFolderInfo>;
  Child: TFolderInfo;
begin
  Children := AFolder.ChildFolders.ToArray;
  TArray.Sort<TFolderInfo>(Children, TFolderComparers.ByName(True));
  for Child in Children do
    CreateFolderNode(ATreeNode, Child, False);
end;

procedure TMain.tvFoldersExpanding(Sender: TObject; Node: TTreeNode;
  var AllowExpansion: Boolean);
var
  Folder: TFolderInfo;
begin
  AllowExpansion := True;
  if not Assigned(Node.Data) then Exit;
  if not NodeNeedsLoading(Node) then Exit;

  Folder := TFolderInfo(Node.Data);
  tvFolders.Items.BeginUpdate;
  try
    Node.Item[0].Delete;
    PopulateChildNodes(Node, Folder);
  finally
    tvFolders.Items.EndUpdate;
  end;
end;

// ============================================================================
// ListView population
// ============================================================================

procedure TMain.tvFoldersChange(Sender: TObject; Node: TTreeNode);
var
  Folder: TFolderInfo;
begin
  // Tree selection only drives the ListView in Folder View. In the other
  // modes (Largest, Search) the ListView shows a fixed result set.
  if FViewMode <> vmFolderView then Exit;

  if not Assigned(Node) or not Assigned(Node.Data) then
  begin
    ClearList;
    UpdateUIState;
    Exit;
  end;

  Folder := TFolderInfo(Node.Data);
  PopulateListForFolder(Folder);
  ShowFolderInStatusBar(Folder);
  UpdateUIState;
end;

procedure TMain.ClearList;
begin
  lvFiles.Items.BeginUpdate;
  try
    lvFiles.Items.Clear;
  finally
    lvFiles.Items.EndUpdate;
  end;
end;

procedure TMain.PopulateListForFolder(AFolder: TFolderInfo);
var
  Folders: TArray<TFolderInfo>;
  Files: TArray<TFileInfo>;
  Folder: TFolderInfo;
  FileEntry: TFileInfo;
  SortState: TViewSortState;
begin
  Folders := AFolder.ChildFolders.ToArray;
  Files := AFolder.Files.ToArray;

  SortState := FSortStates[vmFolderView];
  TArray.Sort<TFolderInfo>(Folders,
    GetFolderComparerForColumn(SortState.Column, SortState.Ascending, vmFolderView));
  TArray.Sort<TFileInfo>(Files,
    GetFileComparerForColumn(SortState.Column, SortState.Ascending));

  lvFiles.Items.BeginUpdate;
  try
    lvFiles.Items.Clear;
    for Folder in Folders do
      AddFolderRow(Folder);
    for FileEntry in Files do
      AddFileRow(FileEntry);
  finally
    lvFiles.Items.EndUpdate;
  end;

  UpdateHeaderSortIndicator;
end;

procedure TMain.AddFolderRow(AFolder: TFolderInfo);
var
  Item: TListItem;
begin
  Item := lvFiles.Items.Add;
  Item.Caption := AFolder.Name;
  Item.SubItems.Add(TFormatting.FormatBytes(AFolder.RecursiveSize));
  Item.SubItems.Add(FOLDER_TYPE_CAPTION);
  Item.SubItems.Add('');
  Item.SubItems.Add(AFolder.FullPath);
  Item.ImageIndex := FShellIcons.GetFolderIconIndex;
  Item.Data := AFolder;
end;

procedure TMain.AddFileRow(AFile: TFileInfo);
var
  Item: TListItem;
  TypeCaption: string;
begin
  if AFile.Extension <> '' then
    TypeCaption := UpperCase(AFile.Extension)
  else
    TypeCaption := '';

  Item := lvFiles.Items.Add;
  Item.Caption := AFile.Name;
  Item.SubItems.Add(TFormatting.FormatBytes(AFile.Size));
  Item.SubItems.Add(TypeCaption);
  Item.SubItems.Add(TFormatting.FormatDate(AFile.ModifiedDate));
  Item.SubItems.Add(AFile.FullPath);
  Item.ImageIndex := FShellIcons.GetFileIconIndex(AFile.Extension);
  Item.Data := AFile;
end;

procedure TMain.ShowFolderInStatusBar(AFolder: TFolderInfo);
begin
  StatusBar1.Panels[0].Text := Format(
    '%s - %s in %s files, %s subfolders',
    [AFolder.FullPath,
     TFormatting.FormatBytes(AFolder.RecursiveSize),
     TFormatting.FormatCount(AFolder.RecursiveFileCount),
     TFormatting.FormatCount(AFolder.RecursiveFolderCount)]);
end;

// ============================================================================
// View modes
// ============================================================================

procedure TMain.SetListColumnCaptions(AMode: TViewMode);
begin
  if lvFiles.Columns.Count < 5 then Exit;

  lvFiles.Columns[0].Caption := 'Name';

  case AMode of
    vmFolderView, vmLargestFiles, vmSearchResults:
      begin
        lvFiles.Columns[1].Caption := 'Size';
        lvFiles.Columns[2].Caption := 'Type';
        lvFiles.Columns[3].Caption := 'Modified';
      end;
    vmLargestFolders:
      begin
        lvFiles.Columns[1].Caption := 'Total Size';
        lvFiles.Columns[2].Caption := 'File Count';
        lvFiles.Columns[3].Caption := 'Folder Count';
      end;
  end;

  lvFiles.Columns[4].Caption := 'Path';
end;

procedure TMain.SetViewMode(AMode: TViewMode);
var
  SelectedNode: TTreeNode;
  Folder: TFolderInfo;
begin
  FViewMode := AMode;
  SetListColumnCaptions(AMode);

  case AMode of
    vmFolderView:
      begin
        SelectedNode := tvFolders.Selected;
        if Assigned(SelectedNode) and Assigned(SelectedNode.Data) then
        begin
          Folder := TFolderInfo(SelectedNode.Data);
          PopulateListForFolder(Folder);
          ShowFolderInStatusBar(Folder);
        end
        else
          ClearList;
      end;
    vmLargestFiles:
      begin
        PopulateListForLargestFiles;
        if Assigned(FLastScanResult) then
          StatusBar1.Panels[0].Text := Format(
            'Largest files - showing top %s across the scan',
            [TFormatting.FormatCount(FLastScanResult.Statistics.TopFiles.Count)]);
      end;
    vmLargestFolders:
      begin
        PopulateListForLargestFolders;
        if Assigned(FLastScanResult) then
          StatusBar1.Panels[0].Text := Format(
            'Largest folders - showing top %s across the scan',
            [TFormatting.FormatCount(FLastScanResult.Statistics.TopFolders.Count)]);
      end;
    vmSearchResults:
      begin
        PopulateListForSearchResults;
        UpdateSearchStatusBar;
      end;
  end;

  UpdateUIState;
end;

procedure TMain.PopulateListForLargestFiles;
var
  Files: TArray<TFileInfo>;
  FileEntry: TFileInfo;
  SortState: TViewSortState;
begin
  lvFiles.Items.BeginUpdate;
  try
    lvFiles.Items.Clear;
    if not Assigned(FLastScanResult) then Exit;

    Files := FLastScanResult.Statistics.TopFiles.ToArray;

    SortState := FSortStates[vmLargestFiles];
    TArray.Sort<TFileInfo>(Files,
      GetFileComparerForColumn(SortState.Column, SortState.Ascending));

    for FileEntry in Files do
      AddFileRow(FileEntry);
  finally
    lvFiles.Items.EndUpdate;
  end;

  UpdateHeaderSortIndicator;
end;

procedure TMain.PopulateListForLargestFolders;
var
  Folders: TArray<TFolderInfo>;
  Folder: TFolderInfo;
  Item: TListItem;
  SortState: TViewSortState;
begin
  lvFiles.Items.BeginUpdate;
  try
    lvFiles.Items.Clear;
    if not Assigned(FLastScanResult) then Exit;

    Folders := FLastScanResult.Statistics.TopFolders.ToArray;

    SortState := FSortStates[vmLargestFolders];
    TArray.Sort<TFolderInfo>(Folders,
      GetFolderComparerForColumn(SortState.Column, SortState.Ascending,
        vmLargestFolders));

    for Folder in Folders do
    begin
      Item := lvFiles.Items.Add;
      Item.Caption := Folder.Name;
      Item.SubItems.Add(TFormatting.FormatBytes(Folder.RecursiveSize));
      Item.SubItems.Add(TFormatting.FormatCount(Folder.RecursiveFileCount));
      Item.SubItems.Add(TFormatting.FormatCount(Folder.RecursiveFolderCount));
      Item.SubItems.Add(Folder.FullPath);
      Item.ImageIndex := FShellIcons.GetFolderIconIndex;
      Item.Data := Folder;
    end;
  finally
    lvFiles.Items.EndUpdate;
  end;

  UpdateHeaderSortIndicator;
end;

procedure TMain.btnViewFoldersClick(Sender: TObject);
begin
  // Clicking a view button while searching clears the search.
  if edtSearch.Text <> '' then
  begin
    SearchDebounce.Enabled := False;
    edtSearch.Text := '';
    FreeAndNil(FSearchResult);
  end;
  SetViewMode(vmFolderView);
end;

procedure TMain.btnViewLargestFilesClick(Sender: TObject);
begin
  if edtSearch.Text <> '' then
  begin
    SearchDebounce.Enabled := False;
    edtSearch.Text := '';
    FreeAndNil(FSearchResult);
  end;
  SetViewMode(vmLargestFiles);
end;

procedure TMain.btnViewLargestFoldersClick(Sender: TObject);
begin
  if edtSearch.Text <> '' then
  begin
    SearchDebounce.Enabled := False;
    edtSearch.Text := '';
    FreeAndNil(FSearchResult);
  end;
  SetViewMode(vmLargestFolders);
end;

// ============================================================================
// Navigation and shell integration
// ============================================================================

procedure TMain.NavigateToFolder(AFolder: TFolderInfo);
var
  Ancestors: TList<TFolderInfo>;
  Cursor: TFolderInfo;
  I: Integer;
  Node: TTreeNode;
  Child: TTreeNode;
  Target: TFolderInfo;
  Found: Boolean;
begin
  if not Assigned(AFolder) then Exit;

  Ancestors := TList<TFolderInfo>.Create;
  try
    Cursor := AFolder;
    while Assigned(Cursor) do
    begin
      Ancestors.Add(Cursor);
      Cursor := Cursor.ParentFolder;
    end;

    if tvFolders.Items.Count = 0 then Exit;
    Node := tvFolders.Items.GetFirstNode;
    if Node.Data <> Pointer(Ancestors[Ancestors.Count - 1]) then Exit;

    tvFolders.Items.BeginUpdate;
    try
      for I := Ancestors.Count - 2 downto 0 do
      begin
        if not Node.Expanded then
          Node.Expand(False);

        Target := Ancestors[I];
        Found := False;
        Child := Node.getFirstChild;
        while Assigned(Child) do
        begin
          if Child.Data = Pointer(Target) then
          begin
            Node := Child;
            Found := True;
            Break;
          end;
          Child := Child.getNextSibling;
        end;
        if not Found then Break;
      end;
    finally
      tvFolders.Items.EndUpdate;
    end;

    tvFolders.Selected := Node;
    Node.MakeVisible;
  finally
    Ancestors.Free;
  end;
end;

procedure TMain.HighlightFileInList(AFile: TFileInfo);
var
  I: Integer;
  Item: TListItem;
begin
  if not Assigned(AFile) then Exit;

  for I := 0 to lvFiles.Items.Count - 1 do
  begin
    Item := lvFiles.Items[I];
    if Item.Data = Pointer(AFile) then
    begin
      Item.Selected := True;
      Item.Focused := True;
      Item.MakeVisible(False);
      lvFiles.SetFocus;
      Break;
    end;
  end;
end;

procedure TMain.OpenFileInExplorer(const APath: string);
var
  Params: string;
begin
  if APath = '' then Exit;

  Params := '/select,"' + APath + '"';
  try
    ShellExecute(0, 'open', 'explorer.exe',
      PChar(Params), nil, SW_SHOWNORMAL);
  except
    // Silent
  end;
end;

procedure TMain.lvFilesDblClick(Sender: TObject);
var
  Item: TListItem;
  DataObj: TObject;
  FileEntry: TFileInfo;
  FolderEntry: TFolderInfo;
  ParentFolder: TFolderInfo;

  procedure ClearSearchIfActive;
  begin
    if edtSearch.Text <> '' then
    begin
      SearchDebounce.Enabled := False;
      edtSearch.Text := '';
      FreeAndNil(FSearchResult);
    end;
  end;

begin
  Item := lvFiles.Selected;
  if not Assigned(Item) or not Assigned(Item.Data) then Exit;

  DataObj := TObject(Item.Data);

  if DataObj is TFolderInfo then
  begin
    FolderEntry := TFolderInfo(DataObj);
    // In any non-folder view, double-clicking a folder takes us to it in
    // Folder View (clearing search if that's where we were).
    if FViewMode <> vmFolderView then
    begin
      ClearSearchIfActive;
      FViewMode := vmFolderView;
      SetListColumnCaptions(vmFolderView);
    end;
    NavigateToFolder(FolderEntry);
  end
  else if DataObj is TFileInfo then
  begin
    FileEntry := TFileInfo(DataObj);

    if FViewMode = vmFolderView then
    begin
      // Folder View: files open in Explorer.
      OpenFileInExplorer(FileEntry.FullPath);
      Exit;
    end;

    // Largest Files or Search Results: navigate to parent, highlight.
    ParentFolder := TFolderInfo(FileEntry.ParentFolder);
    if not Assigned(ParentFolder) then Exit;

    ClearSearchIfActive;
    FViewMode := vmFolderView;
    SetListColumnCaptions(vmFolderView);
    NavigateToFolder(ParentFolder);
    HighlightFileInList(FileEntry);
  end;
end;

// ============================================================================
// Export
// ============================================================================

function TMain.BuildDefaultExportFilename(const ARootPath: string): string;
var
  Tag: string;
  P: string;
  Invalid: TArray<Char>;
  Ch: Char;
begin
  P := ExcludeTrailingPathDelimiter(ARootPath);
  if (Length(P) = 2) and (P[2] = ':') then
    Tag := P[1]
  else
    Tag := ExtractFileName(P);

  if Tag = '' then Tag := 'Scan';

  Invalid := TArray<Char>.Create('\', '/', ':', '*', '?', '"', '<', '>', '|', ' ');
  for Ch in Invalid do
    Tag := StringReplace(Tag, Ch, '-', [rfReplaceAll]);

  Result := Format('DiskMap-%s-%s', [Tag, FormatDateTime('yyyy-mm-dd', Now)]);
end;

procedure TMain.btnExportClick(Sender: TObject);
var
  Dlg: TExportDialogForm;
begin
  if not Assigned(FLastScanResult) then
  begin
    MessageDlg('No scan available. Please run a scan first.',
      mtInformation, [mbOK], 0);
    Exit;
  end;

  Dlg := TExportDialogForm.Create(Self);
  try
    Dlg.Configure(FLastScanResult,
      BuildDefaultExportFilename(FLastScanResult.Summary.RootPath));

    if Dlg.ShowModal <> mrOk then Exit;

    if Dlg.ExportResult.Success then
      ShowPostExportPrompt(Dlg.ExportResult.GeneratedFiles)
    else
      MessageDlg('Export failed: ' + Dlg.ExportResult.ErrorMessage,
        mtError, [mbOK], 0);
  finally
    Dlg.Free;
  end;
end;

procedure TMain.ShowPostExportPrompt(const AGeneratedFiles: TArray<string>);
var
  Msg: string;
  I: Integer;
begin
  if Length(AGeneratedFiles) = 0 then
  begin
    MessageDlg('Export completed but no files were reported.',
      mtWarning, [mbOK], 0);
    Exit;
  end;

  Msg := 'Export completed successfully.' + sLineBreak + sLineBreak +
    'Generated:' + sLineBreak;
  for I := 0 to High(AGeneratedFiles) do
    Msg := Msg + '  ' + ExtractFileName(AGeneratedFiles[I]) + sLineBreak;
  Msg := Msg + sLineBreak + 'Open containing folder?';

  if MessageDlg(Msg, mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    OpenExportLocationInExplorer(AGeneratedFiles);
end;

procedure TMain.OpenExportLocationInExplorer(
  const AGeneratedFiles: TArray<string>);
var
  FirstFile: string;
  Params: string;
begin
  if Length(AGeneratedFiles) = 0 then Exit;
  FirstFile := AGeneratedFiles[0];

  try
    if FileExists(FirstFile) then
    begin
      Params := '/select,"' + FirstFile + '"';
      ShellExecute(0, 'open', 'explorer.exe',
        PChar(Params), nil, SW_SHOWNORMAL);
    end
    else
      ShellExecute(0, 'open',
        PChar(ExtractFilePath(FirstFile)), nil, nil, SW_SHOWNORMAL);
  except
    on E: Exception do
      MessageDlg('Could not open Explorer: ' + E.Message, mtError, [mbOK], 0);
  end;
end;

// ============================================================================
// Search
// ============================================================================

procedure TMain.edtSearchChange(Sender: TObject);
// Every keystroke restarts the debounce timer. The actual search only runs
// when the timer fires (200ms after the last keystroke), so rapid typing
// produces exactly one search. Restarting = disable then enable.
begin
  SearchDebounce.Enabled := False;

  if Length(Trim(edtSearch.Text)) >= SEARCH_MIN_CHARS then
    SearchDebounce.Enabled := True
  else
  begin
    // Query too short (or empty). If we were showing search results,
    // fall back to the previous view.
    if FViewMode = vmSearchResults then
      ExitSearchMode;
  end;

  UpdateUIState;
end;

procedure TMain.SearchDebounceTimer(Sender: TObject);
begin
  // One-shot: disable immediately so it doesn't repeat.
  SearchDebounce.Enabled := False;
  RunSearch;
end;

procedure TMain.RunSearch;
var
  Engine: TSearchEngine;
  Criteria: TSearchCriteria;
begin
  if not Assigned(FLastScanResult) then Exit;
  if not Assigned(FLastScanResult.RootFolder) then Exit;
  if Length(Trim(edtSearch.Text)) < SEARCH_MIN_CHARS then Exit;

  // Remember where to return to when the search clears - but only capture
  // it the first time we enter search mode, not on every re-search.
  if FViewMode <> vmSearchResults then
    EnterSearchMode;

  Criteria.Query := Trim(edtSearch.Text);
  Criteria.SearchPaths := chkSearchPaths.Checked;

  FreeAndNil(FSearchResult);

  Engine := TSearchEngine.Create(SEARCH_MAX_RESULTS);
  try
    FSearchResult := Engine.Search(FLastScanResult.RootFolder, Criteria);
  finally
    Engine.Free;
  end;

  PopulateListForSearchResults;
  UpdateSearchStatusBar;
  UpdateUIState;
end;

procedure TMain.EnterSearchMode;
// Capture the current view so we can restore it, then switch to search mode.
begin
  FPreviousViewMode := FViewMode;
  FViewMode := vmSearchResults;
  SetListColumnCaptions(vmSearchResults);
end;

procedure TMain.ExitSearchMode;
// Return to whatever view was active before searching. Free the results.
begin
  FreeAndNil(FSearchResult);
  SetViewMode(FPreviousViewMode);
end;

procedure TMain.PopulateListForSearchResults;
// Reuses AddFolderRow / AddFileRow. Applies folders-first + the search
// view's current column sort via the shared comparators.
var
  Folders: TArray<TFolderInfo>;
  Files: TArray<TFileInfo>;
  Folder: TFolderInfo;
  FileEntry: TFileInfo;
  SortState: TViewSortState;
begin
  lvFiles.Items.BeginUpdate;
  try
    lvFiles.Items.Clear;
    if not Assigned(FSearchResult) then Exit;

    Folders := FSearchResult.Folders.ToArray;
    Files := FSearchResult.Files.ToArray;

    SortState := FSortStates[vmSearchResults];
    TArray.Sort<TFolderInfo>(Folders,
      GetFolderComparerForColumn(SortState.Column, SortState.Ascending,
        vmSearchResults));
    TArray.Sort<TFileInfo>(Files,
      GetFileComparerForColumn(SortState.Column, SortState.Ascending));

    for Folder in Folders do
      AddFolderRow(Folder);
    for FileEntry in Files do
      AddFileRow(FileEntry);
  finally
    lvFiles.Items.EndUpdate;
  end;

  UpdateHeaderSortIndicator;
end;

procedure TMain.UpdateSearchStatusBar;
var
  Query: string;
  Shown: Integer;
begin
  Query := Trim(edtSearch.Text);
  if not Assigned(FSearchResult) then
  begin
    StatusBar1.Panels[0].Text := Format('Search: "%s" - no matches', [Query]);
    Exit;
  end;

  if FSearchResult.Truncated then
  begin
    Shown := FSearchResult.Files.Count + FSearchResult.Folders.Count;
    StatusBar1.Panels[0].Text := Format(
      'Search: "%s" - showing first %s of %s matches',
      [Query,
       TFormatting.FormatCount(Shown),
       TFormatting.FormatCount(FSearchResult.TotalMatches)]);
  end
  else
    StatusBar1.Panels[0].Text := Format('Search: "%s" - %s matches',
      [Query, TFormatting.FormatCount(FSearchResult.TotalMatches)]);
end;

procedure TMain.chkSearchPathsClick(Sender: TObject);
begin
  // Re-run the search immediately when the path toggle changes, if a query
  // is active. No debounce needed - this is a deliberate single click.
  if (FViewMode = vmSearchResults) and
     (Length(Trim(edtSearch.Text)) >= SEARCH_MIN_CHARS) then
    RunSearch;
end;

procedure TMain.btnClearSearchClick(Sender: TObject);
begin
  SearchDebounce.Enabled := False;
  edtSearch.Text := '';
  if FViewMode = vmSearchResults then
    ExitSearchMode;
  UpdateUIState;
end;

// ============================================================================
// Keyboard shortcuts and navigation (Commit B)
// ============================================================================

procedure TMain.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
// KeyPreview = True in the DFM routes every keystroke here BEFORE the
// focused control sees it. We handle only the three keys that aren't tied
// to menu items (Esc, Enter, Backspace) and always guard by focus so we
// never break normal text editing in the search box.
//
// The menu shortcuts (Ctrl+F, F5, Ctrl+E) are dispatched by Delphi's menu
// system automatically - they never reach this handler.
begin
  case Key of
    VK_ESCAPE:
      begin
        // Esc clears an active search from anywhere in the form. Move focus
        // to the list so the user can keep navigating without the mouse.
        if edtSearch.Text <> '' then
        begin
          edtSearch.Text := '';
          if lvFiles.Visible and lvFiles.CanFocus then
            lvFiles.SetFocus
          else if tvFolders.Visible and tvFolders.CanFocus then
            tvFolders.SetFocus;
          Key := 0;
        end;
      end;

    VK_RETURN:
      begin
        // Enter mimics double-click, but ONLY when the list has focus.
        // Never intercept it in the search box or tree (where it might
        // have other native meanings).
        if ActiveControl = lvFiles then
        begin
          lvFilesDblClick(lvFiles);
          Key := 0;
        end;
      end;

    VK_BACK:
      begin
        // Backspace navigates to the parent folder, but ONLY in Folder View
        // and ONLY when the tree or list has focus. In the search box it
        // must delete characters normally.
        if (FViewMode = vmFolderView) and
           ((ActiveControl = lvFiles) or (ActiveControl = tvFolders)) then
        begin
          NavigateToParentFolder;
          Key := 0;
        end;
      end;
  end;
end;

procedure TMain.NavigateToParentFolder;
// Backspace target. Selects the parent of the currently-selected tree node,
// which cascades through tvFoldersChange to repopulate the list. Focus
// stays where it was (in the tree or list), matching Explorer's behavior.
var
  Node: TTreeNode;
begin
  Node := tvFolders.Selected;
  if not Assigned(Node) then Exit;
  if not Assigned(Node.Parent) then Exit; // already at the scan root

  tvFolders.Selected := Node.Parent;
  Node.Parent.MakeVisible;
end;

procedure TMain.FormResize(Sender: TObject);
// Form-level OnResize is used INSTEAD of lvFiles.OnResize because the
// ListView's own OnResize fires transiently during handle recreation
// (when Visible toggles False->True during scan population), and at those
// moments columns 0-3 have width 0. Reading their widths in that state
// would set Column 4 to fill everything and lock the others at 0.
//
// The form's OnResize fires only on genuine user-initiated resizes,
// bypassing that internal transient state entirely.
begin
  AutoSizePathColumn;
end;

procedure TMain.Splitter1Moved(Sender: TObject);
// Dragging the splitter between tree and list changes lvFiles's available
// width without resizing the form. Path column adapts here too.
begin
  AutoSizePathColumn;
end;

procedure TMain.AutoSizePathColumn;
// Path column absorbs all remaining horizontal space. Other columns keep
// their user-set widths. Clamped to a minimum so the column never
// disappears.
const
  SCROLLBAR_SLACK  = 24; // room for vertical scrollbar when items overflow
  MIN_PATH_WIDTH   = 120;
  MIN_SANITY_WIDTH = 400; // sum of columns 0-3 in a healthy state
var
  FixedWidth, PathWidth: Integer;
begin
  if not lvFiles.HandleAllocated then Exit;
  if lvFiles.Columns.Count < 5 then Exit;

  FixedWidth := lvFiles.Columns[0].Width + lvFiles.Columns[1].Width +
                lvFiles.Columns[2].Width + lvFiles.Columns[3].Width;

  // Safety guard: bail if columns 0-3 look uninitialized. A healthy state
  // has fixed widths totalling ~640px (260+110+120+150). If the sum is
  // near zero, we would set Column 4 to fill the entire ListView and lock
  // columns 0-3 at width 0 in the native handle.
  if FixedWidth < MIN_SANITY_WIDTH then Exit;

  PathWidth := lvFiles.ClientWidth - FixedWidth - SCROLLBAR_SLACK;
  if PathWidth < MIN_PATH_WIDTH then
    PathWidth := MIN_PATH_WIDTH;

  lvFiles.Columns[4].Width := PathWidth;
end;

// ============================================================================
// Menu handlers (Commit B)
// ============================================================================

procedure TMain.mnuScanClick(Sender: TObject);
// F5 shortcut. Rescans the current selection (drive or browsed folder).
// Reuses the Scan button's handler exactly - keyboard behavior must match
// mouse behavior.
begin
  if FScanning then Exit;
  btnScanClick(Sender);
end;

procedure TMain.mnuExportClick(Sender: TObject);
// Ctrl+E shortcut. Same code path as the toolbar Export button.
begin
  if FScanning or (not Assigned(FLastScanResult)) then Exit;
  btnExportClick(Sender);
end;

procedure TMain.mnuExitClick(Sender: TObject);
// Close the app cleanly. FormDestroy will cancel any running scan.
begin
  Close;
end;

procedure TMain.mnuSearchClick(Sender: TObject);
// Ctrl+F shortcut. Focus the search box and select existing text so
// typing immediately replaces it - the standard "focus and select all"
// pattern users expect from search shortcuts.
begin
  if not edtSearch.Enabled then Exit;
  if not edtSearch.CanFocus then Exit;

  edtSearch.SetFocus;
  edtSearch.SelectAll;
end;

procedure TMain.mnuFolderViewClick(Sender: TObject);
begin
  btnViewFoldersClick(Sender);
end;

procedure TMain.mnuLargestFilesClick(Sender: TObject);
begin
  btnViewLargestFilesClick(Sender);
end;

procedure TMain.mnuLargestFoldersClick(Sender: TObject);
begin
  btnViewLargestFoldersClick(Sender);
end;

procedure TMain.mnuAboutClick(Sender: TObject);
begin
  MessageDlg(
    'DiskMap Pro v1.0' + sLineBreak + sLineBreak +
    'A Windows disk usage analyzer.' + sLineBreak + sLineBreak +
    'Built with Delphi 12.',
    mtInformation, [mbOK], 0);
end;

end.
