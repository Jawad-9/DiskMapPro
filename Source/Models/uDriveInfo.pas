unit uDriveInfo;

interface

type
  TDriveType = (
    dtUnknown,
    dtNoRoot,
    dtRemovable,
    dtFixed,
    dtNetwork,
    dtCDROM,
    dtRAMDisk
  );

  TDriveInfo = class
  public
    DriveLetter: string;
    VolumeName: string;
    FileSystem: string;
    DriveType: TDriveType;
    TotalSize: Int64;
    FreeSpace: Int64;
    UsedSpace: Int64;
  end;

implementation

end.
