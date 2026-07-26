unit uFileInfo;

interface

uses
  System.SysUtils;

type
  // Represents a single file discovered by the scan engine.
  //
  // OWNERSHIP:
  //   Owned by its parent TFolderInfo (see TFolderInfo.Files, which is a
  //   TObjectList<TFileInfo> with OwnsObjects = True). Never freed by any
  //   other code path. Freeing the parent folder cascades and frees all
  //   its files automatically.
  //
  // WHY ParentFolder IS TYPED AS TObject:
  //   TFileInfo lives in this unit, TFolderInfo lives in uFolderInfo.pas.
  //   uFolderInfo needs the full TFileInfo class in its interface section
  //   because it declares TObjectList<TFileInfo>. Delphi cannot resolve a
  //   circular interface-uses (a would-use-b, b would-use-a), and forward
  //   class declarations must be fully defined in the same interface.
  //
  //   So we type the parent reference as TObject in this unit, and callers
  //   who need to access folder-specific fields cast it to TFolderInfo:
  //     var Parent: TFolderInfo;
  //     Parent := TFolderInfo(SomeFile.ParentFolder);
  //
  //   This is a weak reference either way - we never free through it.
  TFileInfo = class
  private
    FName: string;
    FFullPath: string;
    FExtension: string;
    FSize: Int64;
    FModifiedDate: TDateTime;
    FAttributes: Integer;
    FParentFolder: TObject;
  public
    // Populates all fields at construction. The scan engine passes in the
    // values it already has from TSearchRec, so the file object is fully
    // initialised the moment it is created.
    constructor Create(AParentFolder: TObject;
      const AParentPath, AName: string;
      ASize: Int64; AModifiedDate: TDateTime; AAttributes: Integer);

    property Name: string read FName;
    property FullPath: string read FFullPath;
    property Extension: string read FExtension;
    property Size: Int64 read FSize;
    property ModifiedDate: TDateTime read FModifiedDate;
    property Attributes: Integer read FAttributes;

    // Callers should cast to TFolderInfo when they need folder-specific
    // fields. See the class comment above for why this is TObject.
    property ParentFolder: TObject read FParentFolder;
  end;

implementation

constructor TFileInfo.Create(AParentFolder: TObject;
  const AParentPath, AName: string;
  ASize: Int64; AModifiedDate: TDateTime; AAttributes: Integer);
begin
  inherited Create;
  FParentFolder := AParentFolder;
  FName := AName;
  FFullPath := IncludeTrailingPathDelimiter(AParentPath) + AName;
  FExtension := ExtractFileExt(AName);
  FSize := ASize;
  FModifiedDate := AModifiedDate;
  FAttributes := AAttributes;
end;

end.
