unit uExportEngine;

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections,
  uScanSummary, uScanResult, uFileInfo, uFolderInfo;

type
  // Format the user selects in the dialog.
  TExportFormat = (efHTML, efCSV);

  // Options passed to Export(). OutputPath is a BASE path without extension -
  // the engine adds the appropriate extension and, for CSV, appends suffixes
  // for each generated file.
  TExportOptions = record
    Format: TExportFormat;
    OutputPath: string;
    IncludeFolderListing: Boolean; // CSV only, ignored for HTML
  end;

  // Result returned to the caller. On failure Success=False and
  // ErrorMessage explains why. On success GeneratedFiles lists the full
  // paths of every file written.
  TExportResult = record
    Success: Boolean;
    GeneratedFiles: TArray<string>;
    ErrorMessage: string;
  end;

  // Generates portable reports from a completed scan result.
  //
  // ARCHITECTURE:
  //   Reads TScanResult (the finished model). Writes files to disk.
  //   Never touches the disk to READ - only to write output.
  //   Never touches VCL, UI, or engine internals.
  //
  //   Single public entry point Export() dispatches to private format-
  //   specific writers. Adding new formats (JSON, Markdown, PDF) later
  //   only requires new private methods plus a new TExportFormat value.
  //
  // OUTPUT FILES:
  //   HTML: writes {OutputPath}.html - single self-contained file with
  //     embedded CSS. Sections: header, summary, largest files,
  //     largest folders. Folder listing intentionally excluded (per user
  //     design: HTML is a readable report, not a database dump).
  //
  //   CSV: writes three or four files:
  //     {OutputPath}-Summary.csv
  //     {OutputPath}-LargestFiles.csv
  //     {OutputPath}-LargestFolders.csv
  //     {OutputPath}-FolderListing.csv   (only if IncludeFolderListing)
  //
  //   All files: UTF-8 with BOM, CRLF line endings.
  TExportEngine = class
  private
    // Accumulates the paths written during a single Export() call so
    // the result can enumerate them for the caller.
    FGeneratedFiles: TList<string>;

    // Dispatchers
    procedure ExportHTML(AScanResult: TScanResult; const ABasePath: string);
    procedure ExportCSV(AScanResult: TScanResult; const ABasePath: string;
      AIncludeListing: Boolean);

    // Individual file writers
    procedure WriteSummaryCSV(AScanResult: TScanResult; const APath: string);
    procedure WriteLargestFilesCSV(AScanResult: TScanResult; const APath: string);
    procedure WriteLargestFoldersCSV(AScanResult: TScanResult; const APath: string);
    procedure WriteFolderListingCSV(AScanResult: TScanResult; const APath: string);
    procedure WriteHtmlReport(AScanResult: TScanResult; const APath: string);

    // Depth-first walker used by the folder listing CSV.
    procedure WriteFolderRecursive(AWriter: TStreamWriter;
      AFolder: TFolderInfo; ADepth: Integer);

    // Formatting helpers
    function CsvEscape(const S: string): string;
    function CsvRow(const AValues: array of string): string;
    function HtmlEscape(const S: string): string;

    procedure AddGeneratedFile(const APath: string);
  public
    constructor Create;
    destructor Destroy; override;

    function Export(AScanResult: TScanResult;
      const AOptions: TExportOptions): TExportResult;
  end;

implementation

uses
  uFormatting;

// The full HTML shell. Placed here as constants so the WriteHtmlReport
// method stays readable and the visual design lives in one place. If you
// want to restyle the report, all the CSS is here.
const
  HTML_HEAD_OPEN =
    '<!DOCTYPE html>' + sLineBreak +
    '<html lang="en">' + sLineBreak +
    '<head>' + sLineBreak +
    '<meta charset="UTF-8">' + sLineBreak +
    '<meta name="viewport" content="width=device-width, initial-scale=1">' + sLineBreak +
    '<title>DiskMap Pro Scan Report</title>' + sLineBreak +
    '<style>' + sLineBreak +
    '* { box-sizing: border-box; }' + sLineBreak +
    'body {' + sLineBreak +
    '  font-family: ''Segoe UI'', -apple-system, BlinkMacSystemFont, system-ui, sans-serif;' + sLineBreak +
    '  margin: 0; padding: 40px 20px;' + sLineBreak +
    '  background: #f5f7fa; color: #1a202c;' + sLineBreak +
    '  line-height: 1.5; font-size: 14px;' + sLineBreak +
    '}' + sLineBreak +
    '.container { max-width: 1400px; margin: 0 auto; }' + sLineBreak +
    'header {' + sLineBreak +
    '  background: linear-gradient(135deg, #4c51bf, #6b46c1);' + sLineBreak +
    '  color: white; padding: 40px;' + sLineBreak +
    '  border-radius: 16px; margin-bottom: 32px;' + sLineBreak +
    '  box-shadow: 0 4px 20px rgba(0,0,0,0.08);' + sLineBreak +
    '}' + sLineBreak +
    'header h1 { margin: 0 0 16px; font-size: 32px; font-weight: 600; letter-spacing: -0.5px; }' + sLineBreak +
    '.meta { display: flex; flex-wrap: wrap; gap: 24px 40px; font-size: 14px; }' + sLineBreak +
    '.meta > div { display: flex; flex-direction: column; }' + sLineBreak +
    '.meta .label { font-size: 11px; text-transform: uppercase; letter-spacing: 1px; opacity: 0.75; margin-bottom: 4px; }' + sLineBreak +
    '.meta .value { font-weight: 500; word-break: break-all; }' + sLineBreak +
    'section { background: white; padding: 32px; border-radius: 16px; margin-bottom: 24px; box-shadow: 0 2px 12px rgba(0,0,0,0.06); }' + sLineBreak +
    'section h2 { margin: 0 0 24px; font-size: 22px; font-weight: 600; color: #2d3748; padding-bottom: 12px; border-bottom: 2px solid #edf2f7; }' + sLineBreak +
    '.summary-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); gap: 16px; }' + sLineBreak +
    '.summary-item { padding: 14px 18px; background: #f7fafc; border-radius: 8px; border-left: 3px solid #667eea; }' + sLineBreak +
    '.summary-item .label { font-size: 11px; text-transform: uppercase; letter-spacing: 0.5px; color: #718096; margin-bottom: 6px; }' + sLineBreak +
    '.summary-item .value { font-size: 16px; font-weight: 600; color: #2d3748; word-break: break-word; }' + sLineBreak +
    'table { width: 100%; border-collapse: collapse; font-size: 13px; }' + sLineBreak +
    'thead th { background: #f7fafc; color: #4a5568; padding: 12px 16px; text-align: left; font-weight: 600; text-transform: uppercase; font-size: 11px; letter-spacing: 0.5px; border-bottom: 2px solid #e2e8f0; position: sticky; top: 0; z-index: 10; }' + sLineBreak +
    'tbody td { padding: 10px 16px; border-bottom: 1px solid #edf2f7; vertical-align: top; }' + sLineBreak +
    'tbody tr:nth-child(even) { background: #f9fafb; }' + sLineBreak +
    'tbody tr:hover { background: #edf2f7; }' + sLineBreak +
    '.num { text-align: right; font-variant-numeric: tabular-nums; white-space: nowrap; }' + sLineBreak +
    '.path { font-family: ''Consolas'', ''Cascadia Code'', ''Fira Code'', monospace; color: #4a5568; font-size: 12px; word-break: break-all; }' + sLineBreak +
    'footer { text-align: center; color: #a0aec0; font-size: 12px; margin-top: 40px; padding-top: 24px; }' + sLineBreak +
    '@media (max-width: 768px) { body { padding: 16px 8px; } header, section { padding: 24px 16px; } }' + sLineBreak +
    '</style>' + sLineBreak +
    '</head>' + sLineBreak +
    '<body>' + sLineBreak +
    '<div class="container">' + sLineBreak;

  HTML_TAIL =
    '<footer>Generated by DiskMap Pro</footer>' + sLineBreak +
    '</div>' + sLineBreak +
    '</body>' + sLineBreak +
    '</html>' + sLineBreak;

// ============================================================================
// Constructor / destructor
// ============================================================================

constructor TExportEngine.Create;
begin
  inherited;
  FGeneratedFiles := TList<string>.Create;
end;

destructor TExportEngine.Destroy;
begin
  FGeneratedFiles.Free;
  inherited;
end;

// ============================================================================
// Public entry point
// ============================================================================

function TExportEngine.Export(AScanResult: TScanResult;
  const AOptions: TExportOptions): TExportResult;
begin
  Result.Success := False;
  Result.ErrorMessage := '';
  SetLength(Result.GeneratedFiles, 0);

  FGeneratedFiles.Clear;

  if not Assigned(AScanResult) then
  begin
    Result.ErrorMessage := 'No scan result to export.';
    Exit;
  end;

  if AOptions.OutputPath = '' then
  begin
    Result.ErrorMessage := 'Output path is empty.';
    Exit;
  end;

  try
    case AOptions.Format of
      efHTML: ExportHTML(AScanResult, AOptions.OutputPath);
      efCSV:  ExportCSV(AScanResult, AOptions.OutputPath, AOptions.IncludeFolderListing);
    end;
    Result.Success := True;
    Result.GeneratedFiles := FGeneratedFiles.ToArray;
  except
    on E: Exception do
    begin
      Result.Success := False;
      Result.ErrorMessage := E.Message;
      Result.GeneratedFiles := FGeneratedFiles.ToArray; // may include partial success
    end;
  end;
end;

// ============================================================================
// Dispatchers
// ============================================================================

procedure TExportEngine.ExportHTML(AScanResult: TScanResult;
  const ABasePath: string);
begin
  WriteHtmlReport(AScanResult, ABasePath + '.html');
end;

procedure TExportEngine.ExportCSV(AScanResult: TScanResult;
  const ABasePath: string; AIncludeListing: Boolean);
begin
  WriteSummaryCSV(AScanResult, ABasePath + '-Summary.csv');
  WriteLargestFilesCSV(AScanResult, ABasePath + '-LargestFiles.csv');
  WriteLargestFoldersCSV(AScanResult, ABasePath + '-LargestFolders.csv');
  if AIncludeListing then
    WriteFolderListingCSV(AScanResult, ABasePath + '-FolderListing.csv');
end;

// ============================================================================
// CSV writers
// ============================================================================

procedure TExportEngine.WriteSummaryCSV(AScanResult: TScanResult;
  const APath: string);
var
  Stream: TFileStream;
  Writer: TStreamWriter;
  S: TScanSummary;
  LargestFile: string;
begin
  S := AScanResult.Summary;

  Stream := TFileStream.Create(APath, fmCreate);
  try
    Writer := TStreamWriter.Create(Stream, TEncoding.UTF8);
    try
      Writer.WriteLine(CsvRow(['Metric', 'Value']));
      Writer.WriteLine(CsvRow(['Root Path', S.RootPath]));
      Writer.WriteLine(CsvRow(['Scan Date',
        FormatDateTime('yyyy-mm-dd hh:nn:ss', Now)]));
      Writer.WriteLine(CsvRow(['Files', IntToStr(S.TotalFiles)]));
      Writer.WriteLine(CsvRow(['Folders', IntToStr(S.TotalFolders)]));
      Writer.WriteLine(CsvRow(['Total Size (Bytes)', IntToStr(S.TotalBytes)]));
      Writer.WriteLine(CsvRow(['Total Size',
        TFormatting.FormatBytes(S.TotalBytes)]));

      if S.LargestFileName = '' then
        LargestFile := '-'
      else
        LargestFile := S.LargestFileName;
      Writer.WriteLine(CsvRow(['Largest File', LargestFile]));
      Writer.WriteLine(CsvRow(['Largest File Size (Bytes)',
        IntToStr(S.LargestFileSize)]));
      Writer.WriteLine(CsvRow(['Largest File Size',
        TFormatting.FormatBytes(S.LargestFileSize)]));

      Writer.WriteLine(CsvRow(['Scan Time (seconds)',
        Format('%.2f', [S.ElapsedSeconds])]));
      Writer.WriteLine(CsvRow(['Access Denied',
        IntToStr(S.AccessDeniedCount)]));
      Writer.WriteLine(CsvRow(['Skipped Junctions',
        IntToStr(S.SkippedFolders)]));
    finally
      Writer.Free;
    end;
  finally
    Stream.Free;
  end;

  AddGeneratedFile(APath);
end;

procedure TExportEngine.WriteLargestFilesCSV(AScanResult: TScanResult;
  const APath: string);
var
  Stream: TFileStream;
  Writer: TStreamWriter;
  FileEntry: TFileInfo;
begin
  Stream := TFileStream.Create(APath, fmCreate);
  try
    Writer := TStreamWriter.Create(Stream, TEncoding.UTF8);
    try
      Writer.WriteLine(CsvRow(
        ['Name', 'Size (Bytes)', 'Size', 'Modified', 'Path']));
      for FileEntry in AScanResult.Statistics.TopFiles do
        Writer.WriteLine(CsvRow([
          FileEntry.Name,
          IntToStr(FileEntry.Size),
          TFormatting.FormatBytes(FileEntry.Size),
          TFormatting.FormatDate(FileEntry.ModifiedDate),
          FileEntry.FullPath]));
    finally
      Writer.Free;
    end;
  finally
    Stream.Free;
  end;

  AddGeneratedFile(APath);
end;

procedure TExportEngine.WriteLargestFoldersCSV(AScanResult: TScanResult;
  const APath: string);
var
  Stream: TFileStream;
  Writer: TStreamWriter;
  Folder: TFolderInfo;
begin
  Stream := TFileStream.Create(APath, fmCreate);
  try
    Writer := TStreamWriter.Create(Stream, TEncoding.UTF8);
    try
      Writer.WriteLine(CsvRow(
        ['Name', 'Total Size (Bytes)', 'Total Size',
         'File Count', 'Folder Count', 'Path']));
      for Folder in AScanResult.Statistics.TopFolders do
        Writer.WriteLine(CsvRow([
          Folder.Name,
          IntToStr(Folder.RecursiveSize),
          TFormatting.FormatBytes(Folder.RecursiveSize),
          IntToStr(Folder.RecursiveFileCount),
          IntToStr(Folder.RecursiveFolderCount),
          Folder.FullPath]));
    finally
      Writer.Free;
    end;
  finally
    Stream.Free;
  end;

  AddGeneratedFile(APath);
end;

procedure TExportEngine.WriteFolderListingCSV(AScanResult: TScanResult;
  const APath: string);
var
  Stream: TFileStream;
  Writer: TStreamWriter;
begin
  if not Assigned(AScanResult.RootFolder) then Exit;

  Stream := TFileStream.Create(APath, fmCreate);
  try
    Writer := TStreamWriter.Create(Stream, TEncoding.UTF8);
    try
      Writer.WriteLine(CsvRow(
        ['Name', 'Full Path', 'Depth',
         'Recursive Size (Bytes)', 'Recursive Size',
         'File Count', 'Folder Count']));

      WriteFolderRecursive(Writer, AScanResult.RootFolder, 0);
    finally
      Writer.Free;
    end;
  finally
    Stream.Free;
  end;

  AddGeneratedFile(APath);
end;

procedure TExportEngine.WriteFolderRecursive(AWriter: TStreamWriter;
  AFolder: TFolderInfo; ADepth: Integer);
// Depth-first traversal writing one row per folder. Matches the shape of
// the TreeView so users comparing the CSV to the UI find the same order.
var
  Child: TFolderInfo;
begin
  AWriter.WriteLine(CsvRow([
    AFolder.Name,
    AFolder.FullPath,
    IntToStr(ADepth),
    IntToStr(AFolder.RecursiveSize),
    TFormatting.FormatBytes(AFolder.RecursiveSize),
    IntToStr(AFolder.RecursiveFileCount),
    IntToStr(AFolder.RecursiveFolderCount)]));

  for Child in AFolder.ChildFolders do
    WriteFolderRecursive(AWriter, Child, ADepth + 1);
end;

// ============================================================================
// HTML writer
// ============================================================================

procedure TExportEngine.WriteHtmlReport(AScanResult: TScanResult;
  const APath: string);
var
  Stream: TFileStream;
  Writer: TStreamWriter;
  S: TScanSummary;
  FileEntry: TFileInfo;
  Folder: TFolderInfo;
  LargestDisplay: string;
begin
  S := AScanResult.Summary;

  Stream := TFileStream.Create(APath, fmCreate);
  try
    Writer := TStreamWriter.Create(Stream, TEncoding.UTF8);
    try
      Writer.Write(HTML_HEAD_OPEN);

      // Header
      Writer.WriteLine('<header>');
      Writer.WriteLine('  <h1>DiskMap Pro Scan Report</h1>');
      Writer.WriteLine('  <div class="meta">');
      Writer.WriteLine('    <div><span class="label">Root</span><span class="value">'
        + HtmlEscape(S.RootPath) + '</span></div>');
      Writer.WriteLine('    <div><span class="label">Generated</span><span class="value">'
        + FormatDateTime('yyyy-mm-dd hh:nn', Now) + '</span></div>');
      Writer.WriteLine('  </div>');
      Writer.WriteLine('</header>');

      // Summary
      if S.LargestFileName = '' then
        LargestDisplay := '-'
      else
        LargestDisplay := HtmlEscape(ExtractFileName(S.LargestFileName)) +
          ' (' + TFormatting.FormatBytes(S.LargestFileSize) + ')';

      Writer.WriteLine('<section>');
      Writer.WriteLine('  <h2>Scan Summary</h2>');
      Writer.WriteLine('  <div class="summary-grid">');
      Writer.WriteLine('    <div class="summary-item"><div class="label">Files</div><div class="value">'
        + TFormatting.FormatCount(S.TotalFiles) + '</div></div>');
      Writer.WriteLine('    <div class="summary-item"><div class="label">Folders</div><div class="value">'
        + TFormatting.FormatCount(S.TotalFolders) + '</div></div>');
      Writer.WriteLine('    <div class="summary-item"><div class="label">Total Size</div><div class="value">'
        + TFormatting.FormatBytes(S.TotalBytes) + '</div></div>');
      Writer.WriteLine('    <div class="summary-item"><div class="label">Largest File</div><div class="value">'
        + LargestDisplay + '</div></div>');
      Writer.WriteLine('    <div class="summary-item"><div class="label">Scan Duration</div><div class="value">'
        + Format('%.2f s', [S.ElapsedSeconds]) + '</div></div>');
      Writer.WriteLine('    <div class="summary-item"><div class="label">Access Denied</div><div class="value">'
        + TFormatting.FormatCount(S.AccessDeniedCount) + ' folders</div></div>');
      Writer.WriteLine('    <div class="summary-item"><div class="label">Skipped Junctions</div><div class="value">'
        + TFormatting.FormatCount(S.SkippedFolders) + '</div></div>');
      Writer.WriteLine('  </div>');
      Writer.WriteLine('</section>');

      // Largest Files
      Writer.WriteLine('<section>');
      Writer.WriteLine('  <h2>Largest Files</h2>');
      if AScanResult.Statistics.TopFiles.Count = 0 then
        Writer.WriteLine('  <p style="color:#718096;">No files found.</p>')
      else
      begin
        Writer.WriteLine('  <table>');
        Writer.WriteLine('    <thead><tr>' +
          '<th>Name</th><th class="num">Size</th>' +
          '<th>Modified</th><th>Path</th></tr></thead>');
        Writer.WriteLine('    <tbody>');
        for FileEntry in AScanResult.Statistics.TopFiles do
        begin
          Writer.WriteLine('      <tr>' +
            '<td>' + HtmlEscape(FileEntry.Name) + '</td>' +
            '<td class="num">' + TFormatting.FormatBytes(FileEntry.Size) + '</td>' +
            '<td>' + TFormatting.FormatDate(FileEntry.ModifiedDate) + '</td>' +
            '<td class="path">' + HtmlEscape(FileEntry.FullPath) + '</td>' +
            '</tr>');
        end;
        Writer.WriteLine('    </tbody>');
        Writer.WriteLine('  </table>');
      end;
      Writer.WriteLine('</section>');

      // Largest Folders
      Writer.WriteLine('<section>');
      Writer.WriteLine('  <h2>Largest Folders</h2>');
      if AScanResult.Statistics.TopFolders.Count = 0 then
        Writer.WriteLine('  <p style="color:#718096;">No folders found.</p>')
      else
      begin
        Writer.WriteLine('  <table>');
        Writer.WriteLine('    <thead><tr>' +
          '<th>Name</th><th class="num">Total Size</th>' +
          '<th class="num">Files</th><th class="num">Subfolders</th>' +
          '<th>Path</th></tr></thead>');
        Writer.WriteLine('    <tbody>');
        for Folder in AScanResult.Statistics.TopFolders do
        begin
          Writer.WriteLine('      <tr>' +
            '<td>' + HtmlEscape(Folder.Name) + '</td>' +
            '<td class="num">' + TFormatting.FormatBytes(Folder.RecursiveSize) + '</td>' +
            '<td class="num">' + TFormatting.FormatCount(Folder.RecursiveFileCount) + '</td>' +
            '<td class="num">' + TFormatting.FormatCount(Folder.RecursiveFolderCount) + '</td>' +
            '<td class="path">' + HtmlEscape(Folder.FullPath) + '</td>' +
            '</tr>');
        end;
        Writer.WriteLine('    </tbody>');
        Writer.WriteLine('  </table>');
      end;
      Writer.WriteLine('</section>');

      Writer.Write(HTML_TAIL);
    finally
      Writer.Free;
    end;
  finally
    Stream.Free;
  end;

  AddGeneratedFile(APath);
end;

// ============================================================================
// Formatting helpers
// ============================================================================

function TExportEngine.CsvEscape(const S: string): string;
// RFC 4180 CSV escaping. Quote if the field contains a comma, quote,
// or line break. Double any internal quotes.
begin
  if (Pos(',', S) > 0) or (Pos('"', S) > 0) or
     (Pos(#13, S) > 0) or (Pos(#10, S) > 0) then
    Result := '"' + StringReplace(S, '"', '""', [rfReplaceAll]) + '"'
  else
    Result := S;
end;

function TExportEngine.CsvRow(const AValues: array of string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(AValues) do
  begin
    if I > 0 then
      Result := Result + ',';
    Result := Result + CsvEscape(AValues[I]);
  end;
end;

function TExportEngine.HtmlEscape(const S: string): string;
begin
  // & first, otherwise we would double-escape ampersands introduced by the
  // other replacements.
  Result := StringReplace(S, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
end;

procedure TExportEngine.AddGeneratedFile(const APath: string);
begin
  FGeneratedFiles.Add(APath);
end;

end.
