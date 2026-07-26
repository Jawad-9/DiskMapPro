unit uFolderInfo;

interface

uses
  System.Generics.Collections,
  uFileInfo;

type
  // Represents a single folder in the scanned tree.
  //
  // OWNERSHIP RULES:
  //   - Owns its files (FFiles is TObjectList<TFileInfo>.Create(True))
  //   - Owns its child folders (FChildFolders is TObjectList<TFolderInfo>.Create(True))
  //   - Does NOT own its parent (FParentFolder is a weak reference)
  //
  // COUNTERS:
  //   Phase 5 introduced DIRECT counters (this folder only):
  //     DirectSize, DirectFileCount, DirectFolderCount
  //   Phase 8 introduced RECURSIVE counters (this folder + all descendants):
  //     RecursiveSize, RecursiveFileCount, RecursiveFolderCount
  //
  //   Direct counters are updated by the scan engine during traversal.
  //   Recursive counters are populated in a separate pass by the statistics
  //   engine (uStatisticsEngine) after the scan is complete. Until that pass
  //   runs, they are all zero.
  TFolderInfo = class
  private
    FName: string;
    FFullPath: string;
    FParentFolder: TFolderInfo;
    FChildFolders: TObjectList<TFolderInfo>;
    FFiles: TObjectList<TFileInfo>;
    FDirectSize: Int64;
    FDirectFileCount: Integer;
    FDirectFolderCount: Integer;
    FRecursiveSize: Int64;
    FRecursiveFileCount: Int64;
    FRecursiveFolderCount: Int64;
  public
    constructor Create(const AParentFolder: TFolderInfo;
      const AFullPath, AName: string);
    destructor Destroy; override;

    // Called by the scan engine during traversal.
    procedure AddFile(AFile: TFileInfo);
    procedure AddChildFolder(AFolder: TFolderInfo);

    // Called by the statistics engine after the scan completes.
    // Encapsulates the write so the walker code cannot accidentally touch
    // these fields directly.
    procedure SetRecursiveStats(ASize: Int64; AFileCount, AFolderCount: Int64);

    property Name: string read FName;
    property FullPath: string read FFullPath;
    property ParentFolder: TFolderInfo read FParentFolder;
    property ChildFolders: TObjectList<TFolderInfo> read FChildFolders;
    property Files: TObjectList<TFileInfo> read FFiles;

    // Direct = this folder only.
    property DirectSize: Int64 read FDirectSize;
    property DirectFileCount: Integer read FDirectFileCount;
    property DirectFolderCount: Integer read FDirectFolderCount;

    // Recursive = this folder + every descendant folder combined.
    // Populated by uStatisticsEngine.TStatisticsEngine.Compute after scan.
    property RecursiveSize: Int64 read FRecursiveSize;
    property RecursiveFileCount: Int64 read FRecursiveFileCount;
    property RecursiveFolderCount: Int64 read FRecursiveFolderCount;
  end;

implementation

constructor TFolderInfo.Create(const AParentFolder: TFolderInfo;
  const AFullPath, AName: string);
begin
  inherited Create;
  FParentFolder := AParentFolder;
  FFullPath := AFullPath;
  FName := AName;

  FChildFolders := TObjectList<TFolderInfo>.Create(True);
  FFiles := TObjectList<TFileInfo>.Create(True);

  FDirectSize := 0;
  FDirectFileCount := 0;
  FDirectFolderCount := 0;
  FRecursiveSize := 0;
  FRecursiveFileCount := 0;
  FRecursiveFolderCount := 0;
end;

destructor TFolderInfo.Destroy;
begin
  FFiles.Free;
  FChildFolders.Free;
  inherited;
end;

procedure TFolderInfo.AddFile(AFile: TFileInfo);
begin
  FFiles.Add(AFile);
  Inc(FDirectFileCount);
  Inc(FDirectSize, AFile.Size);
end;

procedure TFolderInfo.AddChildFolder(AFolder: TFolderInfo);
begin
  FChildFolders.Add(AFolder);
  Inc(FDirectFolderCount);
end;

procedure TFolderInfo.SetRecursiveStats(ASize: Int64;
  AFileCount, AFolderCount: Int64);
begin
  FRecursiveSize := ASize;
  FRecursiveFileCount := AFileCount;
  FRecursiveFolderCount := AFolderCount;
end;

end.
