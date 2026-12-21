inherited FBrowseFORMS: TFBrowseFORMS
  Left = 384
  Top = 199
  Width = 1192
  Height = 660
  Caption = 'Formy zaj'#281#263'/ rodzaje rezerwacji termin'#243'w'
  PixelsPerInch = 96
  TextHeight = 14
  inherited Status: TPanel
    Top = 609
    Width = 1184
  end
  inherited MainPage: TPageControl
    Width = 1184
    Height = 609
    inherited Browse: TTabSheet
      inherited TopPanel: TPanel
        Width = 1176
      end
      inherited Grid: TRxDBGrid
        Top = 121
        Width = 1176
        Height = 401
        Columns = <
          item
            Expanded = False
            FieldName = 'ABBREVIATION'
            Title.Caption = 'Skr'#243't'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'COLOUR'
            Title.Caption = 'Kolor'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'NAME'
            Title.Caption = 'Nazwa'
            Width = 178
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ID'
            Title.Caption = 'Kol. wpr.'
            Visible = False
          end
          item
            Expanded = False
            FieldName = 'K'
            Title.Caption = 'Rodzaj'
            Width = 91
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'SORT_ORDER_ON_REPORTS'
            Title.Caption = 'Porz'#261'dek sortowania'
            Width = 137
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_01'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_02'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_03'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_04'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_05'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_06'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_07'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_08'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_09'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_10'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_11'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_12'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_13'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_14'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBS_15'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_01'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_02'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_03'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_04'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_05'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_06'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_07'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_08'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_09'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_10'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_11'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_12'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_13'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_14'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBD_15'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_01'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_02'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_03'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_04'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_05'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_06'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_07'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_08'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_09'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_10'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_11'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_12'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_13'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_14'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ATTRIBN_15'
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'DESC1'
            Title.Caption = 'Opis'
            Width = 200
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'DESC2'
            Title.Caption = 'S'#322'owa kluczowe'
            Width = 400
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'INTEGRATION_ID'
            Title.Caption = 'Integration Id'
            Width = 100
            Visible = True
          end>
      end
      inherited BottomPanel: TPanel
        Top = 541
        Width = 1176
      end
      inherited Panel: TPanel
        Top = 522
        Width = 1176
        inherited StatusBar: TStatusBar
          Width = 1107
        end
      end
      inherited CustomPanel: TPanel
        Width = 1176
        Height = 34
        object Label5: TLabel
          Left = 8
          Top = 12
          Width = 84
          Height = 14
          Caption = 'Rodzaj.:...............'
          Font.Charset = EASTEUROPE_CHARSET
          Font.Color = clBlack
          Font.Height = -11
          Font.Name = 'Arial'
          Font.Style = []
          ParentFont = False
        end
        object CON_TYPE_ID: TEdit
          Left = 56
          Top = 4
          Width = 121
          Height = 22
          Hint = 'RODZAJ'
          TabOrder = 0
          Visible = False
          OnChange = CON_TYPE_IDChange
        end
        object CON_TYPE_ID_VALUE: TEdit
          Left = 64
          Top = 4
          Width = 121
          Height = 22
          Hint = 'RODZAJ'
          ReadOnly = True
          TabOrder = 1
          OnDblClick = CON_TYPE_ID_VALUEDblClick
        end
        object BC: TBitBtn
          Left = 184
          Top = 3
          Width = 107
          Height = 25
          Caption = '&Forma zaj'#281#263
          TabOrder = 2
          OnClick = BCClick
        end
        object BR: TBitBtn
          Left = 290
          Top = 3
          Width = 75
          Height = 25
          Caption = '&Rezerwacja'
          TabOrder = 3
          OnClick = BRClick
        end
        object BALL: TBitBtn
          Left = 365
          Top = 3
          Width = 89
          Height = 25
          Caption = 'Wszystkie'
          ParentShowHint = False
          ShowHint = True
          TabOrder = 4
          OnClick = BALLClick
          Glyph.Data = {
            DE030000424DDE03000000000000420000002800000015000000150000000100
            1000030000009C03000000000000000000000000000000000000007C0000E003
            00001F0000001863186318631863186318631863186318631863186318631863
            1863186318631863186318631863186300001863007C007C007C007C007C007C
            007C007C007C007C007C007C007C007C007C007C007C007C1863186300001863
            1863186318631863186318631863186318631863186318631863186318631863
            186318631863186300001863007C007C007C007C007C007C007C007C007C007C
            007C007C007C007C007C18631863186318631863000018631863186318631863
            1863186318631863186318631863186318631863186318631863186318631863
            00001863186318631863007C007C007C007C007C007C007C007C007C007C007C
            007C007C007C007C186318630000186318631863186318631863186300000000
            1042186318631863186318631863186318631863186318630000186318631863
            18631863186300001F0018630000104218631863186318631863186318631863
            1863186300001863186318631863186300001F0018631F001863000010421863
            186318631863186318631863186318630000186318631863186300001F001863
            1F00186318631863000010421863186318631863186318631863186300001863
            186318631863000018631F001863186318630000FF7F00001042186318631863
            18631863186318630000186318631863186318630000FF7F186318630000FF7F
            0000000010421863186318631863186318631863000018631863186318631863
            18630000FF7F0000FF7F00001042000010421863186318631863186318631863
            000018631863186318631863186318630000FF7F000010421042000010421863
            1863186318631863186318630000186318631863186318631863186318630000
            0000000000001042000010421863186318631863186318630000186318631863
            1863186318631863186318631863186318630000104200001042186318631863
            1863186300001863186318631863186318631863186318631863186318631863
            0000104200001042186318631863186300001863186318631863186318631863
            1863186318631863186318631863000010420000104218631863186300001863
            1863186318631863186318631863186318631863186318631863186300000000
            1863186318631863000018631863186318631863186318631863186318631863
            1863186318631863186318631863186318631863000018631863186318631863
            1863186318631863186318631863186318631863186318631863186318631863
            0000}
        end
        object BitBtn3: TBitBtn
          Left = 183
          Top = 2
          Width = 25
          Height = 24
          ParentShowHint = False
          ShowHint = True
          TabOrder = 5
          Visible = False
          OnClick = BitBtn3Click
          Glyph.Data = {
            36040000424D3604000000000000360000002800000010000000100000000100
            2000000000000004000000000000000000000000000000000000000000000000
            0000000000000000000000000000000000000000000000000000000000000000
            0000000000000000000000000000000000000000000000000000000000000000
            0000000000000000000000000000000000000000000000000000000000000000
            0000000000000000FF018B8A7AC385827DA26B6B6B3F00000000000000000000
            0000000000000000000000000000000000000000000000000000000000000000
            00000000FF01094FFF974392F6FFEEE9DFFF86827FA700000000000000000000
            0000000000000000000000000000000000000000000000000000000000000000
            FF020D51FF9B439AFFFF6ADAFFFF5DADF5FF998F7ED900000000000000000000
            00000000000000000000000000000000000000000000000000006B7E690F0041
            FC9F469FFFFF6FDAFFFF50ACFFFF1357FFB9002AFF0A00000000000000000000
            000000000000000000006164682E515459524C4E523F1617180698928B9E7091
            B2FF61D3FFFF4EAAFFFF1657FFB4001FFF070000000000000000000000000000
            000076777A257B7E80C8B3A081FED2B588FDC3AA83FD83817AE566686CEAFFF7
            F0FF6B93BDFF084AFEAF0028FF06000000000000000000000000000000007B7D
            7F188D8A82E6F5CB84FEF5CB84FFF1C885FFF5CE8EFFFCD08CFFAE9E85FE7071
            75F3A9A193BB3956B20A0000000000000000000000000000000000000000767A
            7F95ECCB8EFFF3D192FFEECE92FFEDCC8EFFECC784FFEDC687FFFDD28FFF8783
            7CDB000000010000000000000000000000000000000000000000000000009894
            8BE1FEDFA1FFF2DAA5FFF2DBA7FFF1D79FFFEFD097FFECC886FFF6D298FFC1A9
            87FF5254592A000000000000000000000000000000000000000000000000A7A1
            91F4FFEBB9FFF8ECC6FFF7EBC0FFF5E3B2FFF2DAA3FFEECF94FFF4D093FFCFB6
            8DFF5153583D0000000000000000000000000000000000000000000000009996
            92D0FFF7CBFFFDFAE6FFFDF9E7FFF8EDC5FFF4E0B0FFF0D49BFFFAD594FFAF9F
            85FE6264671A000000000000000000000000000000000000000000000000A0A1
            A56FD5CCB1FFFFFFF2FFFFFFF2FFFBF3D2FFF6E2B4FFF7D99EFFF6D393FF7D7D
            81B800000000000000000000000000000000000000000000000000000000D9D9
            DA04A1A1A2B8D6CFB6FFFFFFDCFFFFF6CAFFFFEBB1FFEDD49CFE8C8983E47677
            7A20000000000000000000000000000000000000000000000000000000000000
            0000EBECED059C9CA07B979893E0A8A397FE97948CF07679809E7C7D7F1A0000
            0000000000000000000000000000000000000000000000000000000000000000
            0000000000000000000000000000000000000000000000000000000000000000
            0000000000000000000000000000000000000000000000000000}
        end
        object BMassImport: TBitBtn
          Left = 1058
          Top = 4
          Width = 107
          Height = 25
          Anchors = [akRight, akBottom]
          Caption = 'Pobierz z Excel'
          TabOrder = 7
          OnClick = BMassImportClick
        end
      end
      inherited SecondRatePanel: TPanel
        Width = 1176
        inherited BChild3: TBitBtn
          Glyph.Data = {
            4E010000424D4E01000000000000760000002800000012000000120000000100
            040000000000D800000000000000000000001000000000000000000000000000
            8000008000000080800080000000800080008080000080808000C0C0C0000000
            FF0000FF000000FFFF00FF000000FF00FF00FFFF0000FFFFFF00FFFF888FFFFF
            FFFFFF000000FFF88888FFFFFFFFFF000000FFF7FFF7FFFFFFFFFF000000FFF8
            8F88FFFFFFFFFF000000FFFF7778FFFFFFFFFF000000FFFF8777788FFFFFFF00
            0000FFFF877777778FFFFF000000FFFF878F88777FFFFF000000FFFF878FFFF7
            77FFFF000000FFFF878FFFF877FFFF000000FFFF878FFFF8778FFF000000FFFF
            878FFFF7887FFF000000FFFF878FFF88FF88FF000000FFFF7778FF87FF78FF00
            0000FFF88FF7FFF8778FFF000000FFF7FFF7FFFFFFFFFF000000FFF87888FFFF
            FFFFFF000000FFFF888FFFFFFFFFFF000000}
        end
      end
    end
    inherited Update: TTabSheet
      object LabelCOLOUR: TLabel [0]
        Left = 64
        Top = 64
        Width = 25
        Height = 14
        Alignment = taRightJustify
        Caption = 'Kolor'
      end
      object LabelID: TLabel [1]
        Left = 592
        Top = 8
        Width = 166
        Height = 14
        Caption = 'Kol. wpr.:........................................'
        FocusControl = ID
        Visible = False
      end
      object LabelABBREVIATION: TLabel [2]
        Left = 64
        Top = 16
        Width = 25
        Height = 14
        Alignment = taRightJustify
        Caption = 'Skr'#243't'
        FocusControl = ABBREVIATION
        Font.Charset = EASTEUROPE_CHARSET
        Font.Color = clRed
        Font.Height = -11
        Font.Name = 'Arial'
        Font.Style = []
        ParentFont = False
      end
      object LabelNAME: TLabel [3]
        Left = 54
        Top = 40
        Width = 35
        Height = 14
        Alignment = taRightJustify
        Caption = 'Nazwa'
        FocusControl = NAME
        Font.Charset = EASTEUROPE_CHARSET
        Font.Color = clRed
        Font.Height = -11
        Font.Name = 'Arial'
        Font.Style = []
        ParentFont = False
      end
      object LSortDesc2: TLabel [4]
        Left = 437
        Top = 92
        Width = 318
        Height = 28
        Caption = 
          '- Rezerwacja mo'#380'e dotyczy'#263' dowolnego obiektu'#13#10'- Na kalendarzu re' +
          'zerwacja wyr'#243#380'niana jest przez poziome paski'
      end
      object Label3: TLabel [5]
        Left = 262
        Top = 64
        Width = 103
        Height = 14
        Alignment = taRightJustify
        Caption = 'Porz'#261'dek sortowania'
        FocusControl = SORT_ORDER_ON_REPORTS
      end
      object Shape1: TShape [6]
        Left = 96
        Top = 57
        Width = 41
        Height = 21
        OnMouseUp = Shape1MouseUp
      end
      object Label2: TLabel [7]
        Left = 67
        Top = 145
        Width = 22
        Height = 14
        Alignment = taRightJustify
        Caption = 'Opis'
      end
      object Label1: TLabel [8]
        Left = 8
        Top = 169
        Width = 81
        Height = 14
        Alignment = taRightJustify
        Caption = 'S'#322'owa kluczowe'
      end
      object LINTEGRATION_ID: TLabel [9]
        Left = 864
        Top = 1
        Width = 9
        Height = 14
        Alignment = taRightJustify
        Caption = 'ID'
        Font.Charset = EASTEUROPE_CHARSET
        Font.Color = clBlack
        Font.Height = -11
        Font.Name = 'Arial'
        Font.Style = []
        ParentFont = False
        Visible = False
      end
      object Label4: TLabel [10]
        Left = 725
        Top = 164
        Width = 381
        Height = 14
        Caption = 
          'Wpisz #WIDOCZNA aby rezerwacja pokaza'#322'a si'#281' w kalendarzu elektro' +
          'nicznym'
      end
      inherited UpdPanel: TPanel
        Top = 545
        Width = 1176
        TabOrder = 4
        inherited BUpdChild1: TBitBtn
          Caption = 'Finanse'
          Visible = True
        end
        inherited BUpdChild2: TBitBtn
          Caption = 'Zaj'#281'cia'
          Visible = True
        end
        inherited BUpdChild3: TBitBtn
          Caption = 'Dost'#281'p'
          Visible = True
          Glyph.Data = {
            4E010000424D4E01000000000000760000002800000012000000120000000100
            040000000000D800000000000000000000001000000000000000000000000000
            8000008000000080800080000000800080008080000080808000C0C0C0000000
            FF0000FF000000FFFF00FF000000FF00FF00FFFF0000FFFFFF00FFFF888FFFFF
            FFFFFF000000FFF88888FFFFFFFFFF000000FFF7FFF7FFFFFFFFFF000000FFF8
            8F88FFFFFFFFFF000000FFFF7778FFFFFFFFFF000000FFFF8777788FFFFFFF00
            0000FFFF877777778FFFFF000000FFFF878F88777FFFFF000000FFFF878FFFF7
            77FFFF000000FFFF878FFFF877FFFF000000FFFF878FFFF8778FFF000000FFFF
            878FFFF7887FFF000000FFFF878FFF88FF88FF000000FFFF7778FF87FF78FF00
            0000FFF88FF7FFF8778FFF000000FFF7FFF7FFFFFFFFFF000000FFF87888FFFF
            FFFFFF000000FFFF888FFFFFFFFFFF000000}
        end
      end
      inherited FlexPanel: TPanel
        Left = 16
        Top = 184
        Height = 345
        TabOrder = 6
        inherited FlexToolbar: TShape
          Width = 51
        end
      end
      object ID: TDBEdit
        Left = 705
        Top = 0
        Width = 150
        Height = 22
        Hint = 'ID'
        Color = clMenu
        DataField = 'ID'
        DataSource = Source
        MaxLength = 10
        ReadOnly = True
        TabOrder = 5
        Visible = False
      end
      object ABBREVIATION: TDBEdit
        Left = 97
        Top = 8
        Width = 328
        Height = 22
        Hint = 'SKR'#211'T'
        DataField = 'ABBREVIATION'
        DataSource = Source
        TabOrder = 0
      end
      object NAME: TDBEdit
        Left = 97
        Top = 32
        Width = 328
        Height = 22
        Hint = 'NAZWA'
        DataField = 'NAME'
        DataSource = Source
        TabOrder = 1
      end
      object kind: TDBRadioGroup
        Left = 48
        Top = 88
        Width = 377
        Height = 41
        Hint = 'RODZAJ'
        Caption = 'Rodzaj'
        Columns = 2
        DataField = 'KIND'
        DataSource = Source
        Items.Strings = (
          'Zaj'#281'cie'
          'Rezerwacja')
        TabOrder = 3
        Values.Strings = (
          'C'
          'R')
      end
      object SORT_ORDER_ON_REPORTS: TDBEdit
        Left = 373
        Top = 56
        Width = 48
        Height = 22
        Hint = 'PORZ'#260'DEK SORTOWANIA'
        DataField = 'SORT_ORDER_ON_REPORTS'
        DataSource = Source
        TabOrder = 2
      end
      object DESC1: TDBEdit
        Left = 100
        Top = 137
        Width = 617
        Height = 22
        DataField = 'DESC1'
        DataSource = Source
        TabOrder = 7
      end
      object DESC2: TDBEdit
        Left = 100
        Top = 161
        Width = 617
        Height = 22
        DataField = 'DESC2'
        DataSource = Source
        TabOrder = 8
      end
      object INTEGRATION_ID: TDBEdit
        Left = 876
        Top = 1
        Width = 300
        Height = 22
        Hint = 'SKR'#211'T'
        DataField = 'INTEGRATION_ID'
        DataSource = Source
        TabOrder = 9
        Visible = False
      end
    end
  end
  inherited Source: TDataSource
    Left = 376
    Top = 296
  end
  inherited HolderSortOrder: TStrHolder
    Capacity = 8
    StrData = (
      ''
      '414242524556494154494f4e7c536b72f374'
      '4e414d457c4e617a7761'
      '464f524d532e494420444553437c4f737461746e696f20646f64616e65'
      '4b696e647c526f647a616a'
      
        '534f52545f4f524445525f4f4e5f5245504f5254537c506f727ab964656b2073' +
        '6f72746f77616e6961206e61207261702e')
  end
  inherited Others: TStrHolder
    Capacity = 76
    StrData = (
      ''
      '4d494e5f4845494748543d2d31'
      '4d494e5f57494454483d2d31'
      '4c4546543d2d31'
      '544f503d2d31'
      '44656c657465486f744b65793d3436'
      '45646974486f744b65793d3133'
      '496e73657274486f744b65793d3435'
      '4368616e676546696c746572486f744b65793d313139'
      '436c656172536561726368486f744b65793d3332'
      '5570726177446f776e3d46616c7365'
      '50616e656c446f776e3d54727565'
      '53656172636853514c3d303d30'
      '466f726d43617074696f6e3d'
      '4558504f52545f44656661756c744578743d20747874'
      
        '4558504f52545f46696c7465723d506c696b692074656b73746f776520282a2e' +
        '747874297c2a2e5458547c57737a7973746b696520706c696b6920282a2e2a29' +
        '7c2a2e2a'
      '475249445f464f4e545f434841525345543d31'
      '475249445f464f4e545f434f4c4f523d30'
      '475249445f464f4e545f4845494748543d2d3131'
      '475249445f464f4e545f4e414d453d4d532053616e73205365726966'
      '475249445f464f4e545f50495443483d667044656661756c74'
      '475249445f464f4e545f53495a453d38'
      '475249445f464f4e545f5354594c453d30'
      '4b45594649454c443d4944'
      '4d6178466574636865733d3230303030'
      '53686f77496e666f49664d6178466574636865733d54727565'
      '436f6d626f536f72744f726465724974656d496e6465783d2d31'
      '4f4c454558504f5254434f4c554d4e533d'
      '4d61784e756d65724f665265636f726473496e477269643d32303030'
      '5365636f6e645261746550616e656c446f776e3d54727565'
      
        '414c4941533a415454524942535f30313d464f524d532e415454524942535f30' +
        '31'
      
        '414c4941533a415454524942535f30323d464f524d532e415454524942535f30' +
        '32'
      
        '414c4941533a415454524942535f30333d464f524d532e415454524942535f30' +
        '33'
      
        '414c4941533a415454524942535f30343d464f524d532e415454524942535f30' +
        '34'
      
        '414c4941533a415454524942535f30353d464f524d532e415454524942535f30' +
        '35'
      
        '414c4941533a415454524942535f30363d464f524d532e415454524942535f30' +
        '36'
      
        '414c4941533a415454524942535f30373d464f524d532e415454524942535f30' +
        '37'
      
        '414c4941533a415454524942535f30383d464f524d532e415454524942535f30' +
        '38'
      
        '414c4941533a415454524942535f30393d464f524d532e415454524942535f30' +
        '39'
      
        '414c4941533a415454524942535f31303d464f524d532e415454524942535f31' +
        '30'
      
        '414c4941533a415454524942535f31313d464f524d532e415454524942535f31' +
        '31'
      
        '414c4941533a415454524942535f31323d464f524d532e415454524942535f31' +
        '32'
      
        '414c4941533a415454524942535f31333d464f524d532e415454524942535f31' +
        '33'
      
        '414c4941533a415454524942535f31343d464f524d532e415454524942535f31' +
        '34'
      
        '414c4941533a415454524942535f31353d464f524d532e415454524942535f31' +
        '35'
      
        '414c4941533a415454524942445f30313d464f524d532e415454524942445f30' +
        '31'
      
        '414c4941533a415454524942445f30323d464f524d532e415454524942445f30' +
        '32'
      
        '414c4941533a415454524942445f30333d464f524d532e415454524942445f30' +
        '33'
      
        '414c4941533a415454524942445f30343d464f524d532e415454524942445f30' +
        '34'
      
        '414c4941533a415454524942445f30353d464f524d532e415454524942445f30' +
        '35'
      
        '414c4941533a415454524942445f30363d464f524d532e415454524942445f30' +
        '36'
      
        '414c4941533a415454524942445f30373d464f524d532e415454524942445f30' +
        '37'
      
        '414c4941533a415454524942445f30383d464f524d532e415454524942445f30' +
        '38'
      
        '414c4941533a415454524942445f30393d464f524d532e415454524942445f30' +
        '39'
      
        '414c4941533a415454524942445f31303d464f524d532e415454524942445f31' +
        '30'
      
        '414c4941533a415454524942445f31313d464f524d532e415454524942445f31' +
        '31'
      
        '414c4941533a415454524942445f31323d464f524d532e415454524942445f31' +
        '32'
      
        '414c4941533a415454524942445f31333d464f524d532e415454524942445f31' +
        '33'
      
        '414c4941533a415454524942445f31343d464f524d532e415454524942445f31' +
        '34'
      
        '414c4941533a415454524942445f31353d464f524d532e415454524942445f31' +
        '35'
      
        '414c4941533a4154545249424e5f30313d464f524d532e4154545249424e5f30' +
        '31'
      
        '414c4941533a4154545249424e5f30323d464f524d532e4154545249424e5f30' +
        '32'
      
        '414c4941533a4154545249424e5f30333d464f524d532e4154545249424e5f30' +
        '33'
      
        '414c4941533a4154545249424e5f30343d464f524d532e4154545249424e5f30' +
        '34'
      
        '414c4941533a4154545249424e5f30353d464f524d532e4154545249424e5f30' +
        '35'
      
        '414c4941533a4154545249424e5f30363d464f524d532e4154545249424e5f30' +
        '36'
      
        '414c4941533a4154545249424e5f30373d464f524d532e4154545249424e5f30' +
        '37'
      
        '414c4941533a4154545249424e5f30383d464f524d532e4154545249424e5f30' +
        '38'
      
        '414c4941533a4154545249424e5f30393d464f524d532e4154545249424e5f30' +
        '39'
      
        '414c4941533a4154545249424e5f31303d464f524d532e4154545249424e5f31' +
        '30'
      
        '414c4941533a4154545249424e5f31313d464f524d532e4154545249424e5f31' +
        '31'
      
        '414c4941533a4154545249424e5f31323d464f524d532e4154545249424e5f31' +
        '32'
      
        '414c4941533a4154545249424e5f31333d464f524d532e4154545249424e5f31' +
        '33'
      
        '414c4941533a4154545249424e5f31343d464f524d532e4154545249424e5f31' +
        '34'
      
        '414c4941533a4154545249424e5f31353d464f524d532e4154545249424e5f31' +
        '3520'
      '414c4941533a4b3d464f524d532e4b494e4420')
  end
  inherited SearchTimer: TTimer
    Left = 408
    Top = 160
  end
  inherited flexPopup: TPopupMenu
    Left = 500
    Top = 12
  end
  inherited Query: TADOQuery
    BeforeEdit = QueryBeforeEdit
    SQL.Strings = (
      'SELECT FORMS.* '
      '     , L.MEANING K'
      'FROM FORMS'
      
        '   , (SELECT * FROM LOOKUPS WHERE LOOKUP_TYPE = '#39'FORM_TYPE'#39' AND ' +
        'ENABLED = '#39'Y'#39') L'
      'WHERE  FORMS.KIND = L.CODE'
      '   AND %CONDITIONALS '
      '   AND %SEARCH '
      '   AND %CONPERMISSIONS '
      '   AND %CON_TYPE'
      '%SORTORDER'
      '')
    Left = 284
    Top = 152
  end
  object ColorDialog: TColorDialog
    Options = [cdFullOpen, cdPreventFullOpen, cdShowHelp, cdSolidColor, cdAnyColor]
    Left = 596
    Top = 40
  end
end
