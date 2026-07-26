unit uScanResult;

interface

uses
  uScanSummary,
  uFolderInfo,
  uStatisticsResult;

type
  // Top-level result of one scan operation.
  //
  // OWNERSHIP:
  //   Owns RootFolder (which owns the entire tree of TFolderInfo and TFileInfo).
  //   Owns Statistics (which holds top-N lists as weak references INTO the tree).
  //   Summary is a record (value type).
  //
  //   Order of destruction matters: Statistics is freed first (it just frees
  //   its lists, not the items inside), then RootFolder (which cascades and
  //   frees every TFolderInfo and TFileInfo). Any other order risks a
  //   dangling-pointer touch if we ever introduce iteration during destruction.
  //
  // LIFETIME:
  //   Created by TScanEngine.Scan. Returned to the caller (TScanThread),
  //   which hands it off to TMain via DetachResult. TMain holds it in
  //   FLastScanResult until the next scan replaces it or the app closes.
  TScanResult = class
  private
    FRootFolder: TFolderInfo;
    FSummary: TScanSummary;
    FStatistics: TStatisticsResult;
  public
    constructor Create;
    destructor Destroy; override;

    procedure SetRootFolder(AFolder: TFolderInfo);

    property RootFolder: TFolderInfo read FRootFolder;

    // Value-type record. Direct read/write access so the engine can write
    // into it during a scan and the UI can read it afterwards.
    property Summary: TScanSummary read FSummary write FSummary;

    // Owned. Always non-nil after construction (populated by the
    // statistics engine during Scan). If no statistics have been computed
    // yet, both TopFiles and TopFolders inside are empty lists.
    property Statistics: TStatisticsResult read FStatistics;
  end;

implementation

constructor TScanResult.Create;
begin
  inherited;
  FRootFolder := nil;
  FSummary.Reset;
  FStatistics := TStatisticsResult.Create;
end;

destructor TScanResult.Destroy;
begin
  // Free Statistics FIRST. It only frees its own lists (which hold weak
  // references), never the tree items. Then the root free cascades and
  // frees every actual TFileInfo/TFolderInfo object.
  FStatistics.Free;
  FRootFolder.Free;
  inherited;
end;

procedure TScanResult.SetRootFolder(AFolder: TFolderInfo);
begin
  if Assigned(FRootFolder) and (FRootFolder <> AFolder) then
    FRootFolder.Free;
  FRootFolder := AFolder;
end;

end.
