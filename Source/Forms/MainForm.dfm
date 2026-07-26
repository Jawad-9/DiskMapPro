object Main: TMain
  Left = 0
  Top = 0
  Caption = 'DiskMap Pro v1.0'
  ClientHeight = 741
  ClientWidth = 1284
  Color = clBtnFace
  Constraints.MinHeight = 500
  Constraints.MinWidth = 900
  DoubleBuffered = True
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Menu = MainMenu1
  Position = poScreenCenter
  KeyPreview = True
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnKeyDown = FormKeyDown
  OnResize = FormResize
  TextHeight = 15
  object pnlToolbar: TPanel
    Left = 0
    Top = 0
    Width = 1284
    Height = 60
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 0
    object btnScan: TButton
      Left = 12
      Top = 10
      Width = 90
      Height = 40
      Caption = 'Scan'
      TabOrder = 0
      OnClick = btnScanClick
    end
    object btnPause: TButton
      Left = 108
      Top = 10
      Width = 90
      Height = 40
      Caption = 'Pause'
      Enabled = False
      TabOrder = 1
      OnClick = btnPauseClick
    end
    object btnStop: TButton
      Left = 204
      Top = 10
      Width = 90
      Height = 40
      Caption = 'Stop'
      Enabled = False
      TabOrder = 2
      OnClick = btnStopClick
    end
    object btnExport: TButton
      Left = 300
      Top = 10
      Width = 90
      Height = 40
      Caption = 'Export'
      TabOrder = 3
      OnClick = btnExportClick
    end
    object btnViewFolders: TButton
      Left = 414
      Top = 10
      Width = 110
      Height = 40
      Caption = 'Folder View'
      TabOrder = 4
      OnClick = btnViewFoldersClick
    end
    object btnViewLargestFiles: TButton
      Left = 530
      Top = 10
      Width = 110
      Height = 40
      Caption = 'Largest Files'
      TabOrder = 5
      OnClick = btnViewLargestFilesClick
    end
    object btnViewLargestFolders: TButton
      Left = 646
      Top = 10
      Width = 130
      Height = 40
      Caption = 'Largest Folders'
      TabOrder = 6
      OnClick = btnViewLargestFoldersClick
    end
  end
  object Panel2: TPanel
    Left = 0
    Top = 60
    Width = 1284
    Height = 61
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 1
    object DriveLbl: TLabel
      Left = 12
      Top = 20
      Width = 30
      Height = 15
      Caption = 'Drive:'
    end
    object SearchLbl: TLabel
      Left = 640
      Top = 20
      Width = 42
      Height = 15
      Anchors = [akTop, akRight]
      Caption = 'Search:'
    end
    object cmbDrives: TComboBox
      Left = 53
      Top = 16
      Width = 280
      Height = 23
      Style = csDropDownList
      TabOrder = 0
      OnChange = cmbDrivesChange
    end
    object btnBrowse: TButton
      Left = 340
      Top = 15
      Width = 90
      Height = 25
      Caption = 'Browse...'
      TabOrder = 1
      OnClick = btnBrowseClick
    end
    object edtSearch: TEdit
      Left = 688
      Top = 16
      Width = 430
      Height = 23
      Anchors = [akTop, akRight]
      TabOrder = 2
      OnChange = edtSearchChange
    end
    object btnClearSearch: TButton
      Left = 1124
      Top = 15
      Width = 25
      Height = 25
      Anchors = [akTop, akRight]
      Caption = 'x'
      TabOrder = 3
      OnClick = btnClearSearchClick
    end
    object chkSearchPaths: TCheckBox
      Left = 1155
      Top = 19
      Width = 120
      Height = 17
      Anchors = [akTop, akRight]
      Caption = 'Search paths'
      TabOrder = 4
      OnClick = chkSearchPathsClick
    end
  end
  object pnlTree: TPanel
    Left = 0
    Top = 121
    Width = 280
    Height = 586
    Align = alLeft
    BevelOuter = bvNone
    TabOrder = 2
    object lblTreeEmpty: TLabel
      Left = 0
      Top = 0
      Width = 280
      Height = 586
      Align = alClient
      Alignment = taCenter
      Caption = 'No scan available.'#13#10'Click Scan to begin.'
      Layout = tlCenter
      WordWrap = True
      ExplicitWidth = 108
      ExplicitHeight = 30
    end
    object tvFolders: TTreeView
      Left = 0
      Top = 0
      Width = 280
      Height = 586
      Align = alClient
      HideSelection = False
      Indent = 19
      ReadOnly = True
      TabOrder = 0
      OnChange = tvFoldersChange
      OnExpanding = tvFoldersExpanding
    end
  end
  object Splitter1: TSplitter
    Left = 280
    Top = 121
    Width = 10
    Height = 586
    MinSize = 200
    OnMoved = Splitter1Moved
    ExplicitLeft = 280
    ExplicitTop = 121
    ExplicitHeight = 586
  end
  object pnlList: TPanel
    Left = 290
    Top = 121
    Width = 994
    Height = 586
    Align = alClient
    BevelOuter = bvNone
    TabOrder = 3
    object lblListEmpty: TLabel
      Left = 0
      Top = 0
      Width = 994
      Height = 586
      Align = alClient
      Alignment = taCenter
      Caption = 'This folder contains no files or subfolders.'
      Layout = tlCenter
      WordWrap = True
      ExplicitWidth = 214
      ExplicitHeight = 15
    end
    object lvFiles: TListView
      Left = 0
      Top = 0
      Width = 994
      Height = 586
      Align = alClient
      Columns = <
        item
          Caption = 'Name'
          Width = 260
        end
        item
          Caption = 'Size'
          Width = 110
        end
        item
          Caption = 'Type'
          Width = 120
        end
        item
          Caption = 'Modified'
          Width = 150
        end
        item
          Caption = 'Path'
          Width = 350
        end>
      GridLines = True
      HideSelection = False
      ReadOnly = True
      RowSelect = True
      TabOrder = 0
      ViewStyle = vsReport
      OnColumnClick = lvFilesColumnClick
      OnDblClick = lvFilesDblClick
    end
  end
  object Label1: TLabel
    Left = 0
    Top = 686
    Width = 1284
    Height = 30
    Align = alBottom
    Alignment = taCenter
    Caption = 
      'Files: 0     Folders: 0     Total Size: 0 GB     Largest File: -' +
      '     Scan Time: 00:00'
    Layout = tlCenter
    ExplicitTop = 692
  end
  object ProgressBar1: TProgressBar
    Left = 0
    Top = 716
    Width = 1284
    Height = 6
    Align = alBottom
    MarqueeInterval = 30
    Style = pbstMarquee
    TabOrder = 4
    Visible = False
    ExplicitLeft = 8
    ExplicitTop = 720
    ExplicitWidth = 1266
  end
  object StatusBar1: TStatusBar
    Left = 0
    Top = 722
    Width = 1284
    Height = 19
    Panels = <
      item
        Text = 'Ready'
        Width = 700
      end
      item
        Text = 'Idle'
        Width = 120
      end
      item
        Text = ''
        Width = 200
      end>
  end
  object MainMenu1: TMainMenu
    Left = 24
    Top = 130
    object mnuFile: TMenuItem
      Caption = '&File'
      object mnuScan: TMenuItem
        Caption = '&Scan'
        ShortCut = 116
        OnClick = mnuScanClick
      end
      object mnuExport: TMenuItem
        Caption = '&Export Report...'
        ShortCut = 16453
        OnClick = mnuExportClick
      end
      object mnuFileSep: TMenuItem
        Caption = '-'
      end
      object mnuExit: TMenuItem
        Caption = 'E&xit'
        OnClick = mnuExitClick
      end
    end
    object mnuEdit: TMenuItem
      Caption = '&Edit'
      object mnuSearch: TMenuItem
        Caption = 'Sea&rch'
        ShortCut = 16454
        OnClick = mnuSearchClick
      end
    end
    object mnuView: TMenuItem
      Caption = '&View'
      object mnuFolderView: TMenuItem
        Caption = '&Folder View'
        OnClick = mnuFolderViewClick
      end
      object mnuLargestFiles: TMenuItem
        Caption = 'Largest &Files'
        OnClick = mnuLargestFilesClick
      end
      object mnuLargestFolders: TMenuItem
        Caption = 'Largest F&olders'
        OnClick = mnuLargestFoldersClick
      end
    end
    object mnuHelp: TMenuItem
      Caption = '&Help'
      object mnuAbout: TMenuItem
        Caption = '&About'
        OnClick = mnuAboutClick
      end
    end
  end
  object SearchDebounce: TTimer
    Enabled = False
    Interval = 200
    OnTimer = SearchDebounceTimer
    Left = 24
    Top = 200
  end
  object ProgressTimer: TTimer
    Enabled = False
    Interval = 150
    OnTimer = ProgressTimerTimer
    Left = 24
    Top = 264
  end
end
