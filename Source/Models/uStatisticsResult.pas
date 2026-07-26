unit uStatisticsResult;

interface

uses
  System.Generics.Collections,
  uFileInfo,
  uFolderInfo;

type
  // Container for derived analytics computed from a scanned tree.
  //
  // OWNERSHIP:
  //   TStatisticsResult owns the LISTS themselves but NOT the items inside them.
  //   The items are TFileInfo and TFolderInfo pointers that live inside the
  //   scan tree owned by TScanResult. Weak references, exact same pattern as
  //   TTreeNode.Data and TListItem.Data.
  //
  //   This is why the fields are TList<T>, not TObjectList<T>. If we used
  //   an owning list, freeing TStatisticsResult would free the file/folder
  //   objects, and then TScanResult's cascade-free would double-free them.
  //
  // ROLE IN THE ARCHITECTURE:
  //   TScanResult   = the raw scanned filesystem model
  //   TStatisticsResult = derived analytics on top of that model
  //   TStatisticsEngine = the code that populates one from the other
  //
  //   Future analytics slot in here without touching TScanResult:
  //     - TopFilesByExtension: TDictionary<string, TList<TFileInfo>>
  //     - DuplicateGroups: TObjectList<TDuplicateGroup>
  //     - OldestFiles / NewestFiles: TList<TFileInfo>
  //     - EmptyFolders: TList<TFolderInfo>
  //     - etc.
  TStatisticsResult = class
  private
    FTopFiles: TList<TFileInfo>;
    FTopFolders: TList<TFolderInfo>;
  public
    constructor Create;
    destructor Destroy; override;

    // Descending by size. Cap set by TStatisticsEngine (currently 100).
    property TopFiles: TList<TFileInfo> read FTopFiles;

    // Descending by recursive size. Same cap.
    property TopFolders: TList<TFolderInfo> read FTopFolders;
  end;

implementation

constructor TStatisticsResult.Create;
begin
  inherited;
  // Non-owning lists. Items belong to the scan tree.
  FTopFiles := TList<TFileInfo>.Create;
  FTopFolders := TList<TFolderInfo>.Create;
end;

destructor TStatisticsResult.Destroy;
begin
  // Only free the lists themselves. The pointers inside them refer to
  // TFileInfo/TFolderInfo objects owned by the scan tree - do NOT touch them.
  FTopFiles.Free;
  FTopFolders.Free;
  inherited;
end;

end.
