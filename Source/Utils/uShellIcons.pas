unit uShellIcons;

interface

uses
  Winapi.Windows,
  System.Classes,
  System.Generics.Collections,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.ImgList;

type
  // Provides Windows shell icons to the UI layer.
  //
  // OWNERSHIP AND LIFETIME:
  //   Owned by TMain. Created in FormCreate, freed in FormDestroy.
  //   Explicitly NOT a singleton - we only have one form, so a singleton
  //   would just be global state without benefit.
  //
  // WHY IT'S A WRAPPER, NOT A DIRECT VCL COMPONENT:
  //   The Windows shell exposes its icons via a system-wide HIMAGELIST
  //   handle. VCL doesn't provide a built-in "system image list"
  //   component - the standard idiom is to create a plain TImageList,
  //   attach the shell's HIMAGELIST to it, and set ShareImages := True.
  //
  //   ShareImages := True is CRITICAL. Without it, TImageList's destructor
  //   would try to destroy the Windows-owned HIMAGELIST, corrupting the
  //   shell for the entire process (and possibly other apps too). Setting
  //   ShareImages := True makes VCL treat the handle as read-only.
  //
  // WHAT IT PROVIDES:
  //   - SystemImageList: assign this to TTreeView.Images and
  //     TListView.SmallImages so VCL knows where to render icons from.
  //   - GetFolderIconIndex: one generic folder icon for every folder.
  //   - GetFileIconIndex(extension): the right icon for each file type,
  //     cached by extension so we look up '.pdf' once no matter how
  //     many PDFs the tree contains.
  TShellIconProvider = class
  private
    FImageList: TImageList;
    FFolderIconIndex: Integer;
    FDefaultFileIconIndex: Integer;

    // Extension -> icon index cache. Keys are lowercased, dot-prefixed
    // ('.pdf', '.docx', ''). A typical scan produces 100-300 unique
    // extensions, so cache size stays small.
    FExtensionCache: TDictionary<string, Integer>;

    procedure AttachSystemImageList;
    function LookupIconIndex(const APath: string; AAttributes: DWORD): Integer;
  public
    constructor Create;
    destructor Destroy; override;

    // Assign this to TTreeView.Images and TListView.SmallImages during
    // form setup. Both controls can share it safely.
    property SystemImageList: TImageList read FImageList;

    // Same icon for every folder. Constant-time lookup.
    function GetFolderIconIndex: Integer;

    // Icon for a file with the given extension. Extension should include
    // the leading dot ('.pdf'). Case-insensitive.
    function GetFileIconIndex(const AExtension: string): Integer;
  end;

implementation

uses
  System.SysUtils,
  Winapi.ShellAPI;

constructor TShellIconProvider.Create;
begin
  inherited;
  FImageList := TImageList.Create(nil);
  FExtensionCache := TDictionary<string, Integer>.Create;
  FFolderIconIndex := -1;
  FDefaultFileIconIndex := -1;

  AttachSystemImageList;
end;

destructor TShellIconProvider.Destroy;
begin
  // The Windows-owned HIMAGELIST inside FImageList is NOT ours to destroy.
  // AttachSystemImageList set ShareImages := True precisely so that
  // FImageList.Destroy will leave the underlying handle alone.
  FImageList.Free;
  FExtensionCache.Free;
  inherited;
end;

procedure TShellIconProvider.AttachSystemImageList;
var
  FileInfo: TSHFileInfo;
  ImgListHandle: NativeUInt;
begin
  FillChar(FileInfo, SizeOf(FileInfo), 0);

  // SHGetFileInfo with SHGFI_SYSICONINDEX returns the HIMAGELIST handle of
  // the Windows shell's small-icon image list. The path we pass is
  // effectively ignored for handle retrieval, but must be non-empty; 'C:\'
  // is a safe universal choice.
  ImgListHandle := SHGetFileInfo(
    'C:\',
    0,
    FileInfo,
    SizeOf(FileInfo),
    SHGFI_SYSICONINDEX or SHGFI_SMALLICON);

  if ImgListHandle = 0 then Exit; // shell unavailable - icons just won't show

  FImageList.Handle := THandle(ImgListHandle);
  FImageList.ShareImages := True;

  // Precompute the two icons we use most: a generic folder icon and a
  // generic file icon. Both cached so we never look them up again.
  FFolderIconIndex := LookupIconIndex('folder', FILE_ATTRIBUTE_DIRECTORY);
  FDefaultFileIconIndex := LookupIconIndex('unknown', FILE_ATTRIBUTE_NORMAL);
end;

function TShellIconProvider.LookupIconIndex(const APath: string;
  AAttributes: DWORD): Integer;
// Asks the shell for the icon index that corresponds to a given path and
// attributes. SHGFI_USEFILEATTRIBUTES is the important flag: it tells the
// shell to classify by name and attributes only, without touching the
// disk. Critical when scanning 150K+ folders.
var
  FileInfo: TSHFileInfo;
begin
  FillChar(FileInfo, SizeOf(FileInfo), 0);
  SHGetFileInfo(
    PChar(APath),
    AAttributes,
    FileInfo,
    SizeOf(FileInfo),
    SHGFI_SYSICONINDEX or SHGFI_SMALLICON or SHGFI_USEFILEATTRIBUTES);
  Result := FileInfo.iIcon;
end;

function TShellIconProvider.GetFolderIconIndex: Integer;
begin
  Result := FFolderIconIndex;
end;

function TShellIconProvider.GetFileIconIndex(const AExtension: string): Integer;
var
  Key: string;
  IconIndex: Integer;
begin
  if AExtension = '' then
    Exit(FDefaultFileIconIndex);

  Key := LowerCase(AExtension);
  if FExtensionCache.TryGetValue(Key, IconIndex) then
    Exit(IconIndex);

  // Synthesize a filename with the extension we want. 'x.pdf' looks
  // exactly like any other .pdf to the shell classifier - it doesn't
  // check disk (because of SHGFI_USEFILEATTRIBUTES).
  Result := LookupIconIndex('x' + Key, FILE_ATTRIBUTE_NORMAL);
  FExtensionCache.Add(Key, Result);
end;

end.
