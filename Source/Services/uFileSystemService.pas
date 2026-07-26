unit uFileSystemService;

interface

uses
  System.Generics.Collections,
  uDriveInfo;

type
  TFileSystemService = class
  public
    class function GetAvailableDrives: TObjectList<TDriveInfo>;
  end;

implementation

uses
  Winapi.Windows,
  System.SysUtils;

// Translate the raw Windows drive-type number into our TDriveType enum.
function WindowsDriveTypeToEnum(AType: UINT): TDriveType;
begin
  case AType of
    DRIVE_NO_ROOT_DIR: Result := dtNoRoot;
    DRIVE_REMOVABLE:   Result := dtRemovable;
    DRIVE_FIXED:       Result := dtFixed;
    DRIVE_REMOTE:      Result := dtNetwork;
    DRIVE_CDROM:       Result := dtCDROM;
    DRIVE_RAMDISK:     Result := dtRAMDisk;
  else
    Result := dtUnknown;
  end;
end;

class function TFileSystemService.GetAvailableDrives: TObjectList<TDriveInfo>;
var
  DriveBits: DWORD;
  Letter: Char;
  RootPath: string;
  RawDriveType: UINT;
  Info: TDriveInfo;
  VolumeNameBuf: array[0..MAX_PATH] of Char;
  FileSystemBuf: array[0..MAX_PATH] of Char;
  SerialNumber: DWORD;
  MaxComponentLength: DWORD;
  FileSystemFlags: DWORD;
  TotalBytes: TULargeInteger;
  FreeBytes: TULargeInteger;
  TotalFreeBytes: TULargeInteger;
  OldErrorMode: UINT;
begin
  Result := TObjectList<TDriveInfo>.Create(True);

  // Prevent Windows from popping up "There is no disk in drive X" dialogs
  // when we probe an empty CD-ROM slot or a disconnected card reader.
  OldErrorMode := SetErrorMode(SEM_FAILCRITICALERRORS);
  try
    // GetLogicalDrives returns a 32-bit bitmask.
    // Bit 0 = A:, bit 1 = B:, bit 2 = C:, and so on up to bit 25 = Z:.
    DriveBits := GetLogicalDrives;

    for Letter := 'A' to 'Z' do
    begin
      if (DriveBits and (1 shl (Ord(Letter) - Ord('A')))) = 0 then
        Continue;

      RootPath := Letter + ':\';
      RawDriveType := GetDriveType(PChar(RootPath));

      if (RawDriveType = DRIVE_UNKNOWN) or (RawDriveType = DRIVE_NO_ROOT_DIR) then
        Continue;

      Info := TDriveInfo.Create;
      Info.DriveLetter := Copy(RootPath, 1, 2);
      Info.DriveType   := WindowsDriveTypeToEnum(RawDriveType);
      Info.VolumeName  := '';
      Info.FileSystem  := '';
      Info.TotalSize   := 0;
      Info.FreeSpace   := 0;
      Info.UsedSpace   := 0;

      if GetVolumeInformation(
           PChar(RootPath),
           VolumeNameBuf, Length(VolumeNameBuf),
           @SerialNumber,
           MaxComponentLength,
           FileSystemFlags,
           FileSystemBuf, Length(FileSystemBuf)) then
      begin
        Info.VolumeName := VolumeNameBuf;
        Info.FileSystem := FileSystemBuf;
      end;

      if GetDiskFreeSpaceEx(
           PChar(RootPath),
           FreeBytes,
           TotalBytes,
           @TotalFreeBytes) then
      begin
        Info.TotalSize := Int64(TotalBytes);
        Info.FreeSpace := Int64(FreeBytes);
        Info.UsedSpace := Info.TotalSize - Info.FreeSpace;
      end;

      Result.Add(Info);
    end;
  finally
    SetErrorMode(OldErrorMode);
  end;
end;

end.
