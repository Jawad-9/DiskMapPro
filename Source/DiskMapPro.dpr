program DiskMapPro;

uses
  Vcl.Forms,
  MainForm in 'Forms\MainForm.pas' {Main},
  ExportDialog in 'Forms\ExportDialog.pas' {ExportDialogForm},
  uDriveInfo in 'Models\uDriveInfo.pas',
  uFileInfo in 'Models\uFileInfo.pas',
  uFolderInfo in 'Models\uFolderInfo.pas',
  uScanSummary in 'Models\uScanSummary.pas',
  uScanResult in 'Models\uScanResult.pas',
  uStatisticsResult in 'Models\uStatisticsResult.pas',
  uFileSystemService in 'Services\uFileSystemService.pas',
  uScanEngine in 'Engines\uScanEngine.pas',
  uStatisticsEngine in 'Engines\uStatisticsEngine.pas',
  uExportEngine in 'Engines\uExportEngine.pas',
  uSearchEngine in 'Engines\uSearchEngine.pas',
  uFormatting in 'Utils\uFormatting.pas',
  uShellIcons in 'Utils\uShellIcons.pas',
  uComparators in 'Utils\uComparators.pas',
  Vcl.Themes,
  Vcl.Styles;

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  TStyleManager.TrySetStyle('Windows10 SlateGray');
  Application.Title := 'DiskMap Pro';
  Application.CreateForm(TMain, Main);
  Application.CreateForm(TMain, Main);
  application.Run;
end.
