object ExportDialogForm: TExportDialogForm
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Export Report'
  ClientHeight = 240
  ClientWidth = 400
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poOwnerFormCenter
  OnCreate = FormCreate
  TextHeight = 15
  object grpFormat: TGroupBox
    Left = 20
    Top = 16
    Width = 360
    Height = 100
    Caption = ' Format '
    TabOrder = 0
    object rbHTML: TRadioButton
      Left = 20
      Top = 28
      Width = 300
      Height = 20
      Caption = 'HTML Report (single file)'
      Checked = True
      TabOrder = 0
      TabStop = True
      OnClick = rbHTMLClick
    end
    object rbCSV: TRadioButton
      Left = 20
      Top = 56
      Width = 300
      Height = 20
      Caption = 'CSV Files (multiple files, Excel-friendly)'
      TabOrder = 1
      OnClick = rbCSVClick
    end
  end
  object chkFolderListing: TCheckBox
    Left = 20
    Top = 128
    Width = 360
    Height = 20
    Caption = 'Include Folder Listing (CSV only)'
    TabOrder = 1
  end
  object btnExport: TButton
    Left = 200
    Top = 192
    Width = 85
    Height = 30
    Caption = 'Export'
    Default = True
    TabOrder = 2
    OnClick = btnExportClick
  end
  object btnCancel: TButton
    Left = 295
    Top = 192
    Width = 85
    Height = 30
    Cancel = True
    Caption = 'Cancel'
    TabOrder = 3
    OnClick = btnCancelClick
  end
end
