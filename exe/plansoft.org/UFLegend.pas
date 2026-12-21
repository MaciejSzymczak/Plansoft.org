unit UFLegend;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  UFormConfig, StdCtrls, Buttons, ExtCtrls, Db, DBTables, Grids, DBGrids,
  ComCtrls, uutilityParent, ADODB, Menus,
  {used by export to excel} ActiveX, TlHelp32, OleServer,ExcelXP, Variants,
  ImgList, CheckLst, DBCtrls, Mask, ToolEdit, Dateutils, UCommon;

type
  TFLegend = class(TFormConfig)
    FLegendTabs: TPageControl;
    TabSheetL: TTabSheet;
    TabSheetG: TTabSheet;
    TabSheetR: TTabSheet;
    TabSheetS: TTabSheet;
    GridL: TDBGrid;
    GRIDG: TDBGrid;
    GRIDS: TDBGrid;
    DSL: TDataSource;
    DSG: TDataSource;
    DSR: TDataSource;
    DSS: TDataSource;
    bottomPanel: TPanel;
    FindMode: TRadioGroup;
    TabSheetCOUNTER: TTabSheet;
    gridCounter: TDBGrid;
    DSCounter: TDataSource;
    groupByForm: TCheckBox;
    SelectedSubOnly: TCheckBox;
    QueryL: TADOQuery;
    QueryG: TADOQuery;
    QueryR: TADOQuery;
    QueryS: TADOQuery;
    QueryCOUNTER: TADOQuery;
    bClose: TBitBtn;
    BRefresh: TSpeedButton;
    groupByDesc1: TCheckBox;
    groupByDesc2: TCheckBox;
    groupByDesc3: TCheckBox;
    groupByDesc4: TCheckBox;
    ppexport: TPopupMenu;
    ExportEasy: TMenuItem;
    ExportHtml: TMenuItem;
    ExcelApplication1: TExcelApplication;
    ImageList: TImageList;
    SqlR: TMemo;
    RMore: TSpeedButton;
    groupByLDesc1: TCheckBox;
    groupByLDesc2: TCheckBox;
    groupByLDesc3: TCheckBox;
    groupByLDesc4: TCheckBox;
    groupByL: TCheckBox;
    addRollUp: TCheckBox;
    TabsheetTimetableNotes: TTabSheet;
    GroupBox1: TGroupBox;
    Splitter2: TSplitter;
    GroupBox2: TGroupBox;
    Splitter3: TSplitter;
    GroupBox3: TGroupBox;
    QueryTimetableNotes: TADOQuery;
    DSTimetableNotes: TDataSource;
    notes_before: TDBMemo;
    notes_after: TDBMemo;
    internal_notes: TDBMemo;
    SpeedButton8: TSpeedButton;
    BEditor: TSpeedButton;
    SpeedButton9: TSpeedButton;
    groupByG: TCheckBox;
    groupByR: TCheckBox;
    groupByS_Name: TCheckBox;
    GroupBoxLock: TGroupBox;
    Label4: TLabel;
    LockTimeTable: TButton;
    UnlockTimeTable: TButton;
    Label6: TLabel;
    locked_by: TDBEdit;
    locked_reason: TDBEdit;
    SelectAnotherLocker: TBitBtn;
    PanelResources: TPanel;
    RoomAdvPanel: TPanel;
    BHide: TSpeedButton;
    Label1: TLabel;
    Label2: TLabel;
    SpeedButton4: TSpeedButton;
    SpeedButton5: TSpeedButton;
    SpeedButton6: TSpeedButton;
    SpeedButton7: TSpeedButton;
    Label3: TLabel;
    FormsList: TCheckListBox;
    HoursList: TCheckListBox;
    ClassesSelectedTotal: TEdit;
    MinusReservations: TCheckBox;
    Splitter1: TSplitter;
    GRIDR: TDBGrid;
    upperPanel: TPanel;
    FilterL: TEdit;
    BOleExport: TBitBtn;
    Panel1: TPanel;
    FilterG: TEdit;
    BitBtn1: TBitBtn;
    Panel2: TPanel;
    FilterR: TEdit;
    BitBtn2: TBitBtn;
    Panel3: TPanel;
    FilterS: TEdit;
    BitBtn3: TBitBtn;
    Panel4: TPanel;
    FilterSummary: TEdit;
    BitBtn4: TBitBtn;
    groupByCreatedBy: TCheckBox;
    groupByOwnerName: TCheckBox;
    groupByCreationDate: TCheckBox;
    groupByDay: TCheckBox;
    chGnewLine: TCheckBox;
    AdminMessage: TLabel;
    groupByS_Abbr: TCheckBox;
    groupByHour: TCheckBox;
    procedure GridLDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure GRIDGDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure GRIDRDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure GRIDSDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure FormCreate(Sender: TObject);
    procedure FindModeClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FLegendTabsChange(Sender: TObject);
    procedure groupByFormClick(Sender: TObject);
    procedure SelectedSubOnlyClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure QueryCOUNTERAfterOpen(DataSet: TDataSet);
    procedure QueryCOUNTERBeforeOpen(DataSet: TDataSet);
    procedure BRefreshClick(Sender: TObject);
    procedure FilterLChange(Sender: TObject);
    procedure gridCounterDblClick(Sender: TObject);
    procedure BOleExportClick(Sender: TObject);
    procedure ExportEasyClick(Sender: TObject);
    procedure ExportHtmlClick(Sender: TObject);
    procedure RMoreClick(Sender: TObject);
    procedure BHideClick(Sender: TObject);
    procedure SpeedButton4Click(Sender: TObject);
    procedure SpeedButton5Click(Sender: TObject);
    procedure SpeedButton6Click(Sender: TObject);
    procedure SpeedButton7Click(Sender: TObject);
    procedure HoursListClick(Sender: TObject);
    procedure FormsListClick(Sender: TObject);
    procedure MinusReservationsClick(Sender: TObject);
    procedure SpeedButton8Click(Sender: TObject);
    procedure BEditorClick(Sender: TObject);
    procedure SpeedButton9Click(Sender: TObject);
    procedure gridCounterCellClick(Column: TColumn);
    procedure GridLCellClick(Column: TColumn);
    procedure GRIDGCellClick(Column: TColumn);
    procedure GRIDRCellClick(Column: TColumn);
    procedure GRIDSCellClick(Column: TColumn);
    procedure LockTimeTableClick(Sender: TObject);
    procedure UnlockTimeTableClick(Sender: TObject);
    procedure locked_reasonExit(Sender: TObject);
    procedure SelectAnotherLockerClick(Sender: TObject);
    procedure locked_byExit(Sender: TObject);
  private
    gridsFontSize : integer;
    refreshAllowed : boolean;
    procedure refreshGridSize;
    procedure FormActivate(Sender: TObject); //2026-07: fixes controls left blank inside BottomPanel after switching back via Alt+Tab (same root cause as the FormShow/FLegendTabsChange fix); wired at runtime in FormCreate since UFLegend.dfm is binary-format and cannot be safely text-edited
  public
    CondL, CondG, CondR : String;
    FormsListIds : Array of string;
    HoursListIds : Array of string;
    Procedure SetWheres(aCondL, aCondG, aCondR : String);
    procedure saveFormSettings;
    procedure getFilters(var forms_filter : string; var hours_filter : string);
    Procedure SaveTimeTableNotes;
    procedure RefreshLockButtons;
  end;

var
  FLegend: TFLegend;

implementation

uses UFMain, DM, UFProgramSettings, UFLegendNavigation, AutoCreate,
  UFActionTree, UFGrouping, uutilities;

{$R *.DFM}

procedure TFLegend.GridLDrawColumnCell(Sender: TObject;
  const Rect: TRect; DataCol: Integer; Column: TColumn;
  State: TGridDrawState);
begin
  inherited;
 If Column.FieldName = 'COLOUR' Then
 Begin
   GridL.Canvas.Brush.Color := QUERYL.FieldByName('COLOUR').AsInteger;
   GridL.Canvas.FillRect(Rect);
 End;

 {
 if column.FieldName = 'AVAILABLE_LEC' then
 begin
   GridL.Canvas.Font.Color := clBlack;
   str := QUERYL.FieldByName(column.FieldName).AsString;

   GridL.Canvas.TextOut(rect.Left + 10 //+ ( (rect.Left-rect.right) - GridL.Canvas.TextWidth(str) ) div 2
                       ,rect.Top + 2
                       , str );
   GridL.Canvas.pen.mode := pmXor;
   GridL.Canvas.pen.Color := clRed;
   for t := rect.Top to rect.Bottom do
   begin
    GridL.Canvas.LineTo(rect.left,t);
    GridL.Canvas.MoveTo(rect.Right,t);
   end;
 end;
 }

end;

procedure TFLegend.GRIDGDrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
begin
  inherited;
 If Column.FieldName = 'COLOUR' Then
  Begin
   GridG.Canvas.Brush.Color := QUERYG.FieldByName('COLOUR').AsInteger;
   GridG.Canvas.FillRect(Rect);
  End;
end;

procedure TFLegend.GRIDRDrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
begin
 If Column.FieldName = 'COLOUR' Then
  Begin
   GridR.Canvas.Brush.Color := QUERYR.FieldByName('COLOUR').AsInteger;
   GridR.Canvas.FillRect(Rect);
  End;
end;

procedure TFLegend.GRIDSDrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
begin
  inherited;
 If Column.FieldName = 'COLOUR' Then
  Begin
   GridS.Canvas.Brush.Color := QUERYS.FieldByName('COLOUR').AsInteger;
   GridS.Canvas.FillRect(Rect);
  End;
end;

procedure TFLegend.FormCreate(Sender: TObject);
begin
  inherited;
  //self.AlphaBlend := true;
  self.AlphaBlendValue := 230;
  CondL := '0=0';
  CondG := '0=0';
  CondR := '0=0';
  OnActivate := FormActivate;
end;

Procedure TFLegend.SetWheres(aCondL, aCondG, aCondR : String);
Var HaveToRefresh : Boolean;
Begin
 //2010.04.28 CondL contains select clause not ids anymoore
 //HaveToRefresh := (CondL <> aCondL) or (CondG <> aCondG) or (CondR <> aCondR);
 HaveToRefresh := true;
 CondL := aCondL;
 CondG := aCondG;
 CondR := aCondR;
 if HaveToRefresh then BRefreshClick(nil);
End;


procedure TFLegend.FindModeClick(Sender: TObject);
begin
  inherited;
  FMain.refreshLegend;
end;

procedure TFLegend.FormShow(Sender: TObject);
var ActivePageName : string;
begin
  ActivePageName := getSystemParam('FLegend.FLegendTabs','');
  if ActivePageName='TabSheetL' then FLegendTabs.ActivePage := TabSheetL;
  if ActivePageName='TabSheetG' then FLegendTabs.ActivePage := TabSheetG;
  if ActivePageName='TabSheetR' then FLegendTabs.ActivePage := TabSheetR;
  if ActivePageName='TabSheetS' then FLegendTabs.ActivePage := TabSheetS;
  if ActivePageName='TabSheetCOUNTER' then FLegendTabs.ActivePage := TabSheetCOUNTER;
  if ActivePageName='TabsheetTimetableNotes' then FLegendTabs.ActivePage := TabsheetTimetableNotes;

  UpperPanel.Visible := FLegendTabs.ActivePage <> TabsheetTimetableNotes;
  BottomPanel.Visible := FLegendTabs.ActivePage <> TabsheetTimetableNotes;
  BottomPanel.Parent.Invalidate; //2026-07: fixes controls left blank inside BottomPanel until mouse-hover after showing/hiding it (same fix as UFSettings.pas ZMIANA_20270712)

  refreshAllowed := false;
  inherited;
  if flegend.Floating then begin
    FLegend.Left   := strToInt( getSystemParam('FLegend.Left'  ,intToStr(flegend.left))   );
    FLegend.Top    := strToInt( getSystemParam('FLegend.Top'   ,intToStr(flegend.top))    );
    FLegend.Width  := strToInt( getSystemParam('FLegend.Width' ,intToStr(flegend.width))  );
    FLegend.Height := strToInt( getSystemParam('FLegend.Height',intToStr(flegend.height)) );
  end;

  groupByForm.checked := StrToBool( getSystemParam('FLegend.groupByForm.checked' ));
  addRollUp.checked := StrToBool( getSystemParam('FLegend.addRollUp.checked' ));
  minusReservations.checked := StrToBool( getSystemParam('FLegend.minusReservations.checked' ));
  groupByDesc1.checked := StrToBool( getSystemParam('FLegend.groupByDesc1.checked' ));
  groupByDesc2.checked := StrToBool( getSystemParam('FLegend.groupByDesc2.checked' ));
  groupByDesc3.checked := StrToBool( getSystemParam('FLegend.groupByDesc3.checked' ));
  groupByDesc4.checked := StrToBool( getSystemParam('FLegend.groupByDesc4.checked' ));
  groupByL.checked     := StrToBool( getSystemParam('FLegend.groupByL.checked' ));

  groupByCreatedBy.checked     := StrToBool( getSystemParam('FLegend.groupByCreatedBy.checked' ));
  groupByOwnerName.checked     := StrToBool( getSystemParam('FLegend.groupByOwnerName.checked' ));
  groupByCreationDate.checked     := StrToBool( getSystemParam('FLegend.groupByCreationDate.checked' ));


  groupByG.checked      := StrToBool( getSystemParam('FLegend.groupByG.checked' ));
  chGnewLine.checked      := StrToBool( getSystemParam('FLegend.chGnewLine.checked' ));

  groupByS_Name.checked      := StrToBool( getSystemParam('FLegend.groupByS_Name.checked','+'));
  groupByS_Abbr.checked      := StrToBool( getSystemParam('FLegend.groupByS_Abbr.checked','+'));
  groupByDay.checked      := StrToBool( getSystemParam('FLegend.groupByDay.checked','+'));
  groupByHour.checked      := StrToBool( getSystemParam('FLegend.groupByHour.checked','+'));

  groupByR.checked      := StrToBool( getSystemParam('FLegend.groupByR.checked' ));
  SelectedSubOnly.checked := StrToBool( getSystemParam('FLegend.SelectedSubOnly' ));
  groupByLDesc1.checked := StrToBool( getSystemParam('FLegend.groupByLDesc1.checked' ));
  groupByLDesc2.checked := StrToBool( getSystemParam('FLegend.groupByLDesc2.checked' ));
  groupByLDesc3.checked := StrToBool( getSystemParam('FLegend.groupByLDesc3.checked' ));
  groupByLDesc4.checked := StrToBool( getSystemParam('FLegend.groupByLDesc4.checked' ));

  gridsFontSize := strToInt ( getSystemParam('FLegend.gridsFontSize','9') );
  refreshGridSize;
  refreshAllowed := true;
  BRefreshClick(nil);
end;

procedure TFLegend.FormActivate(Sender: TObject);
begin
  BottomPanel.Parent.Invalidate; //2026-07: fixes controls left blank inside BottomPanel after Alt+Tab back to the app (same fix as FormShow/FLegendTabsChange)
  UpperPanel.Parent.Invalidate;
end;

procedure TFLegend.FLegendTabsChange(Sender: TObject);
begin
  UpperPanel.Visible  := FLegendTabs.ActivePage <> TabsheetTimetableNotes;
  BottomPanel.Visible := FLegendTabs.ActivePage <> TabsheetTimetableNotes;
  BottomPanel.Parent.Invalidate; //2026-07: fixes controls left blank inside BottomPanel until mouse-hover after showing/hiding it (same fix as UFSettings.pas ZMIANA_20270712)
  BRefreshClick(nil);
end;

procedure TFLegend.groupByFormClick(Sender: TObject);
begin
  if not refreshAllowed then exit;
  BRefreshClick(nil);
end;

procedure TFLegend.SelectedSubOnlyClick(Sender: TObject);
begin
  inherited;
  BRefreshClick(nil);
end;

procedure TFLegend.refreshGridSize;
begin
  GRIDL.Font.Size := gridsFontSize;
  GRIDG.Font.Size := gridsFontSize;
  GRIDR.Font.Size := gridsFontSize;
  GRIDS.Font.Size := gridsFontSize;
  gridCounter.Font.Size := gridsFontSize;
end;


procedure TFLegend.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  SaveFormSettings;

  with fmain do
  begin
   Legend.Down := false;
   //Legenda1.Checked := Legend.Down;
  end;

  if not flegend.Floating then
    if HostDockSite.VisibleDockClientCount <= 1 then
      HostDockSite.Width := 1;
end;

procedure TFLegend.QueryCOUNTERAfterOpen(DataSet: TDataSet);
var i : integer;
    fName : string;
begin
  //ZMIANA_20270710: content-based auto width (shared tool in UFormConfig), then re-hide technical ID columns and clamp overly wide ones
  UFormConfig.AutoFitGridColumns(gridCounter, DataSet);
  for i := 0 to gridCounter.FieldCount-1 do begin
    fName := gridCounter.columns[i].FieldName;
    //SError(fName);
    if fName = 'SUB_ID' then gridCounter.Columns[i].Width := 0;
    if fName = 'SUB_ID2' then gridCounter.Columns[i].Width := 0;
    if fName = 'FOR_ID' then gridCounter.Columns[i].Width := 0;
    if fName = 'LEC_ID' then gridCounter.Columns[i].Width := 0;
    if fName = 'GRO_ID' then gridCounter.Columns[i].Width := 0;
    if fName = 'CALC_GRO_IDS' then gridCounter.Columns[i].Width := 0;
    if fName = 'CALC_ROM_IDS' then gridCounter.Columns[i].Width := 0;
    if fName = 'CALC_CLA_IDS' then gridCounter.Columns[i].Width := 0;
    if fName = 'ROM_ID' then gridCounter.Columns[i].Width := 0;
    if gridCounter.Columns[i].Width>250 then gridCounter.Columns[i].Width := 250;
  end;
end;

procedure TFLegend.QueryCOUNTERBeforeOpen(DataSet: TDataSet);
begin
  gridCounter.Columns.Clear;
end;

procedure TFLegend.saveFormSettings;
begin
  setSystemParam('FLegend.FLegendTabs', FLegendTabs.ActivePage.Name );

  UUtilityParent.GridLayoutSaveToFile('FLegend', gridCounter);
  UUtilityParent.GridLayoutSaveToFile('FLegend', gridL);
  UUtilityParent.GridLayoutSaveToFile('FLegend', gridG);
  UUtilityParent.GridLayoutSaveToFile('FLegend', gridR);
  UUtilityParent.GridLayoutSaveToFile('FLegend', gridS);

  setSystemParam('FLegend.gridsFontSize',intToStr (gridsFontSize) );

  setSystemParam('FLegend.Left'  ,intToStr ( FLegend.Left  ) );
  setSystemParam('FLegend.Top'   ,intToStr ( FLegend.Top   ) );
  setSystemParam('FLegend.Width' ,intToStr ( FLegend.Width ) );
  setSystemParam('FLegend.Height',intToStr ( FLegend.Height ) );

  setSystemParam('FLegend.groupByForm.checked',BoolToStr ( FLegend.groupByForm.checked ) );
  setSystemParam('FLegend.addRollUp.checked',BoolToStr ( FLegend.addRollUp.checked ) );
  setSystemParam('FLegend.minusReservations.checked',BoolToStr ( FLegend.minusReservations.checked ) );
  setSystemParam('FLegend.groupByDesc1.checked',BoolToStr ( FLegend.groupByDesc1.checked ) );
  setSystemParam('FLegend.groupByDesc2.checked',BoolToStr ( FLegend.groupByDesc2.checked ) );
  setSystemParam('FLegend.groupByDesc3.checked',BoolToStr ( FLegend.groupByDesc3.checked ) );
  setSystemParam('FLegend.groupByDesc4.checked',BoolToStr ( FLegend.groupByDesc4.checked ) );
  //
  setSystemParam('FLegend.groupByL.checked',BoolToStr ( FLegend.groupByL.checked ) );

  setSystemParam('FLegend.groupByCreatedBy.checked',BoolToStr ( FLegend.groupByCreatedBy.checked ) );
  setSystemParam('FLegend.groupByOwnerName.checked',BoolToStr ( FLegend.groupByOwnerName.checked ) );
  setSystemParam('FLegend.groupByCreationDate.checked',BoolToStr ( FLegend.groupByCreationDate.checked ) );

  setSystemParam('FLegend.groupByG.checked',BoolToStr ( FLegend.groupByG.checked ) );
  setSystemParam('FLegend.chGnewLine.checked',BoolToStr ( FLegend.chGnewLine.checked ) );

  setSystemParam('FLegend.groupByS_Name.checked',BoolToStr ( FLegend.groupByS_Name.checked ) );
  setSystemParam('FLegend.groupByS_Abbr.checked',BoolToStr ( FLegend.groupByS_Abbr.checked ) );
  setSystemParam('FLegend.groupByDay.checked',BoolToStr ( FLegend.groupByDay.checked ) );
  setSystemParam('FLegend.groupByHour.checked',BoolToStr ( FLegend.groupByHour.checked ) );

  setSystemParam('FLegend.groupByR.checked',BoolToStr ( FLegend.groupByR.checked ) );
  setSystemParam('FLegend.SelectedSubOnly.checked',BoolToStr ( FLegend.SelectedSubOnly.checked ) );
  setSystemParam('FLegend.groupByLDesc1.checked',BoolToStr ( FLegend.groupByLDesc1.checked ) );
  setSystemParam('FLegend.groupByLDesc2.checked',BoolToStr ( FLegend.groupByLDesc2.checked ) );
  setSystemParam('FLegend.groupByLDesc3.checked',BoolToStr ( FLegend.groupByLDesc3.checked ) );
  setSystemParam('FLegend.groupByLDesc4.checked',BoolToStr ( FLegend.groupByLDesc4.checked ) );

  if FormsList.Items.Count>0 then
   setSystemParam('FLegend.formsList.checked',checkListBoxToText(formsList) );

  if FormsList.Items.Count>0 then
   setSystemParam('FLegend.hoursList.checked',checkListBoxToText(hoursList) );

end;

procedure TFLegend.BRefreshClick(Sender: TObject);
Var forms_filter,hours_filter : string;
    periodClauseCLA  : string;
    weekVisibilityClauseCLA : string;
    periodClause  : string;
    groupByClause : string;
    orderByClause : string;
    rollUpFilter  : string;
    presId, ChildsAndParents : string;
    queryString : string;
begin
  if not refreshAllowed then exit;
  //LTotal.Visible := false;
  FindMode.Visible := FLegendTabs.ActivePage <> tabSheetCounter;
  groupByForm.Visible := (FLegendTabs.ActivePage = tabSheetCounter);
  RMore.Visible := (FLegendTabs.ActivePage = tabSheetR) and (RoomAdvPanel.Visible=false);
  groupByDesc1.Visible := (FLegendTabs.ActivePage = tabSheetCounter) and (fprogramsettings.getClassDescPlural(1)<>'');
  groupByDesc2.Visible := (FLegendTabs.ActivePage = tabSheetCounter) and (fprogramsettings.getClassDescPlural(2)<>'');
  groupByDesc3.Visible := (FLegendTabs.ActivePage = tabSheetCounter) and (fprogramsettings.getClassDescPlural(3)<>'');
  groupByDesc4.Visible := (FLegendTabs.ActivePage = tabSheetCounter) and (fprogramsettings.getClassDescPlural(4)<>'');
  //
  groupByL.Visible      := (FLegendTabs.ActivePage = tabSheetCounter);
  groupByG.Visible      := (FLegendTabs.ActivePage = tabSheetCounter);
  chGnewLine.Visible    := (FLegendTabs.ActivePage = tabSheetCounter) and groupByG.Checked;

  groupByS_Name.Visible := (FLegendTabs.ActivePage = tabSheetCounter);
  groupByS_Abbr.Visible := (FLegendTabs.ActivePage = tabSheetCounter);
  groupByDay.Visible    := (FLegendTabs.ActivePage = tabSheetCounter);
  groupByHour.Visible    := (FLegendTabs.ActivePage = tabSheetCounter);

  groupByR.Visible      := (FLegendTabs.ActivePage = tabSheetCounter);
  groupByLDesc1.Visible := (FLegendTabs.ActivePage = tabSheetCounter) and (fprogramsettings.getClassDescSingular(1)<>'');
  groupByLDesc2.Visible := (FLegendTabs.ActivePage = tabSheetCounter) and (fprogramsettings.getClassDescSingular(2)<>'');
  groupByLDesc3.Visible := (FLegendTabs.ActivePage = tabSheetCounter) and (fprogramsettings.getClassDescSingular(3)<>'');
  groupByLDesc4.Visible := (FLegendTabs.ActivePage = tabSheetCounter) and (fprogramsettings.getClassDescSingular(4)<>'');

  groupByCreatedBy.Visible      := (FLegendTabs.ActivePage = tabSheetCounter);
  groupByOwnerName.Visible      := (FLegendTabs.ActivePage = tabSheetCounter);
  groupByCreationDate.Visible   := (FLegendTabs.ActivePage = tabSheetCounter);

  //
  SelectedSubOnly.Visible := (FLegendTabs.ActivePage = tabSheetCounter);
  addRollUp.visible := FLegendTabs.ActivePage = tabSheetCounter;
  //

  //required by planner_utils.get_available_lec function
  if FindMode.ItemIndex = 0 then fmain.set_tmp_selected_dates;

  if (FLegendTabs.ActivePage = TabsheetL) or
     (FLegendTabs.ActivePage = TabsheetG) or
     (FLegendTabs.ActivePage = TabsheetR)
  then begin

    getFilters(forms_filter,hours_filter);
    ClassesSelectedTotal.Text :=
    dmodule.SingleValue(
    SearchAndReplace(SearchAndReplace(
    'select count(1) from (select day, hour from tmp_selected_dates where sessionid = userenv(''sessionid'') and :hours_filter :minus_reservations)'
    ,':hours_filter',hours_filter)
    ,':minus_reservations',iif(MinusReservations.checked,'minus select day,hour from HOLIDAY_DAYS '+fmain.gerThisPeriod+'',''))
    );

  end;

  if FLegendTabs.ActivePage = TabsheetL       then begin
    if QueryL.Active then
      UUtilityParent.GridLayoutSaveToFile(self.Name, gridL);
    dmodule.resetConnection ( QueryL );
    QueryL.SQL.Clear;
    QueryL.SQL.Add(
         SearchAndReplace(
            'SELECT lecturers.*, '+
            'nvl((case when :ClassesSelectedTotal = 0 then 100 else round ( ( (:ClassesSelectedTotal- nvl(alec.cnt,0) ) * 100) / :ClassesSelectedTotal ) end ),0) available_lec '+
            'FROM LECTURERS, LEC_PLA '+
            ',(select count(id) cnt, lec_id '+
            '      from lec_cla '+
            '     where ( day, hour ) in ( select day,hour from tmp_selected_dates where sessionid = userenv(''sessionid'') )'+
            ' group by lec_id'+
            ') alec '+
      'WHERE alec.lec_id(+) = lecturers.id and '+CondL+' AND LEC_PLA.LEC_ID = LECTURERS.ID AND PLA_ID = '+FMain.getUserOrRoleID+' AND '+fmain.getWhereFastFilter(self.filterL.text, 'LECTURERS')+' ORDER BY LAST_NAME'
      ,':ClassesSelectedTotal',ClassesSelectedTotal.Text)
      );
    QueryL.Open;
    UFormConfig.AutoFitGridColumns(gridL, QueryL);
    UUtilityParent.GridLayoutLoadFromFile (self.Name,gridL);
  end;

  if FLegendTabs.ActivePage = TabsheetG       then begin
    if QueryG.Active then
      UUtilityParent.GridLayoutSaveToFile(self.Name, gridG);
    dmodule.resetConnection ( QueryG );
    QueryG.SQL.Clear;
    QueryG.SQL.Add(
        SearchAndReplace(
        'SELECT groups.*,'+
        'nvl((case when :ClassesSelectedTotal = 0 then 100 else round ( ( (:ClassesSelectedTotal- nvl(agro.cnt,0) ) * 100) / :ClassesSelectedTotal ) end ),0) available_gro '+
        'FROM GROUPS, GRO_PLA '+
            ',(select count(id) cnt, gro_id '+
            '      from gro_cla '+
            '     where ( day, hour ) in ( select day,hour from tmp_selected_dates where sessionid = userenv(''sessionid'') )'+
            ' group by gro_id'+
            ') agro '+
        'WHERE agro.gro_id(+) = groups.id and '+CondG+' AND GRO_PLA.GRO_ID = GROUPS.ID AND PLA_ID = '+FMain.getUserOrRoleID+' AND '+fmain.getWhereFastFilter(self.filterG.text, 'GROUPS')+' ORDER BY NAME'
        ,':ClassesSelectedTotal',ClassesSelectedTotal.Text)
        );
    QueryG.Open;
    UFormConfig.AutoFitGridColumns(gridG, QueryG);
    UUtilityParent.GridLayoutLoadFromFile (self.Name,gridG);
  end;

  if FLegendTabs.ActivePage = TabsheetR       then begin
    if QueryR.Active then
      UUtilityParent.GridLayoutSaveToFile(self.Name, gridR);
    dmodule.resetConnection ( QueryR );
    QueryR.SQL.Clear;
    QueryR.SQL.Add(
      SearchAndReplace(SearchAndReplace(SearchAndReplace(SearchAndReplace(SearchAndReplace(SearchAndReplace(SearchAndReplace(SearchAndReplace(
      SqlR.Lines.Text
        ,':CondR',CondR)
        ,':UserOrRoleID',FMain.getUserOrRoleID)
        ,':fast_filter',fmain.getWhereFastFilter(self.filterR.text, 'ROOMS'))
        ,':order_by',sql_ResCat0NAME)
        ,':forms_filter',forms_filter)
        ,':hours_filter',hours_filter)
        ,':ClassesSelectedTotal',ClassesSelectedTotal.Text)
        ,':minus_reservations',iif(MinusReservations.checked,'minus select day,hour from HOLIDAY_DAYS '+fmain.gerThisPeriod+'',''))
    );
    //copytoclipboard(QueryR.sql.Text);
    QueryR.Open;
    UFormConfig.AutoFitGridColumns(gridR, QueryR);
    UUtilityParent.GridLayoutLoadFromFile (self.Name,gridR);
  end;

  if FLegendTabs.ActivePage = TabsheetS       then begin
    if QueryS.Active then
      UUtilityParent.GridLayoutSaveToFile(self.Name, gridS);
    dmodule.resetConnection ( QueryS );
    QueryS.SQL.Clear;
    QueryS.SQL.Add('SELECT * FROM SUBJECTS WHERE '+getWhereClause('SUBJECTS')+' AND '+ fmain.getWhereFastFilter(self.filterS.text, 'SUBJECTS')+' order by name');
    QueryS.Open;
    UFormConfig.AutoFitGridColumns(gridS, QueryS);
    UUtilityParent.GridLayoutLoadFromFile (self.Name,gridS);
  end;

  if FLegendTabs.ActivePage = TabsheetCounter then begin
    if (fmain.TabViewType.TabIndex = 0) then presId := ExtractWord(1,Nvl(fmain.ConLecturer.Text,'-1'),[';']);
    if (fmain.TabViewType.TabIndex = 1) then presId := ExtractWord(1,Nvl(fmain.ConGroup.Text,'-1'),[';']);
    if (fmain.TabViewType.TabIndex = 2) then presId := ExtractWord(1,Nvl(fmain.conResCat0.Text,'-1'),[';']);
    if (fmain.TabViewType.TabIndex = 3) then presId := ExtractWord(1,Nvl(fmain.ConResCat1.Text,'-1'),[';']);
    // okres tygodniowy z obiektami w kolumnach: podsumowanie dla wszystkich wyk³adowców/grup/sal widocznych w siatce
    // pusta lista (np. chwilowo, gdy wybór grup czyœci listê przed zmian¹ zak³adki) - jak wy¿ej: -1, bo "IN ()" = ORA-00936
    if convertGrid.convertMode = ConvWeekObjects then
      Case fmain.TabViewType.TabIndex Of
        0: presId := Nvl(fmain.ConLecturer.Text,'-1');
        1: presId := Nvl(fmain.ConGroup.Text,'-1');
        2: presId := Nvl(fmain.conResCat0.Text,'-1');
        3: presId := Nvl(fmain.ConResCat1.Text,'-1');
      end;
    ChildsAndParents := '('+replace(getChildsAndParents(presId, '', true, false, false),';',',')+')';   //2024.07.25 {2026-12: only exclusions with print_exclusion='+', as the grid/WWW/ICS}


    if QueryCOUNTER.Active then
      UUtilityParent.GridLayoutSaveToFile(self.Name, gridCounter);
      dmodule.resetConnection ( QueryCOUNTER );
      if Fmain.CONPERIOD.Text='' then exit;
      QueryCOUNTER.SQL.Clear;
      groupbyClause := mergeStrings(',',[
        iif(groupByDay.Checked,'CLA.DAY','')
        ,iif(groupByHour.Checked,'GRIDS.CAPTION','')
        ,iif(groupByS_Name.Checked,'SUB.NAME,SUB.ID ','')
        ,iif(groupByS_Abbr.Checked,'SUB.ABBREVIATION,SUB.ID ','')
        ,iif(groupByForm.Checked,'FR.NAME,FR.ID','')
        ,iif(groupByDesc1.Checked,'CLA.DESC1','')
        ,iif(groupByDesc2.Checked,'CLA.DESC2','')
        ,iif(groupByDesc3.Checked,'CLA.DESC3','')
        ,iif(groupByDesc4.Checked,'CLA.DESC4','')
        //
        ,iif(groupByL.Checked,'LEC.TITLE||'' ''||LEC.FIRST_NAME||'' ''||LEC.LAST_NAME,LEC.ID','')
        ,iif(groupByCreatedBy.Checked,'cla.created_by','')
        ,iif(groupByOwnerName.Checked,'cla.owner','')
        ,iif(groupByCreationDate.Checked,'cla.creation_date','')
        ,iif(groupByG.Checked and chGnewLine.Checked,'GRO.NAME,GRO.ID','')
        ,iif(groupByG.Checked and not chGnewLine.Checked,'cla.calc_groups, cla.CALC_GRO_IDS','')
        ,iif(groupByR.Checked, sql_ResCat0NAMEROM+',ROM.ID','')
        ,iif(groupBylDesc1.Checked,'LEC_CLA.DESC1','')
        ,iif(groupBylDesc2.Checked,'LEC_CLA.DESC2','')
        ,iif(groupBylDesc3.Checked,'LEC_CLA.DESC3','')
        ,iif(groupBylDesc4.Checked,'LEC_CLA.DESC4','')
      ]);
      groupbyClause := nvl(groupbyClause,'null');
      orderByClause := groupbyClause;
      if addRollUp.checked then groupbyClause := 'GROUP BY ROLLUP('+groupbyClause+ ')'
                           else groupbyClause := 'GROUP BY '+groupbyClause;

      rollUpFilter := '';
      if addRollUp.checked then rollUpFilter := ' where '+
       mergeStrings(' and ',[
          '0=0'
        , iif(groupByS_Name.Checked                       , '(("Przedmiot" is not null and SUB_ID is not null) or ("Przedmiot"=''--'' and SUB_ID is null))','')
        , iif(groupByS_Abbr.Checked                       , '(("Przedmiot_Skrot" is not null and SUB_ID2 is not null) or ("Przedmiot_Skrot"=''--'' and SUB_ID2 is null))','')
        , iif(groupByForm.Checked                    , '(("Forma" is not null and FOR_ID is not null) or ("Forma"=''--'' and FOR_ID is null))','')
        , iif(groupByL.Checked                       , '(("Wyk³adowca" is not null and LEC_ID is not null) or ("Wyk³adowca"=''--'' and LEC_ID is null))','')
        , iif(groupByG.Checked and     chGnewLine.Checked, '(("Grupa" is not null and GRO_ID is not null) or ("Grupa"=''--'' and GRO_ID is null))','')
        , iif(groupByG.Checked and not chGnewLine.Checked, '(("Grupa" is not null ) or ("Grupa"=''--''))','')
        , iif(groupByR.Checked                       , '(("Zasób" is not null and ROM_ID is not null) or ("Zasób"=''--'' and ROM_ID is null))','')
       ]);

      periodClauseCLA  :=UCommon.getWhereClausefromPeriod('ID = ' + NVL(Fmain.CONPERIOD.Text,'-1'),'CLA.');
      periodClause  := replace(periodClauseCLA,'CLA.','');
      weekVisibilityClauseCLA := UCommon.getWeekVisibilityClause(NVL(Fmain.CONPERIOD.Text,'-1'),'CLA.');  //ZMIANA_20270714: exclude classes in weeks hidden via ufmain.week_visibility
      queryString :=
        'select * from ('+cr+
       'SELECT '+mergeStrings(',',[
          iif(groupByS_Name.Checked, 'NVL(SUB.NAME,''--'') "Przedmiot", SUB.ID SUB_ID','')
        , iif(groupByS_Abbr.Checked, 'NVL(SUB.ABBREVIATION,''--'') "Przedmiot_Skrot", SUB.ID SUB_ID2','')
        , iif(groupByDay.Checked, 'CLA.DAY "Dzieñ"','')
        , iif(groupByHour.Checked, 'GRIDS.CAPTION "Godz."','')
        , iif(groupByForm.Checked, 'NVL(FR.NAME,''--'') "Forma", FR.ID FOR_ID','')
        , iif(groupByDesc1.Checked, 'NVL(CLA.DESC1,''--'') "'+fprogramSettings.getClassDescPlural(1)+'"','')
        , iif(groupByDesc2.Checked, 'NVL(CLA.DESC2,''--'') "'+fprogramSettings.getClassDescPlural(2)+'"','')
        , iif(groupByDesc3.Checked, 'NVL(CLA.DESC3,''--'') "'+fprogramSettings.getClassDescPlural(3)+'"','')
        , iif(groupByDesc4.Checked, 'NVL(CLA.DESC4,''--'') "'+fprogramSettings.getClassDescPlural(4)+'"','')
        //
        , iif(groupByL.Checked                       , 'NVL(LEC.TITLE||'' ''||LEC.FIRST_NAME||'' ''||LEC.LAST_NAME,''--'') "Wyk³adowca", LEC.ID LEC_ID','')
        , iif(groupByG.Checked and     chGnewLine.Checked, 'NVL(GRO.NAME,''--'') "Grupa", GRO.ID GRO_ID','')
        , iif(groupByG.Checked and not chGnewLine.Checked, 'NVL(cla.calc_groups,''--'') "Grupa", CALC_GRO_IDS','')
        , iif(groupByR.Checked                       , 'NVL(TRIM('+sql_ResCat0NAMEROM+'),''--'') "Zasób", ROM.ID ROM_ID','')
        //
        , iif(groupByCreatedBy.Checked, 'cla.created_by "Utworzy³"','')
        , iif(groupByOwnerName.Checked, 'cla.owner "W³aœciciel"','')
        , iif(groupByCreationDate.Checked, 'cla.creation_date "Data utworzenia"','')
        //
        , iif(groupByLDesc1.Checked, 'NVL(LEC_CLA.DESC1,''--'') "'+fprogramSettings.getClassDescSingular(1)+'"','')
        , iif(groupByLDesc2.Checked, 'NVL(LEC_CLA.DESC2,''--'') "'+fprogramSettings.getClassDescSingular(2)+'"','')
        , iif(groupByLDesc3.Checked, 'NVL(LEC_CLA.DESC3,''--'') "'+fprogramSettings.getClassDescSingular(3)+'"','')
        , iif(groupByLDesc4.Checked, 'NVL(LEC_CLA.DESC4,''--'') "'+fprogramSettings.getClassDescSingular(4)+'"','')
        //
        ,'ROUND(SUM (GRIDS.DURATION*FILL/100),2) "Liczba godzin"'
        ])+
    ' FROM '+ CR +'CLASSES  CLA ' + CR +
          ',SUBJECTS SUB ' + CR +
          ',FORMS    FR' + CR +
          ',GRIDS' + CR +
          iif( groupByLDesc1.Checked or groupByLDesc2.Checked or groupByLDesc3.Checked or groupByLDesc4.Checked or groupByL.Checked, ',LEC_CLA, LECTURERS LEC ' + CR,'')+
          iif( groupByG.Checked and chGnewLine.Checked, ',GRO_CLA, GROUPS GRO ' + CR,'')+
          iif( groupByR.Checked                       , ',ROM_CLA, ROOMS ROM ' + CR,'')+
    ' WHERE cla.owner <> ''AUTO'' and '+ periodClauseCLA + weekVisibilityClauseCLA + CR +
      ' AND ('
          + fmain.getWhereFastFilter(self.filterSummary.text, 'SUB')
          + ' or ' + fmain.getWhereFastFilter(self.filterSummary.text, 'FR')
          + iif(groupByLDesc1.Checked or groupByLDesc2.Checked or groupByLDesc3.Checked or groupByLDesc4.Checked  or groupByL.Checked,
              ' or ' + fmain.getWhereFastFilter(self.filterSummary.text, 'LEC')
            + ' or xxmsz_tools.erasePolishChars(upper(LEC_CLA.DESC1)) LIKE '''+replacePolishChars( ansiuppercase(self.filterSummary.text))+'%'''
            + ' or xxmsz_tools.erasePolishChars(upper(LEC_CLA.DESC2)) LIKE '''+replacePolishChars( ansiuppercase(self.filterSummary.text))+'%'''
            + ' or xxmsz_tools.erasePolishChars(upper(LEC_CLA.DESC3)) LIKE '''+replacePolishChars( ansiuppercase(self.filterSummary.text))+'%'''
            + ' or xxmsz_tools.erasePolishChars(upper(LEC_CLA.DESC4)) LIKE '''+replacePolishChars( ansiuppercase(self.filterSummary.text))+'%'''
          , '')
          + iif(groupByG.Checked and chGnewLine.Checked,
              ' or ' + fmain.getWhereFastFilter(self.filterSummary.text, 'GRO')
              , '')
          + iif(groupByG.Checked and not chGnewLine.Checked,
              ' or upper(cla.calc_groups) like ''%' + upperCase(self.filterSummary.text) + '%'''
              , '')
          + iif(groupByR.Checked,
              ' or ' + fmain.getWhereFastFilter(self.filterSummary.text, 'ROM')
              , '')
          + iif(groupByOwnerName.Checked,
              ' or upper(cla.owner) like ''%' + upperCase(self.filterSummary.text) + '%'''
              , '')
          + iif(groupByCreatedBy.Checked,
              ' or upper(cla.created_by) like ''%' + upperCase(self.filterSummary.text) + '%'''
          , '')
      +' ) '+CR+
      iif(groupByLDesc1.Checked or groupByLDesc2.Checked or groupByLDesc3.Checked or groupByLDesc4.Checked  or groupByL.Checked, ' AND LEC_CLA.CLA_ID(+) = CLA.ID AND LEC_CLA.LEC_ID=LEC.ID(+)' + CR,'')+
      iif(groupByG.Checked and chGnewLine.Checked, ' AND GRO_CLA.CLA_ID(+) = CLA.ID AND GRO_CLA.GRO_ID=GRO.ID(+)' + CR,'')+
      iif(groupByR.Checked                       , ' AND ROM_CLA.CLA_ID(+) = CLA.ID AND ROM_CLA.ROM_ID=ROM.ID(+)' + CR,'')+
      ' AND SUB.ID(+) = CLA.SUB_ID' + CR +
      ' AND FR.ID = CLA.FOR_ID' + CR +
      ' AND GRIDS.NO = CLA.HOUR' + CR +
      iif( groupByG.Checked and chGnewLine.Checked, ' AND GRO_CLA.IS_CHILD = ''N''' + CR,'')+
      iif( (fmain.TabViewType.TabIndex = 0), 'and cla.id in (select cla_id from lec_cla where lec_id in '+ChildsAndParents+')'    ,'') + CR +
      iif( (fmain.TabViewType.TabIndex = 1), 'and cla.id in (select cla_id from gro_cla where gro_id in '+ChildsAndParents+')'    ,'') + CR +
      iif( (fmain.TabViewType.TabIndex = 2), 'and cla.id in (select cla_id from rom_cla where rom_id in '+ChildsAndParents+')'    ,'') + CR +
      iif( (fmain.TabViewType.TabIndex = 3), 'and cla.id in (select cla_id from rom_cla where rom_id in '+ChildsAndParents+')'    ,'') + CR +
      iif( (fmain.TabViewType.TabIndex = 5), 'and cla.sub_id = '+nvl(fmain.ConSubject.Text,'-1')+' '                                     ,'') + CR +
      iif ( SelectedSubOnly.Checked, iif( not isBlank(fmain.ConSubject.Text),'   AND sub_id = '+fmain.ConSubject.Text+' ','')
                     , 'and 0=0') + CR +
    groupbyClause+ CR +
    'ORDER BY '+orderByClause+
    ')' + cr+ rollUpFilter;

    QueryCOUNTER.SQL.Add( queryString );

    fmain.wlog('Start : OpenSQL:  ' + QueryCOUNTER.SQL.text);
    fmain.wlog('QueryCOUNTER STOP');

    //copyToclipboard(QueryCOUNTER.SQL.text);     // 2024.07.25
    QueryCOUNTER.Open;
    UUtilityParent.GridLayoutLoadFromFile (self.Name,gridCounter);
  end;

  if FLegendTabs.ActivePage = TabsheetTimetableNotes  then begin
    GroupBoxLock.Visible :=  fmain.getCurrentObjectId <> -1;
    SaveTimeTableNotes;
    dmodule.resetConnection ( QueryTimetableNotes );
    dmodule.openSQL(
         QueryTimetableNotes
         ,'select id, per_id, res_id, notes_before, notes_after, internal_notes, locked_by, locked_reason from timetable_notes where per_id=:per_id and res_id=:res_id' ,
         'per_id='+ fmain.conPeriod.Text+
         ';res_id='+ intToStr(fmain.getCurrentObjectId)
         );
    if QueryTimetableNotes.RecordCount = 0 then begin
      if (fmain.conPeriod.Text<>'') and (fmain.getCurrentObjectId<>1) then begin
        QueryTimetableNotes.Insert;
        QueryTimetableNotes['ID'] := DModule.SingleValue('select main_seq.nextval from dual');
        QueryTimetableNotes['per_id'] := fmain.conPeriod.Text;
        QueryTimetableNotes['res_id'] := intToStr(fmain.getCurrentObjectId);
      end;
    End;

   if GroupBoxLock.Visible then
     RefreshLockButtons;
  end;

  BottomPanel.Parent.Invalidate; //2026-08: BRefreshClick toggles Visible on ~20 controls inside BottomPanel depending on the active tab - this is called far more often than FormShow/FormActivate/FLegendTabsChange (which already had this fix), so it was the actual gap: refreshing while another window had painted over this area left stale pixels behind until something else forced a repaint
end;

procedure TFLegend.FilterLChange(Sender: TObject);
begin
  BRefreshClick(nil);
end;

procedure TFLegend.gridCounterDblClick(Sender: TObject);
begin
//copyToclipboard(QueryCOUNTER.SQL.Text);
end;

procedure TFLegend.BOleExportClick(Sender: TObject);
var point : tpoint;
    btn   : tcontrol;
begin
 btn     := sender as tcontrol;
 Point.x := 0;
 Point.y := btn.Height;
 Point   := btn.ClientToScreen(Point);
 ppexport.Popup(Point.X,Point.Y);
end;

procedure TFLegend.ExportEasyClick(Sender: TObject);
var aGrid : TDBGrid;
begin
 if FLegendTabs.ActivePage = TabsheetCounter then aGrid := gridCounter;
 if FLegendTabs.ActivePage = TabsheetL then aGrid := gridL;
 if FLegendTabs.ActivePage = TabsheetG then aGrid := gridG;
 if FLegendTabs.ActivePage = TabsheetR then aGrid := gridR;
 if FLegendTabs.ActivePage = TabsheetS then aGrid := gridS;
 dmodule.ExportToExcel(aGrid);
end;

procedure TFLegend.ExportHtmlClick(Sender: TObject);
var aGrid : TDBGrid;
begin
 if FLegendTabs.ActivePage = TabsheetCounter then aGrid := gridCounter;
 if FLegendTabs.ActivePage = TabsheetL then aGrid := gridL;
 if FLegendTabs.ActivePage = TabsheetG then aGrid := gridG;
 if FLegendTabs.ActivePage = TabsheetR then aGrid := gridR;
 if FLegendTabs.ActivePage = TabsheetS then aGrid := gridS;
 dmodule.ExportToHTML(aGrid);
end;

procedure TFLegend.RMoreClick(Sender: TObject);
var i :  integer;
    savedValues: string;
begin
  RoomAdvPanel.Visible := true;
  RMore.Visible := false;

  dmodule.OpenSQL('select abbreviation,id from forms where id in (select for_id from for_pla where pla_id='+fmain.getUserOrRoleID+') order by 1');
  SetLength(FormsListIds, dmodule.QWork.RecordCount);
  FormsList.Items.Clear;
  i :=0;
  with dmodule.QWork do begin
    first;
    while not eof do begin
      FormsList.AddItem(fieldByName('abbreviation').AsString,nil);
      FormsListIds[i] := fieldByName('id').AsString;
      next;
      i := i + 1;
    end;
  end;

  for i := 0 to FormsList.Items.Count-1 Do
    FormsList.Checked[i] := true;

  savedValues := getSystemParam('FLegend.formsList.checked');
  if length(savedValues)=formslist.Items.Count then
    checkListBoxToBool(formslist,savedValues);

  dmodule.OpenSQL('select caption,no from grids order by 2');
  SetLength(HoursListIds, dmodule.QWork.RecordCount);
  HoursList.Items.Clear;
  i :=0;
  with dmodule.QWork do begin
    first;
    while not eof do begin
      HoursList.AddItem(fieldByName('caption').AsString,nil);
      HoursListIds[i] := fieldByName('no').AsString;
      next;
      i := i + 1;
    end;
  end;

  for i := 0 to HoursList.Items.Count-1 Do
    HoursList.Checked[i] := true;

  savedValues := getSystemParam('FLegend.hoursList.checked');
  if length(savedValues)=hoursList.Items.Count then
    checkListBoxToBool(hoursList,savedValues);

  BRefreshClick(nil);
end;

procedure TFLegend.BHideClick(Sender: TObject);
begin
  RoomAdvPanel.Visible := false;
  RMore.Visible := true;
  BRefreshClick(nil);
end;

procedure TFLegend.getFilters(var forms_filter : string; var hours_filter : string);
var FormIds : string;
    HourIds : string;
    i : integer;
    allFormsChecked : boolean;
    allHoursChecked : boolean;
    noFormsChecked : boolean;
    noHoursChecked : boolean;
begin
 FormIds := '';
 allFormsChecked := true;
 noFormsChecked := true;
 for i := 0 to FormsList.items.Count-1 do begin
   if FormsList.Checked[i]
     then begin
       FormIds := merge(FormIds,FormsListIds[i],',');
       noFormsChecked := false;
     end
     else allFormsChecked := false;
 end;

 HourIds := '';
 allHoursChecked := true;
 noHoursChecked := true;
 for i := 0 to HoursList.items.Count-1 do begin
   if HoursList.Checked[i]
     then begin
       HourIds := merge(HourIds,HoursListIds[i],',');
       noHoursChecked := false;
     end
     else allHoursChecked := false;
 end;

 if (allFormsChecked) or (noFormsChecked) or(not RoomAdvPanel.visible)
 then forms_filter := '0=0'
 else  forms_filter :=  'for_id in ('+FormIds+')';

 if (allHoursChecked) or (noHoursChecked)or(not RoomAdvPanel.visible)
 then hours_filter := '0=0'
 else  hours_filter :=  'hour in ('+HourIds+')';

end;

procedure TFLegend.SpeedButton4Click(Sender: TObject);
var i : integer;
begin
  for i := 0 to FormsList.Items.Count-1 Do
    FormsList.Checked[i] := true;
end;

procedure TFLegend.SpeedButton5Click(Sender: TObject);
var i : integer;
begin
  for i := 0 to FormsList.Items.Count-1 Do
    FormsList.Checked[i] := false;
end;

procedure TFLegend.SpeedButton6Click(Sender: TObject);
var i : integer;
begin
  for i := 0 to HoursList.Items.Count-1 Do
    HoursList.Checked[i] := true;
end;

procedure TFLegend.SpeedButton7Click(Sender: TObject);
var i : integer;
begin
  for i := 0 to HoursList.Items.Count-1 Do
    HoursList.Checked[i] := false;
end;

procedure TFLegend.HoursListClick(Sender: TObject);
begin
  BRefreshClick(nil);
end;

procedure TFLegend.FormsListClick(Sender: TObject);
begin
  BRefreshClick(nil);
end;

procedure TFLegend.MinusReservationsClick(Sender: TObject);
begin
  BRefreshClick(nil);
end;

Procedure TFLegend.SaveTimeTableNotes;
begin
 if dm.dmodule.ADOConnection.Connected then begin
    If (QueryTimetableNotes.State = dsEdit) Or (QueryTimetableNotes.State = dsInsert) Then QueryTimetableNotes.Post;
    Fmain.AutoSaveCounterDown := 10;
 end;
end;

procedure TFLegend.SpeedButton8Click(Sender: TObject);
begin
  If (QueryTimetableNotes.State = dsEdit) Or (QueryTimetableNotes.State = dsInsert) Then
    QueryTimetableNotes.Cancel;
end;

procedure TFLegend.BEditorClick(Sender: TObject);
begin
  SError(
  'Twórz profesjonalnie wygl¹daj¹ce nag³ówki i stopki za pomoc¹ prostego edytora tekstu, który zaraz zostanie uruchomiony.'+cr+
  'Edytor sk³ada siê z dwóch okien: lewego i prawego.'+cr+
  'W lewym oknie utwórz nag³ówek (stopkê).'+cr+
  'Zawartoœæ prawego okna skopiuj do pola w aplikacji Plansoft.org.'+cr+
  'To wszystko, powodzenia!',showMonthly);

ExecuteFile('http://html-online.com/editor/','','',SW_SHOWMAXIMIZED);
end;

procedure TFLegend.SpeedButton9Click(Sender: TObject);
begin
  FMain.Ustawieniaprogramu1Click(nil);
end;

procedure TFLegend.gridCounterCellClick(Column: TColumn);
var itemsL, itemsG, itemsR, itemsF, itemsS : TStringList;
    t : Integer;
 function hasAccess (pId : String; const quiet : boolean = false) : boolean;
 var sql : string;
     UserOrRoleID : string;
 begin
  UserOrRoleID := fmain.getUserOrRoleID;
  sql :=
  ' select 1 from lec_pla where lec_id=:pId1 and pla_id=:pla_id1 union '+
  ' select 1 from gro_pla where gro_id=:pId2 and pla_id=:pla_id2 union '+
  ' select 1 from rom_pla where rom_id=:pId3 and pla_id=:pla_id3 union '+
  ' select 1 from sub_pla where sub_id=:pId4 and pla_id=:pla_id4 union '+
  ' select 1 from for_pla where for_id=:pId5 and pla_id=:pla_id5 ';
  dmodule.OpenSQL(sql,
     'pid1='+pId
   +';pid2='+pId
   +';pid3='+pId
   +';pid4='+pId
   +';pid5='+pId
   +';pla_id1='+UserOrRoleID
   +';pla_id2='+UserOrRoleID
   +';pla_id3='+UserOrRoleID
   +';pla_id4='+UserOrRoleID
   +';pla_id5='+UserOrRoleID
   );
  result := dmodule.QWork.Fields[0].AsString='1';
  if (not result) and (not quiet) then SError('Brak uprawnien');
 end;

 // Rozk³ad wszystkich wyk³adowców / grup / sal: identyfikatory ze wszystkich wierszy podsumowania godzin
 // (bez powtórzeñ, w kolejnoœci wierszy); obiekty bez uprawnieñ s¹ pomijane - jeden komunikat na koñcu
 function allIds (kind : char) : string;
 var bm : TBookmark;
     ids, skipped : TStringList;
     t : integer;
     procedure add(id : string);
     begin
       if (id = '') or (ids.IndexOf(id) >= 0) or (skipped.IndexOf(id) >= 0) then exit;
       if hasAccess(id, true) then ids.Add(id) else skipped.Add(id);
     end;
 begin
   result := '';
   ids := TStringList.Create;
   skipped := TStringList.Create;
   bm := QueryCounter.GetBookmark;
   QueryCounter.DisableControls;
   try
     QueryCounter.First;
     while not QueryCounter.Eof do begin
       case kind of
         'L': add(QueryCounter.FieldByName('LEC_ID').AsString);
         'R': add(QueryCounter.FieldByName('ROM_ID').AsString);
         'G': if chGnewLine.Checked then add(QueryCounter.FieldByName('GRO_ID').AsString)
              else for t := 1 to WordCount(QueryCounter.FieldByName('CALC_GRO_IDS').AsString, [';']) do
                add(ExtractWord(t, QueryCounter.FieldByName('CALC_GRO_IDS').AsString, [';']));
       end;
       QueryCounter.Next;
     end;
     for t := 0 to ids.Count - 1 do result := Merge(result, ids[t], ';');
     if skipped.Count > 0 then
       SError('Pominiêto obiekty, do których nie masz uprawnieñ: ' + IntToStr(skipped.Count));
   finally
     QueryCounter.GotoBookmark(bm);
     QueryCounter.FreeBookmark(bm);
     QueryCounter.EnableControls;
     ids.Free;
     skipped.Free;
   end;
 end;

 var ids : string;

begin
  itemsL := TStringList.Create;
  itemsG := TStringList.Create;
  itemsR := TStringList.Create;
  itemsF := TStringList.Create;
  itemsS := TStringList.Create;
  try
    if (groupByL.Checked) and (QueryCounter.FieldByName('LEC_ID').AsString<>'') then
      itemsL.Add(QueryCounter.FieldByName('LEC_ID').AsString + '|' + QueryCounter.FieldByName('Wyk³adowca').AsString);

    if (groupByG.Checked) and (chGnewLine.checked) and (QueryCounter.FieldByName('GRO_ID').AsString<>'') then
      itemsG.Add(QueryCounter.FieldByName('GRO_ID').AsString + '|' + QueryCounter.FieldByName('Grupa').AsString);

    // one row per group instead of only the first - a grouped row can legitimately involve several groups
    if (groupByG.Checked) and (not chGnewLine.checked) and (QueryCounter.FieldByName('CALC_GRO_IDS').AsString<>'') then
      for t := 1 to WordCount(QueryCounter.FieldByName('CALC_GRO_IDS').AsString, [';']) do
        itemsG.Add(
          ExtractWord(t, QueryCounter.FieldByName('CALC_GRO_IDS').AsString, [';']) + '|' +
          ExtractWord(t, QueryCounter.FieldByName('Grupa').AsString, [';'])
        );

    if (groupByR.Checked) and (QueryCounter.FieldByName('ROM_ID').AsString<>'') then
      itemsR.Add(QueryCounter.FieldByName('ROM_ID').AsString + '|' + QueryCounter.FieldByName('Zasób').AsString);

    if (groupByS_Name.Checked) and (QueryCounter.FieldByName('SUB_ID').AsString<>'') then
      itemsS.Add(QueryCounter.FieldByName('SUB_ID').AsString + '|' + QueryCounter.FieldByName('Przedmiot').AsString);

    if (groupByS_Abbr.Checked) and (QueryCounter.FieldByName('SUB_ID2').AsString<>'') then
      itemsS.Add(QueryCounter.FieldByName('SUB_ID2').AsString + '|' + QueryCounter.FieldByName('Przedmiot_Skrot').AsString);

    if (groupByForm.Checked) and (QueryCounter.FieldByName('FOR_ID').AsString<>'') then
      itemsF.Add(QueryCounter.FieldByName('FOR_ID').AsString + '|' + QueryCounter.FieldByName('Forma').AsString);

    FLegendNavigation.open(itemsL, itemsG, itemsR, itemsF, itemsS);

    if FLegendNavigation.selectedOption='dspL' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; fmain.TabViewType.TabIndex := 0; fmain.conlecturer.Text := FLegendNavigation.selectedId; end;
    if FLegendNavigation.selectedOption='dspG' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; fmain.TabViewType.TabIndex := 1; fmain.congroup.Text := FLegendNavigation.selectedId; end;
    if FLegendNavigation.selectedOption='dspR' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; fmain.TabViewType.TabIndex := 2; fmain.conResCat0.Text := FLegendNavigation.selectedId; end;
    if (FLegendNavigation.selectedOption='dspAllL') or (FLegendNavigation.selectedOption='dspAllG') or (FLegendNavigation.selectedOption='dspAllR') then begin
      ids := allIds(FLegendNavigation.selectedOption[7]);
      if ids = '' then exit;
      case FLegendNavigation.selectedOption[7] of
        'L': begin fmain.TabViewType.TabIndex := 0; fmain.conlecturer.Text := ids; end;
        'G': begin fmain.TabViewType.TabIndex := 1; fmain.congroup.Text   := ids; end;
        'R': begin fmain.TabViewType.TabIndex := 2; fmain.conResCat0.Text := ids; end;
      end;
    end;
    if FLegendNavigation.selectedOption='dspS' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; fmain.TabViewType.TabIndex := 5; fmain.DrawSuppressionS.Checked := true; fmain.consubject.Text := FLegendNavigation.selectedId; end;
    if FLegendNavigation.selectedOption='dspF' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; fmain.DrawSuppressionF.Checked := true; fmain.conForm.Text := FLegendNavigation.selectedId; end;

    if FLegendNavigation.selectedOption='EditL' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; LECTURERSShowModalAsSingleRecord(aedit,FLegendNavigation.selectedId); end;
    if FLegendNavigation.selectedOption='EditG' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; GROUPSShowModalAsSingleRecord(aedit,FLegendNavigation.selectedId); end;
    if FLegendNavigation.selectedOption='EditR' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; ROOMSShowModalAsSingleRecord(aedit,FLegendNavigation.selectedId); end;
    if FLegendNavigation.selectedOption='EditS' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; SUBJECTSShowModalAsSingleRecord(aedit,FLegendNavigation.selectedId); end;
    if FLegendNavigation.selectedOption='EditF' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; FORMSShowModalAsSingleRecord(aedit,FLegendNavigation.selectedId); end;

    if FLegendNavigation.selectedOption='StatL' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; Fmain.OpenFGrouping('L',FLegendNavigation.selectedId); end;
    if FLegendNavigation.selectedOption='StatG' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; Fmain.OpenFGrouping('G',FLegendNavigation.selectedId); end;
    if FLegendNavigation.selectedOption='StatR' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; Fmain.OpenFGrouping('R',FLegendNavigation.selectedId); end;
    if FLegendNavigation.selectedOption='StatS' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; Fmain.OpenFGrouping('S',FLegendNavigation.selectedId); end;
    if FLegendNavigation.selectedOption='StatF' then begin if not hasAccess(FLegendNavigation.selectedId) then exit; Fmain.OpenFGrouping('F',FLegendNavigation.selectedId); end;
  finally
    itemsL.Free; itemsG.Free; itemsR.Free; itemsF.Free; itemsS.Free;
  end;
end;

procedure TFLegend.GridLCellClick(Column: TColumn);
var resourceId : shortString;
begin
  resourceId := queryL.fieldByName('Id').AsString;
  FActionTree.showList('L');
  case FActionTree.selectedOption of
    0: begin
         LECTURERSShowModalAsSingleRecord(aedit,resourceId);
       end;
    1: begin
         fmain.TabViewType.TabIndex := 0;
         fmain.conlecturer.Text := uutilities.getChildsAndParents(resourceId, '', true, false, false); {2026-12: only exclusions with print_exclusion='+', as the grid/WWW/ICS}
       end;
    2: FMain.OpenFGrouping('L',resourceId);
  end;
end;

procedure TFLegend.GRIDGCellClick(Column: TColumn);
var resourceId : shortString;
begin
  resourceId := queryG.fieldByName('Id').AsString;
  FActionTree.showList('G');
  case FActionTree.selectedOption of
    0: GROUPSShowModalAsSingleRecord(aedit,resourceId);
    1: begin
         fmain.TabViewType.TabIndex := 1;
         fmain.congroup.Text := uutilities.getChildsAndParents(resourceId, '', true, false, false); {2026-12: only exclusions with print_exclusion='+', as the grid/WWW/ICS}
       end;
    2: FMain.OpenFGrouping('G',resourceId);
  end;
end;

procedure TFLegend.GRIDRCellClick(Column: TColumn);
var resourceId : shortString;
begin
  resourceId := queryR.fieldByName('Id').AsString;
  FActionTree.showList('R');
  case FActionTree.selectedOption of
    0: ROOMSShowModalAsSingleRecord(aedit,resourceId);
    1: begin
       FMain.TabViewType.TabIndex := 2;
       FMain.conResCat0.Text := uutilities.getChildsAndParents(resourceId, '', true, false, false); {2026-12: only exclusions with print_exclusion='+', as the grid/WWW/ICS}
       end;
    2: FMain.OpenFGrouping('R',resourceId);
  end;

end;

procedure TFLegend.GRIDSCellClick(Column: TColumn);
var resourceId : shortString;
begin
  resourceId := queryS.fieldByName('Id').AsString;
  FActionTree.showList('S');
  case FActionTree.selectedOption of
    0: SUBJECTSShowModalAsSingleRecord(aedit,resourceId);
    1: begin FMain.CONSUBJECT.Text := resourceId; end;
    2: FMain.OpenFGrouping('S',resourceId);
  end;
end;

procedure TFLegend.RefreshLockButtons;
Var canForceUnlock : boolean;
Begin
  canForceUnlock := isAdmin;
  LockTimeTable.Visible := locked_by.text ='';
  UnlockTimeTable.Visible := isOwner(locked_by.text) OR (canForceUnlock and (LockTimeTable.Visible=false));
  locked_reason.ReadOnly := (locked_by.text<>'') and (not isOwner(locked_by.text)) and (canForceUnlock=false);
  locked_by.ReadOnly := (locked_by.text<>'') and (not isOwner(locked_by.text)) and (canForceUnlock=false);
  if locked_reason.ReadOnly then locked_reason.Color := clBtnFace else locked_reason.Color := clWindow;
  if locked_by.ReadOnly then locked_by.Color := clBtnFace else locked_by.Color := clWindow;
  SelectAnotherLocker.Visible := not locked_by.ReadOnly;
  AdminMessage.Visible := (canForceUnlock) and (locked_by.text<>'');
End;

procedure TFLegend.LockTimeTableClick(Sender: TObject);
begin
    if locked_reason.text='' then begin
      SError('Podaj powód blokady');
      exit;
    end;

   if dm.dmodule.ADOConnection.Connected then
      If QueryTimetableNotes.State = dsBrowse Then QueryTimetableNotes.Edit;

    QueryTimetableNotes['locked_by'] := dm.UserName;
    RefreshLockButtons;
end;

procedure TFLegend.UnlockTimeTableClick(Sender: TObject);
begin
   if dm.dmodule.ADOConnection.Connected then
      If QueryTimetableNotes.State = dsBrowse Then QueryTimetableNotes.Edit;

  QueryTimetableNotes['locked_by'] := '';
  QueryTimetableNotes['locked_reason'] := '';
  RefreshLockButtons;
end;

procedure TFLegend.locked_reasonExit(Sender: TObject);
begin
 if   (QueryTimetableNotes.FieldByName('locked_reason').AsString<>'')
  and (QueryTimetableNotes.State = dsEdit)
  and (QueryTimetableNotes.FieldByName('locked_by').AsString='')
 then LockTimeTableClick(nil);
end;

procedure TFLegend.SelectAnotherLockerClick(Sender: TObject);
Var KeyValue : ShortString;
begin
  if locked_reason.text='' then begin
    SError('Podaj powód blokady');
    exit;
  end;

  KeyValue := '';
  If PLANNERSShowModalAsSelect(KeyValue, 'PLANNERS.TYPE=''USER''') = mrOK Then Begin
    KeyValue := DModule.SingleValue('SELECT NAME FROM PLANNERS WHERE ID='+KeyValue);
    if ExistsValue(QueryTimetableNotes.FieldByName('locked_by').AsString, [';'], KeyValue)
      then //
      else begin
        if dm.dmodule.ADOConnection.Connected then
          If QueryTimetableNotes.State = dsBrowse Then QueryTimetableNotes.Edit;
        QueryTimetableNotes['locked_by'] := Merge(QueryTimetableNotes.FieldByName('locked_by').AsString, KeyValue, ';');
        RefreshLockButtons;
      end;
  End;
end;
procedure TFLegend.locked_byExit(Sender: TObject);
Var Values, IDs : String;
begin
  if (locked_reason.text='') and (QueryTimetableNotes.FieldByName('locked_by').AsString<>'') then begin
    if dm.dmodule.ADOConnection.Connected then
      If QueryTimetableNotes.State = dsBrowse Then QueryTimetableNotes.Edit;
    QueryTimetableNotes['locked_by'] := '';
    SError('Podaj powód blokady');
    exit;
  end;

 Values := QueryTimetableNotes.FieldByName('locked_by').AsString;
 ValidValues('PLANNERS',Values,'NAME',IDs);

 if values <> QueryTimetableNotes.FieldByName('locked_by').AsString then
 begin
   if dm.dmodule.ADOConnection.Connected then
     If QueryTimetableNotes.State = dsBrowse Then QueryTimetableNotes.Edit;
   QueryTimetableNotes['locked_by'] := Values;
 end;

 RefreshLockButtons;
end;

end.
