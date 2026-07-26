unit uSearchEngine;

interface

uses
  System.Generics.Collections,
  uFileInfo,
  uFolderInfo;

type
  // Search criteria. Currently just a text query plus the path-matching
  // toggle, but structured as a record so future filters slot in without
  // changing the Search() signature or any calling code:
  //
  //   MinSize, MaxSize: Int64;
  //   ModifiedAfter, ModifiedBefore: TDateTime;
  //   ExtensionFilter: string;
  //   UseRegex: Boolean;
  //
  // The engine would simply AND these together with the text match. Callers
  // that don't set them get today's behavior.
  TSearchCriteria = record
    Query: string;        // substring to match, case-insensitive
    SearchPaths: Boolean; // also match against full path, not just name
  end;

  // Results of one search. Holds weak references into the scan tree - the
  // same non-owning pattern as TStatisticsResult. The lists are owned by
  // this object; the TFileInfo/TFolderInfo items are NOT.
  //
  // Separated into files and folders so the UI can apply its folders-first
  // display convention and per-type comparators without re-filtering.
  TSearchResult = class
  private
    FFiles: TList<TFileInfo>;
    FFolders: TList<TFolderInfo>;
    FTotalMatches: Integer;
    FTruncated: Boolean;
  public
    constructor Create;
    destructor Destroy; override;

    property Files: TList<TFileInfo> read FFiles;
    property Folders: TList<TFolderInfo> read FFolders;

    // Total matches found across the whole tree, even if display was capped.
    property TotalMatches: Integer read FTotalMatches write FTotalMatches;

    // True when TotalMatches exceeded the cap and the lists hold only the
    // first N. Lets the UI show "showing first 1000 of 15423".
    property Truncated: Boolean read FTruncated write FTruncated;
  end;

  // Searches an already-built scan tree entirely in memory.
  //
  // ARCHITECTURE:
  //   Reads the TFolderInfo tree. Never touches disk - no FindFirst,
  //   DirectoryExists, or any filesystem API. Knows nothing about the UI.
  //   Returns a TSearchResult of weak references; the caller decides how
  //   to display them.
  //
  //   The match test is factored into a private method so future criteria
  //   (size, date, regex) extend one place without disturbing the walk.
  TSearchEngine = class
  private
    FMaxResults: Integer;
    function MatchesFile(AFile: TFileInfo;
      const ACriteria: TSearchCriteria; const ALowerQuery: string): Boolean;
    function MatchesFolder(AFolder: TFolderInfo;
      const ACriteria: TSearchCriteria; const ALowerQuery: string): Boolean;
    procedure SearchRecursive(AFolder: TFolderInfo;
      const ACriteria: TSearchCriteria; const ALowerQuery: string;
      AResult: TSearchResult);
  public
    // AMaxResults caps how many matches are stored for display. The walk
    // still counts every match (for TotalMatches) but stops adding to the
    // lists once the cap is hit. 0 means unlimited.
    constructor Create(AMaxResults: Integer = 0);

    // Walks the tree under ARoot, returns a freshly allocated TSearchResult.
    // Caller owns it and must free it. An empty query returns an empty
    // result (no matches), not everything.
    function Search(ARoot: TFolderInfo;
      const ACriteria: TSearchCriteria): TSearchResult;
  end;

implementation

uses
  System.SysUtils;

// ============================================================================
// TSearchResult
// ============================================================================

constructor TSearchResult.Create;
begin
  inherited;
  FFiles := TList<TFileInfo>.Create;
  FFolders := TList<TFolderInfo>.Create;
  FTotalMatches := 0;
  FTruncated := False;
end;

destructor TSearchResult.Destroy;
begin
  // Only the lists are ours. The items belong to the scan tree.
  FFiles.Free;
  FFolders.Free;
  inherited;
end;

// ============================================================================
// TSearchEngine
// ============================================================================

constructor TSearchEngine.Create(AMaxResults: Integer = 0);
begin
  inherited Create;
  FMaxResults := AMaxResults;
end;

function TSearchEngine.MatchesFile(AFile: TFileInfo;
  const ACriteria: TSearchCriteria; const ALowerQuery: string): Boolean;
// Text match against the file name (which includes the extension, so
// searching "pdf" finds "report.pdf"). If SearchPaths is on, also try the
// full path. Case-insensitive via pre-lowercased query and lowercased
// candidate.
//
// Future filters (size, date, extension) would AND in here.
begin
  Result := Pos(ALowerQuery, LowerCase(AFile.Name)) > 0;

  if (not Result) and ACriteria.SearchPaths then
    Result := Pos(ALowerQuery, LowerCase(AFile.FullPath)) > 0;
end;

function TSearchEngine.MatchesFolder(AFolder: TFolderInfo;
  const ACriteria: TSearchCriteria; const ALowerQuery: string): Boolean;
begin
  Result := Pos(ALowerQuery, LowerCase(AFolder.Name)) > 0;

  if (not Result) and ACriteria.SearchPaths then
    Result := Pos(ALowerQuery, LowerCase(AFolder.FullPath)) > 0;
end;

procedure TSearchEngine.SearchRecursive(AFolder: TFolderInfo;
  const ACriteria: TSearchCriteria; const ALowerQuery: string;
  AResult: TSearchResult);
// Depth-first walk. Tests this folder's files, tests each child folder,
// then recurses into it. Every match increments TotalMatches; matches are
// only added to the display lists while under the cap.
var
  FileEntry: TFileInfo;
  ChildFolder: TFolderInfo;
  UnderCap: Boolean;
begin
  // Files directly in this folder.
  for FileEntry in AFolder.Files do
  begin
    if MatchesFile(FileEntry, ACriteria, ALowerQuery) then
    begin
      AResult.TotalMatches := AResult.TotalMatches + 1;
      UnderCap := (FMaxResults = 0) or
        (AResult.Files.Count + AResult.Folders.Count < FMaxResults);
      if UnderCap then
        AResult.Files.Add(FileEntry)
      else
        AResult.Truncated := True;
    end;
  end;

  // Child folders: test each, then descend.
  for ChildFolder in AFolder.ChildFolders do
  begin
    if MatchesFolder(ChildFolder, ACriteria, ALowerQuery) then
    begin
      AResult.TotalMatches := AResult.TotalMatches + 1;
      UnderCap := (FMaxResults = 0) or
        (AResult.Files.Count + AResult.Folders.Count < FMaxResults);
      if UnderCap then
        AResult.Folders.Add(ChildFolder)
      else
        AResult.Truncated := True;
    end;

    SearchRecursive(ChildFolder, ACriteria, ALowerQuery, AResult);
  end;
end;

function TSearchEngine.Search(ARoot: TFolderInfo;
  const ACriteria: TSearchCriteria): TSearchResult;
var
  LowerQuery: string;
begin
  Result := TSearchResult.Create;

  // Empty query matches nothing (rather than everything). The caller
  // enforces a minimum length too, but guard here so the engine is safe
  // to call directly.
  if Trim(ACriteria.Query) = '' then Exit;
  if not Assigned(ARoot) then Exit;

  LowerQuery := LowerCase(ACriteria.Query);

  // The root folder itself is not tested - it's the scan root and always
  // "contains" the query trivially in its path. We match its descendants.
  SearchRecursive(ARoot, ACriteria, LowerQuery, Result);
end;

end.
