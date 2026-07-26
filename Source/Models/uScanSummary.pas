unit uScanSummary;

interface

type
  // Persistent summary of a scan. Kept as a record so it copies cheaply
  // and needs no lifetime management.
  TScanSummary = record
    RootPath: string;
    TotalFiles: Int64;
    TotalFolders: Int64;
    TotalBytes: Int64;
    LargestFileName: string;
    LargestFileSize: Int64;
    ElapsedSeconds: Double;
    Completed: Boolean;
    SkippedFolders: Integer;
    AccessDeniedCount: Integer;
    procedure Reset;
  end;

implementation

procedure TScanSummary.Reset;
begin
  RootPath := '';
  TotalFiles := 0;
  TotalFolders := 0;
  TotalBytes := 0;
  LargestFileName := '';
  LargestFileSize := 0;
  ElapsedSeconds := 0;
  Completed := False;
  SkippedFolders := 0;
  AccessDeniedCount := 0;
end;

end.
