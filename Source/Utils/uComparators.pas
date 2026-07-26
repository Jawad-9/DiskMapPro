unit uComparators;

interface

uses
  System.Generics.Defaults,
  uFileInfo,
  uFolderInfo;

type
  // Natural sort helper. Wraps Windows StrCmpLogicalW so "File10" sorts
  // after "File2" (the way humans read numbers) instead of after "File1"
  // (raw lexical order). Matches Windows Explorer's built-in behavior.
  TNaturalSort = class
  public
    class function Compare(const A, B: string): Integer; static;
  end;

  // Comparator factories for TFileInfo.
  //
  // Each returns an IComparer<TFileInfo> that TArray.Sort can consume.
  // The AAscending parameter flips the sort direction without needing a
  // second factory per direction.
  //
  // Text-based comparators (ByName, ByExtension, ByFullPath) use natural
  // sort. Numeric/temporal comparators (BySize, ByModified) use direct
  // comparison. Any comparator that ties on its primary key falls back to
  // natural sort by Name for a stable secondary order.
  TFileComparers = class
  public
    class function ByName(AAscending: Boolean): IComparer<TFileInfo>; static;
    class function BySize(AAscending: Boolean): IComparer<TFileInfo>; static;
    class function ByExtension(AAscending: Boolean): IComparer<TFileInfo>; static;
    class function ByModified(AAscending: Boolean): IComparer<TFileInfo>; static;
    class function ByFullPath(AAscending: Boolean): IComparer<TFileInfo>; static;
  end;

  // Comparator factories for TFolderInfo.
  //
  // Same conventions as TFileComparers. Note that the numeric comparators
  // read the recursive statistics fields (RecursiveSize, RecursiveFileCount,
  // RecursiveFolderCount) - the ones populated by TStatisticsEngine after
  // the scan.
  TFolderComparers = class
  public
    class function ByName(AAscending: Boolean): IComparer<TFolderInfo>; static;
    class function ByRecursiveSize(AAscending: Boolean): IComparer<TFolderInfo>; static;
    class function ByRecursiveFileCount(AAscending: Boolean): IComparer<TFolderInfo>; static;
    class function ByRecursiveFolderCount(AAscending: Boolean): IComparer<TFolderInfo>; static;
    class function ByFullPath(AAscending: Boolean): IComparer<TFolderInfo>; static;
  end;

implementation

// StrCmpLogicalW is the Windows Shell "natural" comparator. Ships with
// every version of Windows since XP inside shlwapi.dll. Wide-only, but our
// strings are already UnicodeString so PChar = PWideChar - no conversion.
function StrCmpLogicalW(psz1, psz2: PWideChar): Integer; stdcall;
  external 'shlwapi.dll';

// ============================================================================
// TNaturalSort
// ============================================================================

class function TNaturalSort.Compare(const A, B: string): Integer;
begin
  Result := StrCmpLogicalW(PChar(A), PChar(B));
end;

// ============================================================================
// TFileComparers
// ============================================================================

class function TFileComparers.ByName(AAscending: Boolean): IComparer<TFileInfo>;
begin
  Result := TComparer<TFileInfo>.Construct(
    function(const A, B: TFileInfo): Integer
    begin
      Result := TNaturalSort.Compare(A.Name, B.Name);
      if not AAscending then
        Result := -Result;
    end);
end;

class function TFileComparers.BySize(AAscending: Boolean): IComparer<TFileInfo>;
begin
  Result := TComparer<TFileInfo>.Construct(
    function(const A, B: TFileInfo): Integer
    begin
      if A.Size < B.Size then Result := -1
      else if A.Size > B.Size then Result := 1
      else Result := 0;
      if not AAscending then
        Result := -Result;
      // Secondary sort by name (always ascending) for consistent tie order.
      if Result = 0 then
        Result := TNaturalSort.Compare(A.Name, B.Name);
    end);
end;

class function TFileComparers.ByExtension(AAscending: Boolean): IComparer<TFileInfo>;
begin
  Result := TComparer<TFileInfo>.Construct(
    function(const A, B: TFileInfo): Integer
    begin
      Result := TNaturalSort.Compare(A.Extension, B.Extension);
      if not AAscending then
        Result := -Result;
      if Result = 0 then
        Result := TNaturalSort.Compare(A.Name, B.Name);
    end);
end;

class function TFileComparers.ByModified(AAscending: Boolean): IComparer<TFileInfo>;
begin
  Result := TComparer<TFileInfo>.Construct(
    function(const A, B: TFileInfo): Integer
    begin
      if A.ModifiedDate < B.ModifiedDate then Result := -1
      else if A.ModifiedDate > B.ModifiedDate then Result := 1
      else Result := 0;
      if not AAscending then
        Result := -Result;
      if Result = 0 then
        Result := TNaturalSort.Compare(A.Name, B.Name);
    end);
end;

class function TFileComparers.ByFullPath(AAscending: Boolean): IComparer<TFileInfo>;
begin
  Result := TComparer<TFileInfo>.Construct(
    function(const A, B: TFileInfo): Integer
    begin
      Result := TNaturalSort.Compare(A.FullPath, B.FullPath);
      if not AAscending then
        Result := -Result;
    end);
end;

// ============================================================================
// TFolderComparers
// ============================================================================

class function TFolderComparers.ByName(AAscending: Boolean): IComparer<TFolderInfo>;
begin
  Result := TComparer<TFolderInfo>.Construct(
    function(const A, B: TFolderInfo): Integer
    begin
      Result := TNaturalSort.Compare(A.Name, B.Name);
      if not AAscending then
        Result := -Result;
    end);
end;

class function TFolderComparers.ByRecursiveSize(
  AAscending: Boolean): IComparer<TFolderInfo>;
begin
  Result := TComparer<TFolderInfo>.Construct(
    function(const A, B: TFolderInfo): Integer
    begin
      if A.RecursiveSize < B.RecursiveSize then Result := -1
      else if A.RecursiveSize > B.RecursiveSize then Result := 1
      else Result := 0;
      if not AAscending then
        Result := -Result;
      if Result = 0 then
        Result := TNaturalSort.Compare(A.Name, B.Name);
    end);
end;

class function TFolderComparers.ByRecursiveFileCount(
  AAscending: Boolean): IComparer<TFolderInfo>;
begin
  Result := TComparer<TFolderInfo>.Construct(
    function(const A, B: TFolderInfo): Integer
    begin
      if A.RecursiveFileCount < B.RecursiveFileCount then Result := -1
      else if A.RecursiveFileCount > B.RecursiveFileCount then Result := 1
      else Result := 0;
      if not AAscending then
        Result := -Result;
      if Result = 0 then
        Result := TNaturalSort.Compare(A.Name, B.Name);
    end);
end;

class function TFolderComparers.ByRecursiveFolderCount(
  AAscending: Boolean): IComparer<TFolderInfo>;
begin
  Result := TComparer<TFolderInfo>.Construct(
    function(const A, B: TFolderInfo): Integer
    begin
      if A.RecursiveFolderCount < B.RecursiveFolderCount then Result := -1
      else if A.RecursiveFolderCount > B.RecursiveFolderCount then Result := 1
      else Result := 0;
      if not AAscending then
        Result := -Result;
      if Result = 0 then
        Result := TNaturalSort.Compare(A.Name, B.Name);
    end);
end;

class function TFolderComparers.ByFullPath(
  AAscending: Boolean): IComparer<TFolderInfo>;
begin
  Result := TComparer<TFolderInfo>.Construct(
    function(const A, B: TFolderInfo): Integer
    begin
      Result := TNaturalSort.Compare(A.FullPath, B.FullPath);
      if not AAscending then
        Result := -Result;
    end);
end;

end.
