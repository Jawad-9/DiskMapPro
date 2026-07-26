unit uFormatting;

interface

type
  // Static helper for consistent display formatting across the app.
  // All formatting logic lives here so the UI code stays declarative
  // and there's no format-string duplication.
  //
  // Class methods deliberately - no instance state needed, no lifetime
  // management for callers to worry about.
  TFormatting = class
  public
    // Formats a byte count as a human-readable string:
    //   1024        -> "1.00 KB"
    //   1048576     -> "1.00 MB"
    //   1073741824  -> "1.00 GB"
    // Byte values under 1024 get thousands separators:
    //   823   -> "823 bytes"
    //   1023  -> "1,023 bytes"
    class function FormatBytes(ABytes: Int64): string; static;

    // Formats a TDateTime as ISO-like local time:
    //   2026-07-18 14:23
    // Returns empty string for zero/invalid dates so blank cells look clean
    // rather than showing "1899-12-30 00:00" (Delphi's TDateTime zero).
    class function FormatDate(ADate: TDateTime): string; static;

    // Formats an integer count with thousands separators using the user's
    // current locale:
    //   1234567 -> "1,234,567" (en-US)
    //   1234567 -> "1.234.567" (de-DE, etc.)
    class function FormatCount(ACount: Int64): string; static;
  end;

implementation

uses
  System.SysUtils;

class function TFormatting.FormatBytes(ABytes: Int64): string;
const
  KB = Int64(1024);
  MB = KB * 1024;
  GB = MB * 1024;
  TB = GB * 1024;
begin
  if ABytes >= TB then
    Result := Format('%.2f TB', [ABytes / TB])
  else if ABytes >= GB then
    Result := Format('%.2f GB', [ABytes / GB])
  else if ABytes >= MB then
    Result := Format('%.2f MB', [ABytes / MB])
  else if ABytes >= KB then
    Result := Format('%.2f KB', [ABytes / KB])
  else
    Result := Format('%s bytes', [FormatCount(ABytes)]);
end;

class function TFormatting.FormatDate(ADate: TDateTime): string;
begin
  if ADate <= 0 then
    Result := ''
  else
    Result := FormatDateTime('yyyy-mm-dd hh:nn', ADate);
end;

class function TFormatting.FormatCount(ACount: Int64): string;
begin
  // %.0n formats a floating point number with 0 decimals and locale-aware
  // thousands separators. Casting Int64 -> Double is lossless up to 2^53
  // (~9 quadrillion), far more than any real file count.
  Result := Format('%.0n', [Double(ACount)]);
end;

end.
