unit ExportDialog;

interface

uses
  Winapi.Windows, Winapi.Messages,
  System.SysUtils, System.Classes,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ExtCtrls,
  uScanResult, uExportEngine;

type
  // Modal dialog that collects export options, invokes the file save
  // picker, and runs the export. Returns success/failure via the
  // ExportResult property.
  //
  // WHY THE DIALOG RUNS THE EXPORT (not MainForm):
  //   So the dialog can show visible progress feedback ("Exporting...",
  //   controls disabled) during the export. If MainForm ran the export
  //   after the dialog closed, we couldn't disable the dialog's controls
  //   during the operation.
  //
  //   The dialog is a controller for the whole export flow: options ->
  //   file picker -> engine call -> result. MainForm just kicks it off
  //   and reads the result.
  TExportDialogForm = class(TForm)
    grpFormat: TGroupBox;
    rbHTML: TRadioButton;
    rbCSV: TRadioButton;
    chkFolderListing: TCheckBox;
    btnExport: TButton;
    btnCancel: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnExportClick(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
    procedure rbHTMLClick(Sender: TObject);
    procedure rbCSVClick(Sender: TObject);
  private
    FScanResult: TScanResult;
    FDefaultBaseName: string;
    FExportResult: TExportResult;

    procedure UpdateFolderListingEnabled;
    procedure SetInputsEnabled(AEnabled: Boolean);
  public
    // Called by MainForm after Create, before ShowModal. Passes in the
    // data the dialog needs to run the export.
    procedure Configure(AScanResult: TScanResult;
      const ADefaultBaseName: string);

    // Read by MainForm after ShowModal returns mrOk. Contains the list
    // of generated files (or an error message on failure).
    property ExportResult: TExportResult read FExportResult;
  end;

implementation

{$R *.dfm}

procedure TExportDialogForm.FormCreate(Sender: TObject);
begin
  FDefaultBaseName := 'DiskMap-Report';
  rbHTML.Checked := True;
  chkFolderListing.Checked := False;
  UpdateFolderListingEnabled;
end;

procedure TExportDialogForm.Configure(AScanResult: TScanResult;
  const ADefaultBaseName: string);
begin
  FScanResult := AScanResult;
  if ADefaultBaseName <> '' then
    FDefaultBaseName := ADefaultBaseName;
end;

procedure TExportDialogForm.rbHTMLClick(Sender: TObject);
begin
  UpdateFolderListingEnabled;
end;

procedure TExportDialogForm.rbCSVClick(Sender: TObject);
begin
  UpdateFolderListingEnabled;
end;

procedure TExportDialogForm.UpdateFolderListingEnabled;
// Folder listing only makes sense for CSV. When HTML is selected, gray
// out the checkbox so the user knows it doesn't apply.
begin
  chkFolderListing.Enabled := rbCSV.Checked;
end;

procedure TExportDialogForm.SetInputsEnabled(AEnabled: Boolean);
// Freezes/unfreezes the dialog's inputs during export. Used to prevent
// double-clicks and give visual feedback that work is happening.
begin
  rbHTML.Enabled := AEnabled;
  rbCSV.Enabled := AEnabled;
  chkFolderListing.Enabled := AEnabled and rbCSV.Checked;
  btnExport.Enabled := AEnabled;
  btnCancel.Enabled := AEnabled;
end;

procedure TExportDialogForm.btnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TExportDialogForm.btnExportClick(Sender: TObject);
var
  SaveDlg: TSaveDialog;
  Options: TExportOptions;
  Engine: TExportEngine;
  DefaultExt: string;
  Filter: string;
  IsHTML: Boolean;
begin
  IsHTML := rbHTML.Checked;

  if IsHTML then
  begin
    DefaultExt := 'html';
    Filter := 'HTML Report (*.html)|*.html';
  end
  else
  begin
    DefaultExt := 'csv';
    Filter := 'CSV Files (*.csv)|*.csv';
  end;

  // Open the file picker. If the user cancels it, stay in the dialog so
  // they can try again or change their mind.
  SaveDlg := TSaveDialog.Create(Self);
  try
    SaveDlg.Title := 'Export Report';
    SaveDlg.DefaultExt := DefaultExt;
    SaveDlg.Filter := Filter;
    SaveDlg.FileName := FDefaultBaseName + '.' + DefaultExt;
    SaveDlg.Options := SaveDlg.Options + [ofOverwritePrompt, ofPathMustExist];

    if not SaveDlg.Execute then Exit;

    // Strip the extension - the engine adds it back per file (and CSV
    // produces multiple files with suffixes off this base).
    Options.OutputPath := ChangeFileExt(SaveDlg.FileName, '');

    if IsHTML then
      Options.Format := efHTML
    else
      Options.Format := efCSV;

    Options.IncludeFolderListing := chkFolderListing.Enabled
      and chkFolderListing.Checked;
  finally
    SaveDlg.Free;
  end;

  // Freeze the UI while exporting. Even though export usually finishes
  // in a second or two, this prevents accidental double-clicks and shows
  // the user that work is happening.
  SetInputsEnabled(False);
  btnExport.Caption := 'Exporting...';
  Application.ProcessMessages;
  Screen.Cursor := crHourGlass;
  try
    Engine := TExportEngine.Create;
    try
      FExportResult := Engine.Export(FScanResult, Options);
    finally
      Engine.Free;
    end;
  finally
    Screen.Cursor := crDefault;
  end;

  ModalResult := mrOk;
end;

end.
