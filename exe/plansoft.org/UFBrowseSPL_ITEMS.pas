unit UFBrowseSPL_ITEMS;

// Study plan 2 (Plan2) - tables SPL_ITEMS and SPL_ITEM_CLA, package SPL_PKG (cd/serverInstall/updates/2026.11.21.sql).
// Used instead of UFBrowseTT_COMBINATIONS when "Plan studiów 2" is switched on (FProgramSettings.Plan2Enabled).
// Resource tags used by the filter and edit controls: 1 lecturer, 2 group, 3 room, 4 subject, 5 form, 6 period.

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, UFBrowseParent, OleServer, ExcelXP, DB, ADODB, ImgList,
  ExtCtrls, StrHlder, Menus, ToolEdit, RXDBCtrl, Mask, DBCtrls, StdCtrls,
  ComCtrls, Grids, DBGrids, Buttons;

type
  TFBrowseSPL_ITEMS = class(TFBrowseParent)
    BRecalc: TBitBtn;
    LFltLec: TLabel;
    FltLec: TEdit;
    FltLecValue: TEdit;
    BFltLecClear: TBitBtn;
    LFltGro: TLabel;
    FltGro: TEdit;
    FltGroValue: TEdit;
    BFltGroClear: TBitBtn;
    LFltRom: TLabel;
    FltRom: TEdit;
    FltRomValue: TEdit;
    BFltRomClear: TBitBtn;
    LFltSub: TLabel;
    FltSub: TEdit;
    FltSubValue: TEdit;
    BFltSubClear: TBitBtn;
    LFltFor: TLabel;
    FltFor: TEdit;
    FltForValue: TEdit;
    BFltForClear: TBitBtn;
    LFltPer: TLabel;
    FltPer: TEdit;
    FltPerValue: TEdit;
    BFltPerClear: TBitBtn;
    CompareMode: TRadioGroup;
    DetSplitter: TSplitter;
    DetPanel: TPanel;
    LDetails: TPanel;
    GridClasses: TDBGrid;
    EditPanel: TPanel;
    LPER: TLabel;
    PER_ID: TDBEdit;
    PER_VALUE: TEdit;
    LGRO: TLabel;
    GRO_ID: TDBEdit;
    GRO_VALUE: TEdit;
    LSUB: TLabel;
    SUB_ID: TDBEdit;
    SUB_VALUE: TEdit;
    LFOR: TLabel;
    FOR_ID: TDBEdit;
    FOR_VALUE: TEdit;
    LLEC: TLabel;
    LEC_ID: TDBEdit;
    LEC_VALUE: TEdit;
    BLECClear: TBitBtn;
    BCreatePlan: TBitBtn;
    BDeleteShown: TBitBtn;
    LPLANNED_HOURS: TLabel;
    PLANNED_HOURS: TDBEdit;
    LSCHEDULED_HOURS: TLabel;
    SCHEDULED_HOURS: TDBEdit;
    LDESC1: TLabel;
    DESC1: TDBEdit;
    LSORT_ORDER: TLabel;
    SORT_ORDER: TDBEdit;
    LINTEGRATION_ID: TLabel;
    INTEGRATION_ID: TDBEdit;
    QClasses: TADOQuery;
    DSClasses: TDataSource;
    TimerDetails: TTimer;
    procedure FormShow(Sender: TObject);
    procedure BRecalcClick(Sender: TObject);
    procedure BFltSelClick(Sender: TObject);
    procedure BFltClearClick(Sender: TObject);
    procedure FltChange(Sender: TObject);
    procedure CompareModeClick(Sender: TObject);
    procedure QueryAfterScroll(DataSet: TDataSet);
    procedure TimerDetailsTimer(Sender: TObject);
    procedure EditIdChange(Sender: TObject);
    procedure BEditSelClick(Sender: TObject);
    procedure BLecClearClick(Sender: TObject);
    procedure BCreatePlanClick(Sender: TObject);
    procedure BDeleteShownClick(Sender: TObject);
  private
    DetailsCounter : integer;
    function  fltEdit(aTag : integer) : TEdit;
    function  fltValue(aTag : integer) : TEdit;
    function  selectResource(aTag : integer; var aId : ShortString) : boolean;
    function  resourceName(aTag : integer; aId : string) : string;
    procedure refreshDetails;
    procedure embedClearButtons;
  public
    procedure GetTableName;             override;
    procedure CustomConditions;         override;
    function  CheckRecord : Boolean;    override;
    procedure DefaultValues;            override;
    procedure AfterPost;                override;
    function  getSearchFilter : string; override;
    function  getFindCaption : string;  override;
  end;

var
  FBrowseSPL_ITEMS: TFBrowseSPL_ITEMS;

procedure SPL_ITEMSShowModalAsBrowser;
//2026-11: one study plan item (Action: AEdit ...), e.g. a double click on the list "Plan studiów" in the main window
function  SPL_ITEMSShowModalAsSingleRecord(Action : Integer; var ID : ShortString) : TModalResult;
//selection of study plan items (ids "1,2,3"), filters preset: period (a period of items overlapping aPerId), lecturer, group
function  SPL_ITEMSShowModalAsMultiSelect(var IDs : String; aPerId, aLecId, aGroId : string) : TModalResult;
//items (ids "1,2,3", in this order) to an Excel file in the format of "Pobierz dane z programu Excel | Plan studiów"
procedure SPL_ITEMSExportToExcel(IDs : string);
//"Rozplanuj": terms for the hours still to be planned (spl_pkg.propose), the accepted ones are added as classes.
//aViewLecId / aViewRomId - lecturer / room of the main window (default lecturer of an item without lecturer).
//Result: number of added classes.
function  SPL_ITEMSSchedule(aItemId, aViewLecId, aViewRomId : string) : integer;
//2026-11: "Rozplanuj" for the items one after another (in the given order), the settings of the previous item kept
function  SPL_ITEMSScheduleSeq(aItemIds : TStrings; aViewLecId, aViewRomId : string) : integer;
//2026-11: "Rozplanuj" of the items together, in parallel (e.g. laboratories of the subgroups): the window of the first item,
//the others at the same time - their groups and lecturers free, each in another room
function  SPL_ITEMSScheduleTogether(aItemIds : TStrings; aViewLecId, aViewRomId : string) : integer;

implementation

{$R *.dfm}

uses DM, UUtilityParent, UCommon, AutoCreate, UFProgramSettings, UFMain, ComObj, UUtilities, DateUtils, UProgress;

type
  // "Utworz plan na podstawie zajec": okres i grupa - skad i dokad, kopiowanie wykladowcow (form created in code)
  TSplCreateDlg = class(TForm)
  public
    Values  : array[0..3] of TEdit;   // 0 period from, 1 group from, 2 period to, 3 group to
    Ids     : array[0..3] of string;
    WithLec : TCheckBox;
    constructor CreateDlg(AOwner : TComponent);
    procedure setValue(n : integer; id : string);
    procedure ValueClick(Sender : TObject);
    procedure OkClick(Sender : TObject);
  end;

const
  SPL_RES_TAG : array[0..3] of integer = (6, 2, 6, 2);   // period / group (TFBrowseSPL_ITEMS.selectResource)

  SPL_CAPTIONS : array[0..3] of string = ('Okres (sk¹d)', 'Grupa (sk¹d)', 'Okres (dok¹d)', 'Grupa (dok¹d)');

constructor TSplCreateDlg.CreateDlg(AOwner : TComponent);
var n : integer;
    l : TLabel;
    b : TButton;
begin
  inherited CreateNew(AOwner);
  Caption     := 'Utwórz plan na podstawie zajêæ';
  BorderStyle := bsDialog;
  Position    := poScreenCenter;
  ClientWidth := 480;
  ClientHeight:= 230;
  Font.Name   := 'Tahoma';
  for n := 0 to 3 do begin
    l := TLabel.Create(self);
    l.Parent  := self;
    l.Left    := 12;
    l.Top     := 16 + n * 30;
    l.Caption := SPL_CAPTIONS[n];
    Values[n] := TEdit.Create(self);
    with Values[n] do begin
      Parent   := self;
      Left     := 130;
      Top      := 12 + n * 30;
      Width    := 336;
      ReadOnly := true;
      Cursor   := crHandPoint;
      Tag      := n;
      Hint     := 'Kliknij, aby wybraæ z listy';
      ShowHint := true;
      OnClick  := ValueClick;
    end;
    Ids[n] := '';
  end;
  WithLec := TCheckBox.Create(self);
  with WithLec do begin
    Parent  := self;
    Left    := 130;
    Top     := 136;
    Width   := 336;
    Caption := 'Kopiuj do planu równie¿ wyk³adowców';
  end;
  l := TLabel.Create(self);
  l.Parent  := self;
  l.Left    := 12;
  l.Top     := 162;
  l.Caption := 'Dotychczasowy plan grupy (dok¹d) w okresie (dok¹d) zostanie zast¹piony.';
  b := TButton.Create(self);
  with b do begin Parent := self; Left := 290; Top := 192; Width := 85; Caption := 'Utwórz'; Default := true; OnClick := OkClick; end;
  b := TButton.Create(self);
  with b do begin Parent := self; Left := 381; Top := 192; Width := 85; Caption := 'Anuluj'; Cancel := true; ModalResult := mrCancel; end;
end;

// the target follows the source until it is changed (default: period to = period from, group to = group from)
procedure TSplCreateDlg.setValue(n : integer; id : string);
var old : string;
begin
  old    := Ids[n];
  Ids[n] := id;
  Values[n].Text := FBrowseSPL_ITEMS.resourceName(SPL_RES_TAG[n], id);
  if (n < 2) and ((Ids[n + 2] = '') or (Ids[n + 2] = old)) then setValue(n + 2, id);
end;

procedure TSplCreateDlg.ValueClick(Sender : TObject);
var n : integer;
    KeyValue : ShortString;
begin
  n := (Sender as TComponent).Tag;
  KeyValue := Ids[n];
  if FBrowseSPL_ITEMS.selectResource(SPL_RES_TAG[n], KeyValue) then setValue(n, KeyValue);
end;

procedure TSplCreateDlg.OkClick(Sender : TObject);
var n : integer;
begin
  for n := 0 to 3 do
    if Ids[n] = '' then begin
      SError('Uzupe³nij pole: ' + SPL_CAPTIONS[n]);
      exit;
    end;
  ModalResult := mrOK;
end;

const
  // "Dowolna fraza" - searched in all descriptions of the item and its resources
  sql_SPL_SEARCH = '(xxmsz_tools.erasePolishChars(upper(''#''||lec.last_name||''#''||lec.first_name||''#''||lec.title'+
                   '||''#''||gro.abbreviation||''#''||gro.name||''#''||sub.abbreviation||''#''||sub.name'+
                   '||''#''||xfor.abbreviation||''#''||xfor.name||''#''||per.name||''#''||i.desc1||''#'')) like ''%%%s%%'')';

procedure SPL_ITEMSShowModalAsBrowser;
begin
  if not Assigned(FBrowseSPL_ITEMS) then FBrowseSPL_ITEMS := TFBrowseSPL_ITEMS.Create(Application);
  FBrowseSPL_ITEMS.ShowModalAsBrowser('');
end;

function SPL_ITEMSShowModalAsSingleRecord(Action : Integer; var ID : ShortString) : TModalResult;
begin
  if not Assigned(FBrowseSPL_ITEMS) then FBrowseSPL_ITEMS := TFBrowseSPL_ITEMS.Create(Application);
  result := FBrowseSPL_ITEMS.ShowModalAsSingleRecord(Action, ID);
end;

function SPL_ITEMSShowModalAsMultiSelect(var IDs : String; aPerId, aLecId, aGroId : string) : TModalResult;
var perId : string;
begin
  if not Assigned(FBrowseSPL_ITEMS) then FBrowseSPL_ITEMS := TFBrowseSPL_ITEMS.Create(Application);
  perId := '';
  //the main window may show a weekly sub-period - the items belong to the period which contains it
  if Trim(aPerId) <> '' then
    perId := DModule.SingleValue(
      'select nvl(max(decode(per.id, cur.id, per.id)), max(per.id)) from spl_items i, periods per, periods cur'+
      ' where cur.id = '+aPerId+' and per.id = i.per_id and per.date_from <= cur.date_to and per.date_to >= cur.date_from');
  with FBrowseSPL_ITEMS do begin
    FltPer.Text := perId;
    FltLec.Text := Trim(aLecId);
    FltGro.Text := Trim(aGroId);
    FltRom.Text := '';
    FltSub.Text := '';
    FltFor.Text := '';
  end;
  IDs := '';
  result := FBrowseSPL_ITEMS.ShowModalAsMultiSelect(IDs);
end;

{ TFBrowseSPL_ITEMS }

procedure TFBrowseSPL_ITEMS.GetTableName;
begin
  Self.TableName := 'SPL_ITEMS';
end;

function TFBrowseSPL_ITEMS.fltEdit(aTag: integer): TEdit;
begin
  case aTag of
    1: result := FltLec;
    2: result := FltGro;
    3: result := FltRom;
    4: result := FltSub;
    5: result := FltFor;
  else result := FltPer;
  end;
end;

function TFBrowseSPL_ITEMS.fltValue(aTag: integer): TEdit;
begin
  case aTag of
    1: result := FltLecValue;
    2: result := FltGroValue;
    3: result := FltRomValue;
    4: result := FltSubValue;
    5: result := FltForValue;
  else result := FltPerValue;
  end;
end;

function TFBrowseSPL_ITEMS.selectResource(aTag: integer; var aId: ShortString): boolean;
begin
  case aTag of
    1: result := LECTURERSShowModalAsSelect(aId, '', '0=0', '') = mrOK;
    2: result := GROUPSShowModalAsSelect(aId, '', '0=0', '') = mrOK;
    3: result := ROOMSShowModalAsSelect(dmodule.pResCatId0, '', aId, '0=0', '') = mrOK;
    4: result := SUBJECTSShowModalAsSelect(aId, '') = mrOK;
    5: result := FORMSShowModalAsSelect(aId, '') = mrOK;
  else result := PERIODSShowModalAsSelect(aId) = mrOK;
  end;
end;

function TFBrowseSPL_ITEMS.resourceName(aTag: integer; aId: string): string;
begin
  result := '';
  aId := Trim(aId);
  if aId = '' then exit;
  case aTag of
    1: result := DModule.SingleValue('select last_name||'' ''||first_name||'' ''||title from lecturers where id = '+aId);
    2: result := DModule.SingleValue('select abbreviation||'' (''||name||'')'' from groups where id = '+aId);
    3: result := DModule.SingleValue('select name||'' ''||substr(attribs_01,1,55) from rooms where id = '+aId);
    4: result := DModule.SingleValue('select name||'' (''||abbreviation||'')'' from subjects where id = '+aId);
    5: result := DModule.SingleValue('select name||'' (''||abbreviation||'')'' from forms where id = '+aId);
  else result := DModule.SingleValue('select name from periods where id = '+aId);
  end;
end;

procedure TFBrowseSPL_ITEMS.FormShow(Sender: TObject);
begin
  inherited;
  with FProgramSettings do begin
    LFltLec.Caption := profileObjectNameL.Text;
    LFltGro.Caption := profileObjectNameG.Text;
    LFltRom.Caption := dmodule.pResCatName0;
    LFltSub.Caption := profileObjectNameC1.Text;
    LFltFor.Caption := profileObjectNameC2.Text;
    LFltPer.Caption := profileObjectNamePeriod.Text;
    LPER.Caption    := profileObjectNamePeriod.Text;
    LGRO.Caption    := profileObjectNameG.Text;
    LSUB.Caption    := profileObjectNameC1.Text;
    LFOR.Caption    := profileObjectNameC2.Text;
    LLEC.Caption    := profileObjectNameL.Text + ' (opcjonalnie)';
  end;
  embedClearButtons;
end;

// clear buttons inside the fields, at the right edge - like FDetails.embedButtons; visible only when the field
// is filled. The field gets a right margin (EM_SETMARGINS), so the text does not go under the button.
procedure TFBrowseSPL_ITEMS.embedClearButtons;
  const W = 20;
  procedure embed(ed : TEdit; btn : TControl);
  begin
    if btn.Parent <> ed then begin
      btn.Parent  := ed;
      btn.Anchors := [akTop, akRight];
    end;
    btn.Visible := ed.Text <> '';
    btn.SetBounds(ed.ClientWidth - W, 0, W, ed.ClientHeight);
    if ed.HandleAllocated then
      SendMessage(ed.Handle, EM_SETMARGINS, EC_RIGHTMARGIN, MakeLong(0, iif(btn.Visible, W + 2, 0)));
  end;
begin
  if csLoading in ComponentState then exit;
  embed(FltLecValue, BFltLecClear);
  embed(FltGroValue, BFltGroClear);
  embed(FltRomValue, BFltRomClear);
  embed(FltSubValue, BFltSubClear);
  embed(FltForValue, BFltForClear);
  embed(FltPerValue, BFltPerClear);
  embed(LEC_VALUE,   BLECClear);
end;

// ------------------------------------------------------------------------------------------- filters

procedure TFBrowseSPL_ITEMS.BFltSelClick(Sender: TObject);
var KeyValue : ShortString;
    aTag     : integer;
begin
  aTag := (Sender as TComponent).Tag;
  KeyValue := fltEdit(aTag).Text;
  if selectResource(aTag, KeyValue) then fltEdit(aTag).Text := KeyValue;
end;

procedure TFBrowseSPL_ITEMS.BFltClearClick(Sender: TObject);
begin
  fltEdit((Sender as TComponent).Tag).Text := '';
end;

procedure TFBrowseSPL_ITEMS.FltChange(Sender: TObject);
var aTag : integer;
begin
  aTag := (Sender as TComponent).Tag;
  fltValue(aTag).Text := resourceName(aTag, fltEdit(aTag).Text);
  embedClearButtons;
  if Visible then BRefreshClick(nil);
end;

procedure TFBrowseSPL_ITEMS.CompareModeClick(Sender: TObject);
begin
  if Visible then BRefreshClick(nil);
end;

procedure TFBrowseSPL_ITEMS.CustomConditions;
var filter : string;
begin
  inherited;
  filter := '0=0';
  if FltLec.Text <> '' then
    // the lecturer of the item, or (item without lecturer) the lecturer of a linked class
    filter := filter + ' and (i.lec_id = '+FltLec.Text+
                       ' or (i.lec_id is null and exists (select 1 from spl_item_cla c, lec_cla lc where c.item_id = i.id and lc.cla_id = c.cla_id and lc.lec_id = '+FltLec.Text+')))';
  if FltGro.Text <> '' then filter := filter + ' and i.gro_id = '+FltGro.Text;
  if FltRom.Text <> '' then
    // a room of a linked class
    filter := filter + ' and exists (select 1 from spl_item_cla c, rom_cla rc where c.item_id = i.id and rc.cla_id = c.cla_id and rc.rom_id = '+FltRom.Text+')';
  if FltSub.Text <> '' then filter := filter + ' and i.sub_id = '+FltSub.Text;
  if FltFor.Text <> '' then filter := filter + ' and i.for_id = '+FltFor.Text;
  if FltPer.Text <> '' then filter := filter + ' and i.per_id = '+FltPer.Text;
  if CompareMode.ItemIndex = 1 then filter := filter + ' and i.planned_hours > i.scheduled_hours';
  DM.macros.setMacro(Query, 'CUSTOMCONDITIONALS', filter);

  DM.macros.setMacro(Query, 'CONPERMISSIONS',
     '     (lec.id is null or ' + getWhereClause('lecturers','lec') + ')'+
     ' and ' + getWhereClause('groups',  'gro')  +
     ' and ' + getWhereClause('subjects','sub')  +
     ' and ' + getWhereClause('forms',   'xfor') +
     ' and ' + getWhereClause('periods', 'per')
     );
end;

function TFBrowseSPL_ITEMS.getFindCaption: string;
begin
  result := 'Dowolna fraza';
end;

function TFBrowseSPL_ITEMS.getSearchFilter: string;
begin
  result := buildFilter(sql_SPL_SEARCH, ESearch.Text);
end;

// ------------------------------------------------------------------------------------------- recalculation

// Columns A..G as read by UFMassImport (Plan studiów): lecturer, group, subject, form, period, number of classes,
// Integration Id. Objects are written so that the import recognizes them unambiguously: Integration Id of the object,
// otherwise its name (abbreviation) when no other object has it, otherwise its id.
procedure SPL_ITEMSExportToExcel(IDs : string);
const cols = 7;
      header : array[1..cols] of string = ('Wyk³adowca', 'Grupa', 'Przedmiot', 'Forma', 'Okres', 'Liczba zajêæ', 'Integration Id');
var dlg : TSaveDialog;
    all, chunk : TStringList;
    rows : TStringList;   // id=values separated by #9
    t, c, n : integer;
    data, xl, wb, ws : Variant;
    lastRow, v : string;
  // n-th field of a line separated by #9 (empty fields count - unlike ExtractWord)
  function field(n : integer; line : string) : string;
  var k, p : integer;
  begin
    for k := 1 to n - 1 do begin
      p := Pos(#9, line);
      if p = 0 then begin line := ''; break; end;
      Delete(line, 1, p);
    end;
    p := Pos(#9, line);
    if p > 0 then result := Copy(line, 1, p - 1) else result := line;
  end;
  // object -> value recognized by the import (tt_interface matching rules: integration_id, id, abbreviation, name)
  function objExpr(alias, table, nameExpr : string; withAbbreviation : boolean) : string;
  begin
    result :=
      'case when '+alias+'.id is null then null'+
      ' when '+alias+'.integration_id is not null then '+alias+'.integration_id'+
      iif(withAbbreviation,
      ' when '+alias+'.abbreviation is not null and (select count(*) from '+table+' x where trim(upper(x.abbreviation)) = trim(upper('+alias+'.abbreviation))) = 1'+
      '      and (select count(*) from '+table+' x where to_char(x.id) = trim('+alias+'.abbreviation) or trim(upper(x.integration_id)) = trim(upper('+alias+'.abbreviation))) = 0'+
      ' then '+alias+'.abbreviation', '')+
      ' when (select count(*) from '+table+' x where trim(upper('+StringReplace(nameExpr, alias+'.', 'x.', [rfReplaceAll])+')) = trim(upper('+nameExpr+'))) = 1'+
      '      and (select count(*) from '+table+' x where to_char(x.id) = trim('+nameExpr+') or trim(upper(x.integration_id)) = trim(upper('+nameExpr+'))) = 0'+
      iif(withAbbreviation, '      and (select count(*) from '+table+' x where trim(upper(x.abbreviation)) = trim(upper('+nameExpr+'))) = 0', '')+
      ' then trim('+nameExpr+')'+
      ' else to_char('+alias+'.id) end';
  end;
begin
  if IDs = '' then begin SError('Brak pozycji do zapisania'); exit; end;
  dlg := TSaveDialog.Create(nil);
  all := TStringList.Create;
  chunk := TStringList.Create;
  rows := TStringList.Create;
  try
    dlg.Filter     := 'Excel (*.xlsx)|*.xlsx';
    dlg.DefaultExt := 'xlsx';
    dlg.FileName   := 'Plan_studiow.xlsx';
    dlg.Options    := dlg.Options + [ofOverwritePrompt];
    if not dlg.Execute then exit;

    Screen.Cursor := crHourGlass;
    all.CommaText := IDs;
    // at most 500 ids in one query (ORA-01795: at most 1000 expressions in a list)
    t := 0;
    while t < all.Count do begin
      chunk.Clear;
      while (t < all.Count) and (chunk.Count < 500) do begin chunk.Add(all[t]); inc(t); end;
      dmodule.openSQL(
        'select i.id'+
        ', '+objExpr('lec', 'lecturers', 'lec.title||'' ''||lec.first_name||'' ''||lec.last_name', true)+' c1'+
        ', '+objExpr('gro', 'groups',   'gro.name', true)+' c2'+
        ', '+objExpr('sub', 'subjects', 'sub.name', true)+' c3'+
        ', '+objExpr('xfor','forms',    'xfor.name', true)+' c4'+
        ', '+objExpr('per', 'periods',  'per.name', false)+' c5'+
        ', i.planned_hours c6, i.integration_id c7'+
        '  from spl_items i, lecturers lec, groups gro, subjects sub, forms xfor, periods per'+
        ' where lec.id (+) = i.lec_id and gro.id = i.gro_id and sub.id = i.sub_id and xfor.id = i.for_id and per.id = i.per_id'+
        '   and i.id in ('+chunk.CommaText+')');
      with dmodule.QWork do begin
        First;
        while not Eof do begin
          v := '';
          for c := 1 to cols do v := v + FieldByName('c'+intToStr(c)).AsString + iif(c < cols, #9, '');
          rows.Values[FieldByName('id').AsString] := v;
          Next;
        end;
      end;
    end;

    // the order of the list; the whole sheet written at once (cell by cell is very slow)
    data := VarArrayCreate([1, all.Count + 1, 1, cols], varVariant);
    for c := 1 to cols do data[1, c] := header[c];
    n := 1;
    for t := 0 to all.Count - 1 do begin
      v := rows.Values[all[t]];
      if v = '' then continue;
      inc(n);
      for c := 1 to cols do
        if c = 6 then data[n, c] := StrToFloatDef(field(c, v), 0)
                 else data[n, c] := field(c, v);
    end;
    lastRow := intToStr(all.Count + 1);

    xl := CreateOleObject('Excel.Application');
    try
      xl.DisplayAlerts := false;
      wb := xl.Workbooks.Add;
      ws := wb.Worksheets[1];
      ws.Name := 'Plan studiów';
      ws.Range['A1', 'E' + lastRow].NumberFormat := '@';   // text: names such as "03" stay text
      ws.Range['G1', 'G' + lastRow].NumberFormat := '@';
      ws.Range['A1', 'G' + lastRow].Value := data;
      ws.Range['A1', 'G1'].Font.Bold := true;
      ws.Range['A1', 'G' + lastRow].Columns.AutoFit;
      if FileExists(dlg.FileName) then DeleteFile(dlg.FileName);
      wb.SaveAs(dlg.FileName, 51); // xlOpenXMLWorkbook
      wb.Close(false);
    finally
      ws := Unassigned;
      wb := Unassigned;
      xl.Quit;
      xl := Unassigned;
    end;
    Screen.Cursor := crDefault;
    Info('Zapisano pozycji planu studiów: ' + intToStr(n - 1) + cr + dlg.FileName + cr + cr +
         'Plik mo¿na wczytaæ: Plik | Pobierz dane z programu Excel | Plan studiów (albo przycisk Import).');
  finally
    Screen.Cursor := crDefault;
    dlg.Free;
    all.Free;
    chunk.Free;
    rows.Free;
  end;
end;

// ------------------------------------------------------------------------------------------------ "Rozplanuj"
//2026-11: lecturer optional ("Bez wyk³adowcy", or lecturers who taught the subject / with the subject in the keywords),
//rooms likewise, days of the week (the days hidden in the period - unchecked, disabled), position in the day and in the
//semester, lectures before the class (not a lecture), max hours per day / per week. The terms: spl_pkg.propose.
type
  TSplScheduleDlg = class(TForm)
  public
    ItemId, GroId, SubId, ForId, LecId, RomId : string;
    ItemHasLec : boolean;
    LInfo, LStatus, LLecSrc, LRomSrc, LPct, LPct2 : TLabel;
    LecEdit, RomEdit, MaxDay, MaxWeek, Pct, GroMaxDay, LecMaxDay, MinGap : TEdit;
    BNoLec : TButton;
    LecSrc, RomSrc, DayPos, Spread : TComboBox;
    Days : array[1..7] of TCheckBox;
    CapCheck : TCheckBox;   // capacity of rooms (spl_pkg.propose pCheckCap)
    LecWeek : TCheckBox;    // after the first lecture of the week (pLecWeek)
    MaxGap : TEdit;         // max days from the nearest meeting (pMaxGapDays)
    BreakCheck : TCheckBox; // lunch break of the group (pBreakFrom, pBreakTo)
    BreakFrom, BreakTo : TComboBox;
    PlanPer : TComboBox;    // the weeks of this period (pPlanPerId), Objects - id
    HFrom, HTo, Block : TComboBox;
    List : TListView;
    BAdd, BClose, BSkip : TButton;
    Added : integer;
    GroName : string;          // the group of the item (column "Grupa")
    Together : string;         // items planned in parallel (spl_pkg.propose pTogether), comma separated
    ExtraInfo : TStringList;   // the items in parallel: 'id=sub;for;gro;group name'
    LastRes : string;          // the last result of spl_pkg.propose ("Porównaj warianty")
    LecDay : TComboBox;        // the day of a lecture (pLecDay)
    LLecDay : TLabel;
    FreeDay : TCheckBox;       // a day without classes of the group in the week (pFreeDay)
    SameHour, LecSame, OneBuilding, RomBalance : TCheckBox;   // pSameHour, pLecSame, pOneBuilding, pRomBalance
    AdjItem, AdjMode : TComboBox;   // pAdjItem (Objects - id, 0 - none), pAdjMode
    GroSpan : TEdit;           // pGroSpan
    Desc1, Desc2 : TEdit;      // CLASSES.DESC1 (info for the planners), DESC2 (info for the students) of the added classes
    Names : TStringList;   // 'L<id>' / 'R<id>' = name (the list of terms)
    constructor CreateDlg(AOwner : TComponent);
    destructor Destroy; override;
    procedure LecClick(Sender : TObject);
    procedure NoLecClick(Sender : TObject);
    procedure RomClick(Sender : TObject);
    procedure RomClearClick(Sender : TObject);
    procedure ParamChange(Sender : TObject);
    procedure ProposeClick(Sender : TObject);
    procedure VariantsClick(Sender : TObject);
    procedure AddClick(Sender : TObject);
    procedure ClearList;
    procedure UpdateSources;
    function  resName(kind : char; id : string) : string;
    procedure SaveSettings(sl : TStrings);
    procedure ApplySettings(sl : TStrings);
  end;

// "Roz³o¿enie w semestrze": spl_pkg.propose pMode and pSemPos
const spreadModes : array[0..5] of string = ('EVEN', 'EVEN', 'EVEN', 'FIRST', 'FIRST', 'BEST');
      spreadPos   : array[0..5] of string = ('ANY', 'START', 'END', 'START', 'END', 'ANY');

//the window: "Kto i gdzie" (lecturer, room), "Kiedy" (days, hours, spread over the semester, position in the day),
//"Ograniczenia" (max hours, lectures before), the terms
constructor TSplScheduleDlg.CreateDlg(AOwner : TComponent);
  function group(y, h : integer; txt : string) : TGroupBox;
  begin
    result := TGroupBox.Create(self);
    result.Parent := self; result.SetBounds(12, y, 656, h); result.Caption := txt;
    result.Anchors := [akLeft, akTop, akRight];
  end;
  function lbl(p : TWinControl; x, y : integer; txt : string) : TLabel;
  begin
    result := TLabel.Create(self);
    result.Parent := p; result.Left := x; result.Top := y; result.Caption := txt;
  end;
  function combo(p : TWinControl; x, y, w : integer) : TComboBox;
  begin
    result := TComboBox.Create(self);
    result.Parent := p; result.Style := csDropDownList; result.SetBounds(x, y, w, 21); result.DropDownCount := 16;
    result.OnChange := ParamChange;
  end;
  function edit(p : TWinControl; x, y, w : integer) : TEdit;
  begin
    result := TEdit.Create(self);
    result.Parent := p; result.SetBounds(x, y, w, 21); result.OnChange := ParamChange;
  end;
var b : TButton;
    g : TGroupBox;
    t : integer;
const dayNames : array[1..7] of string = ('pon.', 'wt.', 'œr.', 'czw.', 'pt.', 'sob.', 'niedz.');
      dayHints : array[1..7] of string = ('Poniedzia³ek', 'Wtorek', 'Œroda', 'Czwartek', 'Pi¹tek', 'Sobota', 'Niedziela');
begin
  inherited CreateNew(AOwner);
  Names := TStringList.Create;
  ExtraInfo := TStringList.Create;
  Caption      := 'Rozplanuj';
  BorderStyle  := bsSizeable;
  Position     := poScreenCenter;
  ClientWidth  := 1000;
  ClientHeight := 808;
  Font.Name    := 'Tahoma';
  ShowHint     := true;
  Constraints.MinWidth  := 960;
  Constraints.MinHeight := 688;

  LInfo := lbl(self, 12, 8, '');
  LInfo.Font.Style := [fsBold];
  LInfo.AutoSize := false; LInfo.Width := 976; LInfo.Height := 30; LInfo.WordWrap := true;
  LInfo.Anchors := [akLeft, akTop, akRight];

  // ---- who and where
  g := group(40, 150, 'Kto i gdzie');
  lbl(g, 10, 22, 'Wyk³adowca');
  LecEdit := TEdit.Create(self);
  with LecEdit do begin Parent := g; SetBounds(138, 18, 380, 21); ReadOnly := true; Cursor := crHandPoint; Hint := 'Kliknij, aby wybraæ z listy'; OnClick := LecClick; end;
  BNoLec := TButton.Create(self);
  with BNoLec do begin Parent := g; SetBounds(524, 18, 120, 21); Caption := 'Bez wyk³adowcy'; Hint := 'Zajêcia bez wyk³adowcy albo wyk³adowca dobrany automatycznie'; OnClick := NoLecClick; end;
  LLecSrc := lbl(g, 10, 47, 'Dobierz wyk³adowcê');
  LecSrc := combo(g, 138, 43, 506);
  LecSrc.Items.Add('Nie - zajêcia bez wyk³adowcy');
  LecSrc.Items.Add('Tak - spoœród wyk³adowców, którzy prowadzili ten przedmiot');
  LecSrc.Items.Add('Tak - spoœród wyk³adowców, którzy mog¹ prowadziæ ten przedmiot (s³owa kluczowe)');
  LecSrc.ItemIndex := 0;
  LecSrc.Hint := 'Wszystkie terminy z jednym wyk³adowc¹ - pierwszym, który ma wolne terminy na wszystkie godziny';
  lbl(g, 10, 76, 'Sala');
  RomEdit := TEdit.Create(self);
  with RomEdit do begin Parent := g; SetBounds(138, 72, 380, 21); ReadOnly := true; Cursor := crHandPoint; Hint := 'Kliknij, aby wybraæ z listy'; OnClick := RomClick; end;
  b := TButton.Create(self);
  with b do begin Parent := g; SetBounds(524, 72, 120, 21); Caption := 'Bez sali'; Hint := 'Zajêcia bez sali albo sala dobrana automatycznie'; OnClick := RomClearClick; end;
  LRomSrc := lbl(g, 10, 101, 'Dobierz salê');
  RomSrc := combo(g, 138, 97, 506);
  RomSrc.Items.Add('Nie - zajêcia bez sali');
  RomSrc.Items.Add('Tak - spoœród sal, w których odbywa³ siê ten przedmiot');
  RomSrc.Items.Add('Tak - spoœród sal, które maj¹ ten przedmiot w s³owach kluczowych');
  RomSrc.Items.Add('Tak - spoœród sal, które maj¹ formê zajêæ w s³owach kluczowych (np. Laboratorium)');
  RomSrc.Items.Add('Tak - spoœród sal, w których grupa ma najwiêcej zajêæ w okresie');
  RomSrc.ItemIndex := 1;
  RomSrc.Hint := 'Dla ka¿dego terminu pierwsza wolna sala z listy';
  CapCheck := TCheckBox.Create(self);
  with CapCheck do begin
    Parent := g; SetBounds(138, 124, 506, 17); Checked := true; OnClick := ParamChange;
    Caption := 'Sprawdzaj pojemnoœæ sal (liczba miejsc sali co najmniej taka jak liczba osób w grupie)';
    Hint := 'Sale za ma³e dla grupy s¹ pomijane; z pasuj¹cych najpierw najmniejsza. Sala bez liczby miejsc - bez ograniczenia';
  end;

  // ---- when
  g := group(196, 160, 'Kiedy');
  lbl(g, 10, 22, 'Dni tygodnia');
  for t := 1 to 7 do begin
    Days[t] := TCheckBox.Create(self);
    with Days[t] do begin Parent := g; SetBounds(138 + (t - 1) * 62, 21, 60, 17); Caption := dayNames[t]; Hint := dayHints[t]; Checked := true; OnClick := ParamChange; end;
  end;
  lbl(g, 10, 50, 'Godziny od');
  HFrom := combo(g, 138, 50 - 4, 150);
  lbl(g, 296, 50, 'do');
  HTo := combo(g, 316, 50 - 4, 150);
  lbl(g, 482, 50, 'Godzin pod rz¹d');
  Block := combo(g, 584, 50 - 4, 60);
  for t := 1 to 4 do Block.Items.Add(intToStr(t));
  Block.ItemIndex := 1;
  Block.Hint := 'Liczba wierszy siatki jednego spotkania (zwykle 2 godziny lekcyjne)';
  lbl(g, 10, 78, 'Roz³o¿enie w semestrze');
  Spread := combo(g, 138, 78 - 4, 506);
  Spread.Items.Add('Równomiernie - ten sam dzieñ i godzina co tydzieñ, w ca³ym semestrze');
  Spread.Items.Add('Od pocz¹tku semestru - ten sam dzieñ i godzina co tydzieñ');
  Spread.Items.Add('Na koñcu semestru - ten sam dzieñ i godzina co tydzieñ');
  Spread.Items.Add('Jak najwczeœniej - pierwsze wolne terminy');
  Spread.Items.Add('Jak najpóŸniej - ostatnie wolne terminy');
  Spread.Items.Add('Najlepsze terminy w ca³ym semestrze - najmniej okienek, preferowane godziny');
  Spread.ItemIndex := 5;   // 2026-11: the best terms by default - the fewest gaps and single classes in a day (tests)
  Spread.Hint := 'Ten sam dzieñ i godzina: gdy jeden dzieñ tygodnia nie wystarcza, tak¿e kolejne dni tygodnia';
  lbl(g, 10, 106, 'Po³o¿enie w dniu');
  DayPos := combo(g, 138, 106 - 4, 506);
  DayPos.Items.Add('W dowolnym miejscu');
  DayPos.Items.Add('Zawsze na pocz¹tku - pierwsze zajêcia grupy w tym dniu');
  DayPos.Items.Add('Zawsze na koñcu - ostatnie zajêcia grupy w tym dniu');
  DayPos.ItemIndex := 0;
  lbl(g, 10, 134, 'Tygodnie z okresu');
  PlanPer := combo(g, 138, 130, 506);
  PlanPer.Hint := 'Planowanie tylko w tygodniach widocznych w wybranym okresie (np. 2025Z_parzyste - tygodnie ukryte w nim s¹ pomijane), '+
                  'tak¿e jego dni tygodnia i dni wolne. Daty - wspólne z okresem pozycji';

  // ---- limits
  g := group(362, 188, 'Ograniczenia (puste pole - bez ograniczenia)');
  lbl(g, 10, 22, 'Maks. godzin pozycji dziennie');
  MaxDay := edit(g, 176, 18, 40);
  MaxDay.Hint := 'Liczone razem z zajêciami tej pozycji, które ju¿ s¹ w rozk³adzie';
  lbl(g, 232, 22, 'tygodniowo');
  MaxWeek := edit(g, 300, 18, 40);
  MaxWeek.Hint := MaxDay.Hint;
  lbl(g, 10, 50, 'Maks. godzin grupy dziennie');
  GroMaxDay := edit(g, 176, 46, 40);
  GroMaxDay.Hint := 'Wszystkie zajêcia grupy w danym dniu (wszystkie przedmioty) razem z proponowanym spotkaniem';
  lbl(g, 232, 50, 'wyk³adowcy dziennie');
  LecMaxDay := edit(g, 350, 46, 40);
  LecMaxDay.Hint := 'Wszystkie zajêcia wyk³adowcy w danym dniu (wszystkie przedmioty) razem z proponowanym spotkaniem';
  lbl(g, 10, 78, 'Odstêp miêdzy spotkaniami: min.');
  MinGap := edit(g, 176, 74, 40);
  MinGap.Hint := 'Np. 2 - nie w kolejnych dniach. Liczone tak¿e do zajêæ tej pozycji, które ju¿ s¹ w rozk³adzie. Puste - inny dzieñ';
  lbl(g, 232, 78, 'maks.');
  MaxGap := edit(g, 270, 74, 40);
  MaxGap.Hint := 'Np. 14 - najwy¿ej 14 dni od najbli¿szego spotkania tej pozycji (¿eby przedmiot nie mia³ d³ugich przerw)';
  lbl(g, 316, 78, 'dni');
  LPct := lbl(g, 10, 106, 'Wyk³ady przed zajêciami');
  Pct := edit(g, 176, 102, 40);
  Pct.Hint := 'Zajêcia mog¹ siê odbyæ dopiero, gdy wczeœniej odby³o siê tyle procent godzin wyk³adów tego przedmiotu dla grupy';
  LPct2 := lbl(g, 222, 106, '% godzin wyk³adów');
  LecWeek := TCheckBox.Create(self);
  with LecWeek do begin
    Parent := g; SetBounds(330, 105, 314, 17); Checked := false; OnClick := ParamChange;
    Caption := 'W tygodniu z wyk³adem - dopiero po wyk³adzie';
    Hint := 'W tygodniu, w którym jest wyk³ad tego przedmiotu dla grupy, zajêcia mog¹ siê odbyæ dopiero po pierwszym wyk³adzie tego tygodnia';
  end;
  BreakCheck := TCheckBox.Create(self);
  with BreakCheck do begin
    Parent := g; SetBounds(10, 133, 260, 17); Checked := false; OnClick := ParamChange;
    Caption := 'Przerwa obiadowa grupy - wolna godzina od';
    Hint := 'W ka¿dym dniu grupa musi mieæ co najmniej jedn¹ woln¹ godzinê w tym przedziale (wiersze ukryte w okresie siê nie licz¹)';
  end;
  BreakFrom := combo(g, 272, 130, 160);
  lbl(g, 440, 134, 'do');
  BreakTo := combo(g, 462, 130, 182);
  LLecDay := lbl(g, 10, 162, 'Dzieñ wyk³adu');
  LecDay := combo(g, 176, 158, 180);
  LecDay.Items.Add('Bez znaczenia');
  LecDay.Items.Add('Tylko w dniu wyk³adu');
  LecDay.Items.Add('Nie w dniu wyk³adu');
  LecDay.ItemIndex := 0;
  LecDay.Hint := 'Dzieñ, w którym jest wyk³ad tego przedmiotu dla grupy (przedmiot bez wyk³adów - bez warunku)';
  FreeDay := TCheckBox.Create(self);
  with FreeDay do begin
    Parent := g; SetBounds(372, 161, 272, 17); Checked := false; OnClick := ParamChange;
    Caption := 'Grupa ma co najmniej 1 dzieñ wolny w tygodniu';
    Hint := 'Nie zajmuj grupie ostatniego dnia bez zajêæ w tygodniu (dni widoczne w okresie)';
  end;

  // ---- more (the right column)
  g := TGroupBox.Create(self);
  g.Parent := self; g.SetBounds(680, 40, 308, 510); g.Caption := 'Dodatkowe';
  SameHour := TCheckBox.Create(self);
  with SameHour do begin
    Parent := g; SetBounds(10, 22, 290, 17); OnClick := ParamChange;
    Caption := 'Ta sama godzina we wszystkie dni tygodnia';
    Hint := 'Gdy jeden dzieñ tygodnia nie wystarcza (np. poniedzia³ki i czwartki) - w kolejne dni ta sama godzina';
  end;
  LecSame := TCheckBox.Create(self);
  with LecSame do begin
    Parent := g; SetBounds(10, 46, 290, 30); Checked := true; OnClick := ParamChange; WordWrap := true;
    Caption := 'Dobieraj¹c wyk³adowcê - najpierw prowadz¹cy ten przedmiot w innych grupach';
    Hint := 'Wyk³adowca, który prowadzi ten przedmiot (tê formê zajêæ) w tym okresie w innych grupach, jest wybierany w pierwszej kolejnoœci';
  end;
  lbl(g, 10, 88, 'Obok zajêæ pozycji');
  AdjItem := combo(g, 10, 104, 290);
  AdjItem.Items.AddObject('(nie)', TObject(0));
  AdjItem.ItemIndex := 0;
  AdjItem.Hint := 'Zajêcia bezpoœrednio po / przed zajêciami innej pozycji planu tej grupy lub tego przedmiotu (np. æwiczenia zaraz po wyk³adzie), najpierw w tej samej sali';
  AdjMode := combo(g, 10, 130, 290);
  AdjMode.Items.Add('Bezpoœrednio po');
  AdjMode.Items.Add('Bezpoœrednio przed');
  AdjMode.Items.Add('Bezpoœrednio przed albo po');
  AdjMode.ItemIndex := 0;
  lbl(g, 10, 166, 'Maks. rozpiêtoœæ dnia grupy');
  GroSpan := edit(g, 170, 162, 40);
  GroSpan.Hint := 'Od pocz¹tku pierwszych do koñca ostatnich zajêæ grupy w dniu (razem z proponowanym spotkaniem), w godzinach. Puste - bez ograniczenia';
  lbl(g, 216, 166, 'godz.');
  OneBuilding := TCheckBox.Create(self);
  with OneBuilding do begin
    Parent := g; SetBounds(10, 192, 290, 30); OnClick := ParamChange; WordWrap := true;
    Caption := 'Bez zmiany budynku bezpoœrednio przed i po zajêciach';
    Hint := 'Zajêcia grupy i wyk³adowcy bezpoœrednio przed i po - w tym samym budynku (pole Lokalizacja sali: tekst w nawiasie, np. "(Budynek A)", albo wspó³rzêdne)';
  end;
  RomBalance := TCheckBox.Create(self);
  with RomBalance do begin
    Parent := g; SetBounds(10, 228, 290, 17); OnClick := ParamChange;
    Caption := 'Równomiernie obci¹¿aj sale';
    Hint := 'Dobieraj¹c salê - najpierw najmniej zajête w okresie (po pojemnoœci)';
  end;
  // descriptions of the added classes (the names from the settings of the program, like the window of a class)
  lbl(g, 10, 266, NVL(FProgramSettings.getClassDescPlural(1), 'Info dla planistów'));
  Desc1 := edit(g, 10, 282, 290);
  Desc1.OnChange := nil;   // the terms do not depend on it
  Desc1.MaxLength := 200;
  Desc1.Hint := 'Wpisywane do wszystkich dodawanych zajêæ';
  lbl(g, 10, 312, NVL(FProgramSettings.getClassDescPlural(2), 'Info dla studentów'));
  Desc2 := edit(g, 10, 328, 290);
  Desc2.OnChange := nil;
  Desc2.MaxLength := 200;
  Desc2.Hint := Desc1.Hint;

  b := TButton.Create(self);
  with b do begin Parent := self; SetBounds(12, 560, 160, 25); Caption := 'Zaproponuj terminy'; Default := true; OnClick := ProposeClick; end;
  b := TButton.Create(self);
  with b do begin
    Parent := self; SetBounds(12, 588, 160, 25); Caption := 'Porównaj warianty...'; OnClick := VariantsClick;
    Hint := 'Zaproponuj terminy kilkoma sposobami roz³o¿enia i wybierz najlepszy (koszt: okienka, nowe dni, preferencje)';
  end;

  LStatus := lbl(self, 184, 558, '');
  LStatus.AutoSize := false; LStatus.Width := 804; LStatus.Height := 56; LStatus.WordWrap := true; LStatus.Anchors := [akLeft, akTop, akRight];

  List := TListView.Create(self);
  with List do begin
    Parent := self; SetBounds(12, 620, 976, 140);
    Anchors := [akLeft, akTop, akRight, akBottom];
    ViewStyle := vsReport; RowSelect := true; ReadOnly := true; Checkboxes := true; HideSelection := false;
    with Columns.Add do begin Caption := 'Data';       Width := 76;  end;
    with Columns.Add do begin Caption := 'Dzieñ';      Width := 74;  end;
    with Columns.Add do begin Caption := 'Godzina';    Width := 150; end;
    with Columns.Add do begin Caption := 'Godzin';     Width := 44;  Alignment := taRightJustify; end;
    with Columns.Add do begin Caption := 'Spotkanie';  Width := 56;  Alignment := taRightJustify; end;
    with Columns.Add do begin Caption := 'Wyk³adowca'; Width := 200; end;
    with Columns.Add do begin Caption := 'Sala';       Width := 150; end;
    with Columns.Add do begin Caption := 'Grupa';      Width := 120; end;
  end;

  BAdd := TButton.Create(self);
  with BAdd do begin Parent := self; SetBounds(712, 772, 180, 25); Caption := 'Dodaj zaznaczone zajêcia'; Enabled := false; OnClick := AddClick; Anchors := [akRight, akBottom]; end;
  BClose := TButton.Create(self);
  with BClose do begin Parent := self; SetBounds(900, 772, 88, 25); Caption := 'Zamknij'; Cancel := true; ModalResult := mrCancel; Anchors := [akRight, akBottom]; end;
  // "Rozplanuj" of the checked items one after another: the next item without adding the terms of this one
  BSkip := TButton.Create(self);
  with BSkip do begin Parent := self; SetBounds(616, 772, 88, 25); Caption := 'Pomiñ'; Hint := 'PrzejdŸ do nastêpnej pozycji bez dodawania zajêæ'; ModalResult := mrIgnore; Visible := false; Anchors := [akRight, akBottom]; end;
end;

// the settings of the window for the next item ("Rozplanuj" of the checked items)
procedure TSplScheduleDlg.SaveSettings(sl : TStrings);
var t : integer;
    d : string;
  function hourNo(c : TComboBox) : string;
  begin
    if c.ItemIndex < 0 then result := '' else result := intToStr(integer(c.Items.Objects[c.ItemIndex]));
  end;
begin
  sl.Clear;
  d := '';
  for t := 1 to 7 do d := d + iif(not Days[t].Enabled, '?', iif(Days[t].Checked, '+', '-'));   // ? - hidden in the period
  sl.Values['Spread']  := intToStr(Spread.ItemIndex);
  sl.Values['Days']    := d;
  sl.Values['HFrom']   := hourNo(HFrom);
  sl.Values['HTo']     := hourNo(HTo);
  sl.Values['Block']   := intToStr(Block.ItemIndex);
  sl.Values['MaxDay']  := MaxDay.Text;
  sl.Values['MaxWeek'] := MaxWeek.Text;
  sl.Values['Pct']     := Pct.Text;
  sl.Values['GroMaxDay'] := GroMaxDay.Text;
  sl.Values['LecMaxDay'] := LecMaxDay.Text;
  sl.Values['MinGap']    := MinGap.Text;
  sl.Values['LecWeek']   := iif(LecWeek.Checked, 'Y', 'N');
  sl.Values['MaxGap']    := MaxGap.Text;
  sl.Values['LecDay']    := intToStr(LecDay.ItemIndex);
  sl.Values['FreeDay']   := iif(FreeDay.Checked, 'Y', 'N');
  sl.Values['SameHour']  := iif(SameHour.Checked, 'Y', 'N');
  sl.Values['LecSame']   := iif(LecSame.Checked, 'Y', 'N');
  sl.Values['OneBuilding'] := iif(OneBuilding.Checked, 'Y', 'N');
  sl.Values['RomBalance']  := iif(RomBalance.Checked, 'Y', 'N');
  sl.Values['GroSpan']   := GroSpan.Text;
  sl.Values['AdjMode']   := intToStr(AdjMode.ItemIndex);
  sl.Values['Break']     := iif(BreakCheck.Checked, 'Y', 'N');
  sl.Values['BreakFrom'] := hourNo(BreakFrom);
  sl.Values['BreakTo']   := hourNo(BreakTo);
  if PlanPer.ItemIndex >= 0 then sl.Values['PlanPer'] := PlanPer.Items[PlanPer.ItemIndex];   // by the name (other items - other periods)
  sl.Values['DayPos']  := intToStr(DayPos.ItemIndex);
  sl.Values['LecSrc']  := intToStr(LecSrc.ItemIndex);
  sl.Values['RomSrc']  := intToStr(RomSrc.ItemIndex);
  sl.Values['Cap']     := iif(CapCheck.Checked, 'Y', 'N');
  sl.Values['RomId']   := 'R' + RomId;
  if not ItemHasLec then sl.Values['LecId'] := 'L' + LecId;   // the lecturer chosen for an item without lecturer
end;

procedure TSplScheduleDlg.ApplySettings(sl : TStrings);
var t : integer;
    d : string;
  procedure setHour(c : TComboBox; no : string);
  var k : integer;
  begin
    for k := 0 to c.Items.Count - 1 do
      if intToStr(integer(c.Items.Objects[k])) = no then begin c.ItemIndex := k; exit; end;
  end;
  procedure setIndex(c : TComboBox; v : string);
  begin
    if (StrToIntDef(v, -1) >= 0) and (StrToIntDef(v, -1) < c.Items.Count) then c.ItemIndex := StrToInt(v);
  end;
begin
  if (sl = nil) or (sl.Count = 0) then exit;
  d := sl.Values['Days'];
  for t := 1 to 7 do
    if Days[t].Enabled and (Length(d) = 7) and (d[t] <> '?') then Days[t].Checked := d[t] = '+';   // the days hidden in the period stay off
  setHour(HFrom, sl.Values['HFrom']);
  setHour(HTo,   sl.Values['HTo']);
  setIndex(Spread, sl.Values['Spread']);
  setIndex(Block,  sl.Values['Block']);
  setIndex(DayPos, sl.Values['DayPos']);
  setIndex(LecSrc, sl.Values['LecSrc']);
  setIndex(RomSrc, sl.Values['RomSrc']);
  if sl.Values['Cap'] <> '' then CapCheck.Checked := sl.Values['Cap'] = 'Y';
  MaxDay.Text  := sl.Values['MaxDay'];
  MaxWeek.Text := sl.Values['MaxWeek'];
  Pct.Text     := sl.Values['Pct'];
  GroMaxDay.Text := sl.Values['GroMaxDay'];
  LecMaxDay.Text := sl.Values['LecMaxDay'];
  MinGap.Text    := sl.Values['MinGap'];
  if sl.Values['LecWeek'] <> '' then LecWeek.Checked := sl.Values['LecWeek'] = 'Y';
  MaxGap.Text := sl.Values['MaxGap'];
  setIndex(LecDay, sl.Values['LecDay']);
  if sl.Values['FreeDay'] <> '' then FreeDay.Checked := sl.Values['FreeDay'] = 'Y';
  if sl.Values['SameHour'] <> '' then SameHour.Checked := sl.Values['SameHour'] = 'Y';
  if sl.Values['LecSame'] <> '' then LecSame.Checked := sl.Values['LecSame'] = 'Y';
  if sl.Values['OneBuilding'] <> '' then OneBuilding.Checked := sl.Values['OneBuilding'] = 'Y';
  if sl.Values['RomBalance'] <> '' then RomBalance.Checked := sl.Values['RomBalance'] = 'Y';
  GroSpan.Text := sl.Values['GroSpan'];
  setIndex(AdjMode, sl.Values['AdjMode']);   // AdjItem - other items for every item, not kept
  if sl.Values['Break'] <> '' then BreakCheck.Checked := sl.Values['Break'] = 'Y';
  setHour(BreakFrom, sl.Values['BreakFrom']);
  setHour(BreakTo,   sl.Values['BreakTo']);
  if (sl.Values['PlanPer'] <> '') and (PlanPer.Items.IndexOf(sl.Values['PlanPer']) >= 0) then
    PlanPer.ItemIndex := PlanPer.Items.IndexOf(sl.Values['PlanPer']);
  if sl.Values['RomId'] <> '' then begin
    RomId := Copy(sl.Values['RomId'], 2, 50);
    RomEdit.Text := resName('R', RomId);
  end;
  if (not ItemHasLec) and (sl.Values['LecId'] <> '') then begin
    LecId := Copy(sl.Values['LecId'], 2, 50);
    LecEdit.Text := resName('L', LecId);
  end;
  UpdateSources;
  ClearList;
end;

destructor TSplScheduleDlg.Destroy;
begin
  Names.Free;
  ExtraInfo.Free;
  inherited;
end;

function TSplScheduleDlg.resName(kind : char; id : string) : string;
begin
  result := '';
  if id = '' then exit;
  if Names.IndexOfName(kind + id) >= 0 then begin result := Names.Values[kind + id]; exit; end;
  if kind = 'L' then result := FBrowseSPL_ITEMS.resourceName(1, id)
                else result := FBrowseSPL_ITEMS.resourceName(3, id);
  Names.Values[kind + id] := result;
end;

procedure TSplScheduleDlg.ClearList;
begin
  if not Assigned(List) then exit;
  List.Items.Clear;
  BAdd.Enabled := false;
  LStatus.Caption := '';
end;

// "Dobierz wyk³adowcê / salê" only when there is no lecturer / room
procedure TSplScheduleDlg.UpdateSources;
begin
  LLecSrc.Visible := (not ItemHasLec) and (LecId = '');
  LecSrc.Visible  := LLecSrc.Visible;
  BNoLec.Visible  := not ItemHasLec;
  LRomSrc.Visible := RomId = '';
  RomSrc.Visible  := LRomSrc.Visible;
end;

procedure TSplScheduleDlg.ParamChange(Sender : TObject);
begin
  ClearList;
end;

procedure TSplScheduleDlg.LecClick(Sender : TObject);
var KeyValue : ShortString;
begin
  if ItemHasLec then exit;   // the lecturer of the item
  KeyValue := LecId;
  if LECTURERSShowModalAsSelect(KeyValue, '', '0=0', '') = mrOK then begin
    LecId := KeyValue;
    LecEdit.Text := resName('L', LecId);
    UpdateSources;
    ClearList;
  end;
end;

procedure TSplScheduleDlg.NoLecClick(Sender : TObject);
begin
  LecId := '';
  LecEdit.Text := '';
  UpdateSources;
  ClearList;
end;

procedure TSplScheduleDlg.RomClick(Sender : TObject);
var KeyValue : ShortString;
begin
  KeyValue := RomId;
  if ROOMSShowModalAsSelect(dmodule.pResCatId0, '', KeyValue, '0=0', '') = mrOK then begin
    RomId := KeyValue;
    RomEdit.Text := resName('R', RomId);
    UpdateSources;
    ClearList;
  end;
end;

procedure TSplScheduleDlg.RomClearClick(Sender : TObject);
begin
  RomId := '';
  RomEdit.Text := '';
  UpdateSources;
  ClearList;
end;

// n-th field of s separated with ';' (empty fields count, unlike ExtractWord)
function splField(s : string; n : integer) : string;
var p : integer;
begin
  while n > 1 do begin
    p := Pos(';', s);
    if p = 0 then begin result := ''; exit; end;
    Delete(s, 1, p);
    dec(n);
  end;
  p := Pos(';', s);
  if p = 0 then result := s else result := Copy(s, 1, p - 1);
end;

//spl_pkg.propose: 'OK|PART|DONE|ERR;<hours to plan>;<not covered>;<note>' + '|yyyy-mm-dd;hour;hours;meeting;lecturer;room' ...
procedure TSplScheduleDlg.ProposeClick(Sender : TObject);
const dayNames : array[1..7] of string = ('poniedzia³ek', 'wtorek', 'œroda', 'czwartek', 'pi¹tek', 'sobota', 'niedziela');
      srcModes : array[0..2] of string = ('null', '''HIST''', '''KEYW''');
      romModes : array[0..4] of string = ('null', '''HIST''', '''KEYW''', '''FORM''', '''GROUP''');
      adjModes : array[0..2] of string = ('''AFTER''', '''BEFORE''', '''ANY''');
      lecDayModes : array[0..2] of string = ('null', '''SAME''', '''OTHER''');
      dayModes : array[0..2] of string = ('''ANY''', '''START''', '''END''');
var res, head, e, status, sDays, sMaxDay, sMaxWeek, sPct, note, sGroMax, sLecMax, sMinGap, sMaxGap, sBreak, sGroSpan : string;
    t, n : integer;
    d : TDateTime;
    item : TListItem;
    terms, meetNo : TStringList;   // the terms sorted by date and row; the meeting of spl_pkg.propose -> its number by date
  function hourNo(c : TComboBox) : string;
  begin
    if c.ItemIndex < 0 then result := 'null' else result := intToStr(integer(c.Items.Objects[c.ItemIndex]));
  end;
  function hourLabel(no : integer) : string;
  var k : integer;
  begin
    result := intToStr(no);
    for k := 0 to HFrom.Items.Count - 1 do
      if integer(HFrom.Items.Objects[k]) = no then begin result := HFrom.Items[k]; exit; end;
  end;
  // a number field: '' - null; otherwise a number > 0 in the SQL format
  function numberParam(ed : TEdit; caption : string; var value : string) : boolean;
  var v : extended;
  begin
    result := true;
    value := 'null';
    if (not ed.Visible) or (Trim(ed.Text) = '') then exit;
    v := StrToFloatDef(StringReplace(StringReplace(Trim(ed.Text), '.', DecimalSeparator, []), ',', DecimalSeparator, []), -1);
    if v <= 0 then begin
      SError('Pole "' + caption + '": wpisz liczbê wiêksz¹ od zera albo zostaw puste');
      ed.SetFocus;
      result := false;
      exit;
    end;
    value := StringReplace(FloatToStr(v), DecimalSeparator, '.', []);
  end;
begin
  ClearList;
  LastRes := '';
  if not numberParam(MaxDay,  'Maks. godzin dziennie',   sMaxDay)  then exit;
  if not numberParam(MaxWeek, 'Maks. godzin tygodniowo', sMaxWeek) then exit;
  if not numberParam(Pct,     'Wymagane min. % wyk³adów', sPct)    then exit;
  if not numberParam(GroMaxDay, 'Maks. godzin grupy dziennie',      sGroMax) then exit;
  if not numberParam(LecMaxDay, 'Maks. godzin wyk³adowcy dziennie', sLecMax) then exit;
  if not numberParam(MinGap,    'Min. odstêp miêdzy spotkaniami',   sMinGap) then exit;
  if not numberParam(MaxGap,    'Maks. odstêp miêdzy spotkaniami',  sMaxGap) then exit;
  if not numberParam(GroSpan,   'Maks. rozpiêtoœæ dnia grupy',      sGroSpan) then exit;
  sBreak := 'null, null';
  if BreakCheck.Checked then begin
    if (BreakFrom.ItemIndex < 0) or (BreakTo.ItemIndex < BreakFrom.ItemIndex) then begin
      SError('Przerwa obiadowa: wybierz godziny od - do');
      exit;
    end;
    sBreak := hourNo(BreakFrom) + ', ' + hourNo(BreakTo);
  end;
  sDays := '';
  for t := 1 to 7 do sDays := sDays + iif(Days[t].Checked and Days[t].Enabled, '+', '-');
  if Pos('+', sDays) = 0 then begin SError('Zaznacz przynajmniej jeden dzieñ tygodnia'); exit; end;
  Screen.Cursor := crHourGlass;
  progressBegin(50, 'Rozplanuj: wyszukiwanie terminów');
  try
    res := dmodule.SingleValue('select spl_pkg.propose('+ItemId+', '''+spreadModes[Spread.ItemIndex]+''', 0, '+
             hourNo(HFrom)+', '+hourNo(HTo)+', '+intToStr(Block.ItemIndex + 1)+', '+
             iif(LecId = '', 'null', LecId)+', '+iif(RomId = '', 'null', RomId)+', '''+sDays+''', '+
             dayModes[DayPos.ItemIndex]+', '''+spreadPos[Spread.ItemIndex]+''', '+sPct+', '+sMaxDay+', '+sMaxWeek+', '+
             iif(LecSrc.Visible, srcModes[LecSrc.ItemIndex], 'null')+', '+
             iif(RomSrc.Visible, romModes[RomSrc.ItemIndex], 'null')+', '+iif(dmodule.pResCatId0 = '', 'null', dmodule.pResCatId0)+', '+
             iif(CapCheck.Checked, '''Y''', '''N''')+', '+sGroMax+', '+sLecMax+', '+sMinGap+', '+
             iif(PlanPer.ItemIndex > 0, intToStr(integer(PlanPer.Items.Objects[PlanPer.ItemIndex])), 'null')+', '+
             iif(LecWeek.Visible and LecWeek.Checked, '''Y''', 'null')+', '+
             FMain.getUserOrRoleID+', '+sBreak+', '+sMaxGap+', '+iif(Together = '', 'null', ''''+Together+'''')+', '+
             lecDayModes[iif(LecDay.Visible, LecDay.ItemIndex, 0)]+', '+iif(FreeDay.Checked, '''Y''', 'null')+', '+
             iif(SameHour.Checked, '''Y''', 'null')+', '+iif(LecSame.Checked, '''Y''', 'null')+', '+
             iif(AdjItem.ItemIndex > 0, intToStr(integer(AdjItem.Items.Objects[AdjItem.ItemIndex])), 'null')+', '+
             adjModes[AdjMode.ItemIndex]+', '+sGroSpan+', '+iif(OneBuilding.Checked, '''Y''', 'null')+', '+
             iif(RomBalance.Checked, '''Y''', 'null')+') r from dual');
  finally
    progressEnd;
    Screen.Cursor := crDefault;
  end;
  LastRes := res;
  n := WordCount(res, ['|']);
  head := ExtractWord(1, res, ['|']);
  status := splField(head, 1);
  if status = 'ERR' then begin LStatus.Caption := Copy(head, 5, 500); exit; end;
  if status = 'DONE' then begin LStatus.Caption := 'Pozycja jest ju¿ w pe³ni zaplanowana.'; exit; end;
  note := splField(head, 4);
  // spl_pkg.propose gives the terms in the order they were chosen (e.g. the best ones first): the list by date and row,
  // the meetings numbered by date
  terms  := TStringList.Create;
  meetNo := TStringList.Create;
  List.Items.BeginUpdate;
  try
    for t := 2 to n do begin
      e := ExtractWord(t, res, ['|']);
      terms.Add(Copy(e, 1, 10) + Format('%.4d%.5d', [StrToIntDef(splField(e, 2), 0), t]) + '|' + e);
    end;
    terms.Sort;
    for t := 0 to terms.Count - 1 do begin
      e := Copy(terms[t], Pos('|', terms[t]) + 1, MaxInt);
      if meetNo.IndexOfName(splField(e, 4)) < 0 then meetNo.Add(splField(e, 4) + '=' + intToStr(meetNo.Count + 1));
      d := EncodeDate(StrToInt(Copy(e, 1, 4)), StrToInt(Copy(e, 6, 2)), StrToInt(Copy(e, 9, 2)));
      item := List.Items.Add;
      item.Caption := Copy(e, 1, 10);
      item.SubItems.Add(dayNames[DayOfTheWeek(d)]);
      item.SubItems.Add(hourLabel(StrToInt(splField(e, 2))));
      item.SubItems.Add(StringReplace(splField(e, 3), '.', DecimalSeparator, []));
      item.SubItems.Add(meetNo.Values[splField(e, 4)]);
      item.SubItems.Add(resName('L', splField(e, 5)));
      item.SubItems.Add(resName('R', splField(e, 6)));
      // 6: the group (the item planned in parallel - its group)
      if splField(e, 7) = '' then item.SubItems.Add(GroName)
                             else item.SubItems.Add(splField(ExtraInfo.Values[splField(e, 7)], 4));
      item.SubItems.Add(splField(e, 5));   // 7: lecturer id (not shown)
      item.SubItems.Add(splField(e, 6));   // 8: room id (not shown)
      item.SubItems.Add(splField(e, 7));   // 9: item id - an item planned in parallel (not shown)
      item.Data := Pointer(StrToInt(splField(e, 2)));   // row of the grid
      item.Checked := true;
    end;
  finally
    List.Items.EndUpdate;
    terms.Free;
    meetNo.Free;
  end;
  if status = 'OK' then
    LStatus.Caption := 'Terminy bez konfliktów na ' + splField(head, 2) + ' godz. Odznacz niepotrzebne i dodaj.'
  else
    LStatus.Caption := 'Brakuje ' + splField(head, 3) + ' z ' + splField(head, 2) +
                       ' godz. - nie ma wiêcej wolnych terminów spe³niaj¹cych warunki (zmieñ dni, godziny, roz³o¿enie, ograniczenia albo salê).';
  if note <> '' then LStatus.Caption := LStatus.Caption + ' ' + note;
  BAdd.Enabled := List.Items.Count > 0;
end;

//"Porównaj warianty": the terms with each way of "Roz³o¿enie w semestrze" (the other settings as set), a list with the
//covered hours and the cost (gaps of the group, new days, preferred terms - the lower the better); the chosen one is shown
procedure TSplScheduleDlg.VariantsClick(Sender : TObject);
var f : TForm;
    lv : TListView;
    b : TButton;
    t, k, days : integer;
    keep : integer;
    res, head, dd, last : string;
    it : TListItem;
begin
  keep := Spread.ItemIndex;
  f := TForm.Create(self);
  try
    f.Caption := 'Porównaj warianty';
    f.BorderStyle := bsDialog;
    f.Position := poOwnerFormCenter;
    f.ClientWidth := 600; f.ClientHeight := 250;
    f.Font.Name := 'Tahoma';
    lv := TListView.Create(f);
    with lv do begin
      Parent := f; SetBounds(8, 8, 584, 196); ViewStyle := vsReport; RowSelect := true; ReadOnly := true; HideSelection := false;
      with Columns.Add do begin Caption := 'Roz³o¿enie';  Width := 300; end;
      with Columns.Add do begin Caption := 'Zaplanowano'; Width := 80; Alignment := taRightJustify; end;
      with Columns.Add do begin Caption := 'Brakuje';     Width := 60; Alignment := taRightJustify; end;
      with Columns.Add do begin Caption := 'Dni';         Width := 50; Alignment := taRightJustify; end;
      with Columns.Add do begin Caption := 'Koszt';       Width := 70; Alignment := taRightJustify; end;
    end;
    Screen.Cursor := crHourGlass;
    progressBegin(0, 'Rozplanuj: porównywanie wariantów');
    try
      for t := 0 to Spread.Items.Count - 1 do begin
        progressSet(round(t * 100 / Spread.Items.Count));
        Spread.ItemIndex := t;
        ProposeClick(nil);
        res := LastRes;
        if res = '' then exit;   // wrong settings - the message was shown
        head := ExtractWord(1, res, ['|']);
        if splField(head, 1) = 'ERR' then exit;
        // days with a meeting (the rows of the item - without an item id)
        days := 0; last := '';
        for k := 2 to WordCount(res, ['|']) do begin
          dd := Copy(ExtractWord(k, res, ['|']), 1, 10);
          if dd <> last then begin inc(days); last := dd; end;
        end;
        it := lv.Items.Add;
        it.Caption := Spread.Items[t];
        it.SubItems.Add(StringReplace(FloatToStr(StrToFloatDef(StringReplace(splField(head, 2), '.', DecimalSeparator, []), 0) -
                                                  StrToFloatDef(StringReplace(splField(head, 3), '.', DecimalSeparator, []), 0)), '.', DecimalSeparator, []));
        it.SubItems.Add(StringReplace(splField(head, 3), '.', DecimalSeparator, []));
        it.SubItems.Add(intToStr(days));
        it.SubItems.Add(StringReplace(splField(head, 5), '.', DecimalSeparator, []));
        it.Data := Pointer(t);
      end;
    finally
      progressEnd;
      Screen.Cursor := crDefault;
      Spread.ItemIndex := keep;
    end;
    // the best: most hours covered, then the lowest cost
    k := 0;
    for t := 1 to lv.Items.Count - 1 do
      if (StrToFloatDef(lv.Items[t].SubItems[1], 0) < StrToFloatDef(lv.Items[k].SubItems[1], 0)) or
         ((StrToFloatDef(lv.Items[t].SubItems[1], 0) = StrToFloatDef(lv.Items[k].SubItems[1], 0)) and
          (StrToFloatDef(lv.Items[t].SubItems[3], 0) < StrToFloatDef(lv.Items[k].SubItems[3], 0))) then k := t;
    if lv.Items.Count > 0 then begin lv.Items[k].Selected := true; lv.Items[k].Caption := lv.Items[k].Caption + '  (polecany)'; end;
    b := TButton.Create(f);
    with b do begin Parent := f; SetBounds(412, 214, 100, 25); Caption := 'Wybierz'; Default := true; ModalResult := mrOK; end;
    b := TButton.Create(f);
    with b do begin Parent := f; SetBounds(518, 214, 74, 25); Caption := 'Anuluj'; Cancel := true; ModalResult := mrCancel; end;
    with TLabel.Create(f) do begin
      Parent := f; Left := 8; Top := 219;
      Caption := 'Koszt: okienka grupy, nowe dni, preferencje - mniej = lepiej';
    end;
    if (f.ShowModal = mrOK) and (lv.Selected <> nil) then begin
      Spread.ItemIndex := integer(lv.Selected.Data);
      ProposeClick(nil);
    end else
      ClearList;
  finally
    f.Free;
  end;
end;

//the checked terms as classes - the same insert as in the main window (planner_utils_insert_classes: canInsertClass,
//insert_classes); the transaction as in FMain.insertClasses (the changes are saved / undone with Zapisz / Cofnij)
//2026-11: each term alone - saved (commit) when added; a term rejected by the database or by the rules of the school
//(planner_utils_ext: before_insert_classes - not added without an error, after_insert_classes - an error) does not
//undo the other terms; one message with the rejected terms at the end
procedure TSplScheduleDlg.AddClick(Sender : TObject);
var t, ok, cnt : integer;
    cl : TClass_;
    e, x, gro1, cntSql, errs : string;
    nErr : integer;
    before : integer;
  function groCount : integer;
  begin
    result := StrToIntDef(DModule.SingleValue(cntSql), 0);
  end;
  procedure rejected(msg : string);
  begin
    inc(nErr);
    if nErr <= 10 then errs := errs + cr + e + ', ' + IntToStr(cl.hour) + ': ' + msg;
  end;
begin
  cnt := 0;
  for t := 0 to List.Items.Count - 1 do if List.Items[t].Checked then inc(cnt);
  if cnt = 0 then begin SError('Zaznacz terminy'); exit; end;
  dmodule.CommitTrans;
  ok := 0;
  nErr := 0;
  errs := '';
  Screen.Cursor := crHourGlass;
  raiseException := true;
  progressBegin(0, 'Rozplanuj: wstawianie zajêæ');
  try
    for t := 0 to List.Items.Count - 1 do begin
      if not List.Items[t].Checked then continue;
      progressSet(round((ok + nErr) * 100 / cnt));
      e := List.Items[t].Caption;
      cl.id           := 0;
      cl.day          := DateTimeToTimeStamp(EncodeDate(StrToInt(Copy(e, 1, 4)), StrToInt(Copy(e, 6, 2)), StrToInt(Copy(e, 9, 2))));
      cl.hour         := integer(List.Items[t].Data);
      cl.fill         := 100;
      // a row of an item planned in parallel - its subject, form and group
      x := List.Items[t].SubItems[9];
      if x = '' then begin
        cl.sub_id := StrToInt(SubId);
        cl.for_id := StrToInt(ForId);
        cl.calc_gro_ids := GroId;
      end else begin
        cl.sub_id := StrToInt(splField(ExtraInfo.Values[x], 1));
        cl.for_id := StrToInt(splField(ExtraInfo.Values[x], 2));
        cl.calc_gro_ids := splField(ExtraInfo.Values[x], 3);
      end;
      cl.class_colour := 0;
      cl.owner        := dm.UserName;
      cl.calc_lec_ids := List.Items[t].SubItems[7];   // the lecturer of the term (the given one or chosen by propose)
      cl.calc_rom_ids := List.Items[t].SubItems[8];
      cl.desc1 := Desc1.Text; cl.desc2 := Desc2.Text; cl.desc3 := ''; cl.desc4 := '';
      // classes of the group at the term before / after: before_insert_classes may skip the class without an error
      gro1 := ExtractWord(1, cl.calc_gro_ids, [';', ',']);
      cntSql := 'select count(*) from gro_cla where gro_id = ' + NVL(gro1, '0') + ' and day = to_date(''' + Copy(e, 1, 10) +
                ''', ''yyyy-mm-dd'') and hour = ' + IntToStr(cl.hour);
      before := groCount;
      try
        if planner_utils_insert_classes(cl, '', -1, false) then begin
          if (gro1 <> '') and (groCount <= before) then begin
            dmodule.RollbackTrans;
            rejected('odrzucone przez regu³y uczelni');
          end else begin
            dmodule.CommitTrans;
            inc(ok);
          end;
        end else rejected('odrzucone (kontrola zajêcia)');
      except
        on E2 : Exception do begin
          dmodule.RollbackTrans;
          rejected(Trim(Copy(E2.Message, 1, 200)));
        end;
      end;
    end;
  finally
    progressEnd;
    raiseException := false;
    Screen.Cursor := crDefault;
  end;
  Added := Added + ok;
  if nErr = 0 then
    Info('Dodano zajêæ: ' + intToStr(ok) + ' z ' + intToStr(cnt) + '.')
  else
    SError('Dodano zajêæ: ' + intToStr(ok) + ' z ' + intToStr(cnt) + '. Nie dodano: ' + intToStr(nErr) + cr + errs +
           iif(nErr > 10, cr + '...', ''));
  if ok > 0 then ModalResult := mrOK;
end;

// the window "Rozplanuj" for the item; prev - the settings of the previous item (nil - a single item), seqText -
// "Pozycja n z m" (a sequence: "Pomiñ" / "Przerwij"); mr - the result of the window
//the settings of "Rozplanuj" kept between the openings of the window and the sessions (the registry of the user,
//SetSystemParam - ShortString: one key per setting 'SPL_SCHEDULE_<name>', the value after '='; no key - never saved).
//The lecturer and the room are not kept (they come from the item / the main window) - only between the items of one
//"Rozplanuj" of the checked items (prev)
procedure splStoreScheduleSettings(sl : TStrings);
var t : integer;
    n : string;
begin
  for t := 0 to sl.Count - 1 do begin
    n := sl.Names[t];
    if (n = '') or (n = 'RomId') or (n = 'LecId') then continue;
    SetSystemParam('SPL_SCHEDULE_' + n, '=' + Copy(sl.Values[n], 1, 250));
  end;
end;

procedure splLoadScheduleSettings(dlg : TSplScheduleDlg; sl : TStrings);
var t : integer;
    n, v : string;
begin
  dlg.SaveSettings(sl);   // the names of the settings (with the values of the window now)
  for t := sl.Count - 1 downto 0 do begin
    n := sl.Names[t];
    if (n = 'RomId') or (n = 'LecId') then begin sl.Delete(t); continue; end;
    v := GetSystemParam('SPL_SCHEDULE_' + n);
    if Copy(v, 1, 1) = '=' then sl.Values[n] := Copy(v, 2, 255);   // '' - removes the line: ApplySettings - empty / not changed
  end;
end;

function splScheduleItem(aItemId, aViewLecId, aViewRomId : string; prev : TStrings; seqText : string; var mr : integer;
                         aTogether : string = '') : integer;
var dlg : TSplScheduleDlg;
    stored : TStringList;
    per, labels, lbl, shown, info, hf : string;
    no, k : integer;
    isLecture : boolean;
begin
  result := 0;
  if not Assigned(FBrowseSPL_ITEMS) then FBrowseSPL_ITEMS := TFBrowseSPL_ITEMS.Create(Application);
  dlg := TSplScheduleDlg.CreateDlg(nil);
  try
    // spl_pkg.schedule_info: 'is lecture;days shown in the period;hours to plan;planned hours'
    dmodule.SingleValue('select i.id, i.gro_id, i.sub_id, i.for_id, i.lec_id, i.per_id, spl_pkg.schedule_info(i.id) info'+
                        ', sub.name||'', ''||xfor.name||'' - ''||gro.abbreviation sub_dsp, gro.abbreviation gro_name'+
                        '  from spl_items i, subjects sub, forms xfor, groups gro'+
                        ' where i.id = '+aItemId+' and sub.id = i.sub_id and xfor.id = i.for_id and gro.id = i.gro_id');
    with dmodule.QWork do begin
      if IsEmpty then begin SError('Nie znaleziono pozycji planu'); exit; end;
      dlg.ItemId := aItemId;
      dlg.GroId  := FieldByName('gro_id').AsString;
      dlg.SubId  := FieldByName('sub_id').AsString;
      dlg.ForId  := FieldByName('for_id').AsString;
      dlg.LecId  := FieldByName('lec_id').AsString;
      dlg.GroName := FieldByName('gro_name').AsString;
      per        := FieldByName('per_id').AsString;
      info       := FieldByName('info').AsString;
      isLecture  := splField(info, 1) = '1';
      shown      := splField(info, 2);
      dlg.LInfo.Caption := FieldByName('sub_dsp').AsString + '.   Do zaplanowania: ' +
        StringReplace(splField(info, 3), '.', DecimalSeparator, []) + ' z ' + StringReplace(splField(info, 4), '.', DecimalSeparator, []) + ' godz.' +
        iif(splField(info, 5) <> '', '   Trudnoœæ: ' + StringReplace(splField(info, 5), '.', DecimalSeparator, []) + '%', '');
      dlg.LInfo.Hint := 'Trudnoœæ: godziny do zaplanowania / wolne terminy grupy i wyk³adowcy w okresie. Ponad 100% - nie da siê bez zmian';
    end;
    dlg.ItemHasLec := dlg.LecId <> '';
    if not dlg.ItemHasLec then dlg.LecId := aViewLecId;   // item without lecturer: the lecturer of the main window
    if dlg.LecId <> '' then dlg.LecEdit.Text := dlg.resName('L', dlg.LecId);
    if dlg.ItemHasLec then begin dlg.LecEdit.Color := clBtnFace; dlg.LecEdit.Cursor := crDefault; dlg.LecEdit.Hint := 'Wyk³adowca pozycji planu'; end
                      else dlg.LecEdit.Hint := 'Pozycja bez wyk³adowcy - kliknij, aby wybraæ wyk³adowcê, albo naciœnij "Bez wyk³adowcy"';
    dlg.RomId := aViewRomId;
    if dlg.RomId <> '' then dlg.RomEdit.Text := dlg.resName('R', dlg.RomId);
    dlg.UpdateSources;
    // lectures before the class - not for a lecture
    dlg.LPct.Visible  := not isLecture;
    dlg.Pct.Visible   := not isLecture;
    dlg.LPct2.Visible := not isLecture;
    dlg.LecWeek.Visible := not isLecture;
    dlg.LecDay.Visible  := not isLecture;
    dlg.LLecDay.Visible := not isLecture;
    // items in parallel: their subject, form, group (AddClick) and "Razem z" in the window
    if aTogether <> '' then begin
      dlg.Together := aTogether;
      dmodule.openSQL('select i.id, i.sub_id, i.for_id, i.gro_id, gro.abbreviation gro_name, xfor.name for_name'+
                      '  from spl_items i, groups gro, forms xfor'+
                      ' where i.id in ('+aTogether+') and gro.id = i.gro_id and xfor.id = i.for_id order by gro.abbreviation');
      info := '';
      with dmodule.QWork do begin
        First;
        while not Eof do begin
          dlg.ExtraInfo.Values[FieldByName('id').AsString] := FieldByName('sub_id').AsString + ';' + FieldByName('for_id').AsString + ';' +
                                                              FieldByName('gro_id').AsString + ';' + FieldByName('gro_name').AsString;
          info := merge(info, FieldByName('gro_name').AsString + ' (' + FieldByName('for_name').AsString + ')', ', ');
          Next;
        end;
      end;
      dlg.Caption := 'Rozplanuj razem (równolegle)';
      dlg.LInfo.Caption := dlg.LInfo.Caption + '   Razem z: ' + info;
    end;
    // "Tygodnie z okresu": spl_pkg.plan_periods - 'id;name|...', the period of the item first
    info := dmodule.SingleValue('select spl_pkg.plan_periods('+aItemId+') from dual');
    for k := 1 to WordCount(info, ['|']) do begin
      lbl := ExtractWord(k, info, ['|']);
      dlg.PlanPer.Items.AddObject(splField(lbl, 2) + iif(k = 1, '  (okres pozycji)', ''), TObject(StrToInt(splField(lbl, 1))));
    end;
    dlg.PlanPer.ItemIndex := 0;
    // "Obok zajêæ pozycji": spl_pkg.adjacent_items - 'id;label|...'
    info := dmodule.SingleValue('select spl_pkg.adjacent_items('+aItemId+') from dual');
    for k := 1 to WordCount(info, ['|']) do begin
      lbl := ExtractWord(k, info, ['|']);
      dlg.AdjItem.Items.AddObject(splField(lbl, 2), TObject(StrToInt(splField(lbl, 1))));
    end;

    // rows of the grid of the period: own labels (ATTRIBS_14); all rows - also the rows hidden in the period (ATTRIBS_15),
    // the classes can be put there too. Days of the week hidden in the period: unchecked and disabled
    dmodule.SingleValue('select hours_per_day, attribs_14 from periods where id = '+per);
    labels := dmodule.QWork.FieldByName('attribs_14').AsString;
    for k := 1 to 7 do
      if Copy(shown, k, 1) <> '+' then begin
        dlg.Days[k].Checked := false;
        dlg.Days[k].Enabled := false;
        dlg.Days[k].Hint    := dlg.Days[k].Hint + ' - dzieñ wy³¹czony w okresie';
      end;
    dmodule.openSQL('select no, caption, hour_from from grids where no between 1 and '+
                    intToStr(dmodule.QWork.FieldByName('hours_per_day').AsInteger)+' order by no');
    with dmodule.QWork do begin
      First;
      while not Eof do begin
        no := FieldByName('no').AsInteger;
        begin
          lbl := Trim(ExtractWord(no, labels, [',']));
          if lbl = '' then lbl := Trim(FieldByName('caption').AsString);
          lbl := intToStr(no) + '.  ' + lbl + iif(Trim(FieldByName('hour_from').AsString) <> '', '  (' + Trim(FieldByName('hour_from').AsString) + ')', '');
          dlg.HFrom.Items.AddObject(lbl, TObject(no));
          dlg.HTo.Items.AddObject(lbl, TObject(no));
          dlg.BreakFrom.Items.AddObject(lbl, TObject(no));
          dlg.BreakTo.Items.AddObject(lbl, TObject(no));
          // lunch break by default from the first row from 11:00 to the last row starting before 14:00
          hf := Trim(FieldByName('hour_from').AsString);
          if Length(hf) = 4 then hf := '0' + hf;   // 9:00 -> 09:00
          if (hf <> '') and (hf >= '11:00') and (dlg.BreakFrom.ItemIndex < 0) then dlg.BreakFrom.ItemIndex := dlg.BreakFrom.Items.Count - 1;
          if (hf <> '') and (hf < '14:00') then dlg.BreakTo.ItemIndex := dlg.BreakTo.Items.Count - 1;
        end;
        Next;
      end;
    end;
    dlg.HFrom.ItemIndex := 0;
    dlg.HTo.ItemIndex   := dlg.HTo.Items.Count - 1;
    if dlg.BreakFrom.ItemIndex < 0 then dlg.BreakFrom.ItemIndex := dlg.BreakFrom.Items.Count div 3;
    if dlg.BreakTo.ItemIndex < dlg.BreakFrom.ItemIndex then dlg.BreakTo.ItemIndex := dlg.BreakFrom.ItemIndex;
    if seqText <> '' then begin
      dlg.Caption := 'Rozplanuj - ' + seqText;
      dlg.LInfo.Caption := seqText + ':  ' + dlg.LInfo.Caption;
      dlg.BSkip.Visible := true;
      dlg.BClose.Caption := 'Przerwij';
      dlg.BClose.Hint := 'Zakoñcz rozplanowanie zaznaczonych pozycji';
      dlg.BClose.ShowHint := true;
    end;
    // the settings: of the previous item of the checked ones, otherwise the last ones used (also in earlier sessions)
    stored := TStringList.Create;
    try
      if (prev <> nil) and (prev.Count > 0) then dlg.ApplySettings(prev)
      else begin
        splLoadScheduleSettings(dlg, stored);
        dlg.ApplySettings(stored);
      end;
      mr := dlg.ShowModal;
      dlg.SaveSettings(stored);
      splStoreScheduleSettings(stored);
      if prev <> nil then prev.Assign(stored);
    finally
      stored.Free;
    end;
    result := dlg.Added;
  finally
    dlg.Free;
  end;
end;

function SPL_ITEMSSchedule(aItemId, aViewLecId, aViewRomId : string) : integer;
var mr : integer;
begin
  result := splScheduleItem(aItemId, aViewLecId, aViewRomId, nil, '', mr);
end;

function SPL_ITEMSScheduleTogether(aItemIds : TStrings; aViewLecId, aViewRomId : string) : integer;
var t, mr : integer;
    others : string;
begin
  result := 0;
  if aItemIds.Count = 0 then exit;
  others := '';
  for t := 1 to aItemIds.Count - 1 do others := merge(others, aItemIds[t], ',');
  result := splScheduleItem(aItemIds[0], aViewLecId, aViewRomId, nil, '', mr, others);
end;

// the items in the given order; the window for every item ("Dodaj" or "Pomiñ" - the next item, "Przerwij" - the end)
function SPL_ITEMSScheduleSeq(aItemIds : TStrings; aViewLecId, aViewRomId : string) : integer;
var t, mr : integer;
    prev : TStringList;
begin
  result := 0;
  prev := TStringList.Create;
  try
    for t := 0 to aItemIds.Count - 1 do begin
      mr := mrNone;
      result := result + splScheduleItem(aItemIds[t], aViewLecId, aViewRomId, prev,
                                         'Pozycja ' + intToStr(t + 1) + ' z ' + intToStr(aItemIds.Count), mr);
      if not (mr in [mrOK, mrIgnore]) then break;
    end;
  finally
    prev.Free;
  end;
end;

// "Utworz plan na podstawie zajec" (spl_pkg.create_from_classes)
procedure TFBrowseSPL_ITEMS.BCreatePlanClick(Sender: TObject);
var dlg : TSplCreateDlg;
    existing, created : string;
begin
  dlg := TSplCreateDlg.CreateDlg(nil);
  try
    // defaults: the period of the main window, the group of the filter (or of the main window)
    dlg.setValue(0, FMain.conPeriod.Text);
    if FltGro.Text <> '' then dlg.setValue(1, FltGro.Text)
    else if FMain.TabViewType.TabIndex = 1 then dlg.setValue(1, ExtractWord(1, FMain.ConGroup.Text, [';']));
    if dlg.ShowModal <> mrOK then exit;

    existing := dmodule.SingleValue('select count(*) from spl_items where per_id = '+dlg.Ids[2]+' and gro_id = '+dlg.Ids[3]);
    if StrToIntDef(existing, 0) > 0 then
      if question('Plan grupy ' + dlg.Values[3].Text + ' w okresie ' + dlg.Values[2].Text + ' ma pozycji: ' + existing + '.' + cr +
                  'Plan zostanie zast¹piony planem utworzonym na podstawie zajêæ. Kontynuowaæ?') <> id_yes then exit;

    dmodule.SQL('begin spl_pkg.create_from_classes(:pPerFrom, :pGroFrom, :pPerTo, :pGroTo, :pWithLec); commit; end;',
                'pPerFrom='+dlg.Ids[0]+';pGroFrom='+dlg.Ids[1]+';pPerTo='+dlg.Ids[2]+';pGroTo='+dlg.Ids[3]+
                ';pWithLec='+iif(dlg.WithLec.Checked, 'Y', 'N'));
    created := dmodule.SingleValue('select count(*) from spl_items where per_id = '+dlg.Ids[2]+' and gro_id = '+dlg.Ids[3]);

    // show the new plan
    FltLec.Text := ''; FltRom.Text := ''; FltSub.Text := ''; FltFor.Text := '';
    FltPer.Text := dlg.Ids[2];
    FltGro.Text := dlg.Ids[3];
    BRefreshClick(nil);
    Info('Utworzono pozycji planu studiów: ' + created);
  finally
    dlg.Free;
  end;
end;

// "Skasuj wyswietlane rekordy": all records of the list (filters, search), e.g. the plan of one group
procedure TFBrowseSPL_ITEMS.BDeleteShownClick(Sender: TObject);
var ids : string;
    cnt, n : integer;
  procedure flush;
  begin
    if ids <> '' then dmodule.SQL('begin delete from spl_items where id in ('+ids+'); commit; end;');
    ids := '';
    n   := 0;
  end;
begin
  if not Query.Active or Query.IsEmpty then begin SError('Brak wyœwietlanych rekordów'); exit; end;
  cnt := Query.RecordCount;
  if question('Skasowaæ wszystkie wyœwietlane pozycje planu studiów (' + intToStr(cnt) + ')?' + cr +
              'Kasowane s¹ rekordy widoczne na liœcie - zgodne z filtrami i wyszukiwaniem.') <> id_yes then exit;
  ids := ''; n := 0;
  Query.DisableControls;
  try
    Query.First;
    while not Query.Eof do begin
      ids := Merge(ids, Query.FieldByName('ID').AsString, ',');
      inc(n);
      if n >= 500 then flush;   // ORA-01795: at most 1000 expressions in a list
      Query.Next;
    end;
    flush;
  finally
    Query.EnableControls;
  end;
  BRefreshClick(nil);
  Info('Skasowano pozycji planu studiów: ' + intToStr(cnt));
end;

procedure TFBrowseSPL_ITEMS.BRecalcClick(Sender: TObject);
begin
  // the period from the filter, or all periods
  dmodule.SQL('begin spl_pkg.recalc(:pPerId, null); commit; end;', 'pPerId='+FltPer.Text);
  BRefreshClick(nil);
end;

// ------------------------------------------------------------------------------------------- linked classes

procedure TFBrowseSPL_ITEMS.QueryAfterScroll(DataSet: TDataSet);
begin
  DetailsCounter := 2;
end;

procedure TFBrowseSPL_ITEMS.TimerDetailsTimer(Sender: TObject);
begin
  if DetailsCounter > 0 then DetailsCounter := DetailsCounter - 1;
  if DetailsCounter = 1 then refreshDetails;
end;

procedure TFBrowseSPL_ITEMS.refreshDetails;
begin
  QClasses.Close;
  if (not Query.Active) or Query.IsEmpty or (Query.FindField('ID') = nil) then
    QClasses.Parameters.ParamByName('item_id').Value := '-1'
  else
    QClasses.Parameters.ParamByName('item_id').Value := NVL(Query.FieldByName('ID').AsString, '-1');
  QClasses.Open;
end;

// ------------------------------------------------------------------------------------------- edit

procedure TFBrowseSPL_ITEMS.DefaultValues;
begin
  inherited;
  Query['ID']              := DModule.SingleValue('select spl_seq.nextval from dual');
  Query['PLANNED_HOURS']   := 0;
  Query['SCHEDULED_HOURS'] := 0;
  // new item gets the resources of the current filter
  if FltPer.Text <> '' then Query['PER_ID'] := FltPer.Text;
  if FltGro.Text <> '' then Query['GRO_ID'] := FltGro.Text;
  if FltSub.Text <> '' then Query['SUB_ID'] := FltSub.Text;
  if FltFor.Text <> '' then Query['FOR_ID'] := FltFor.Text;
  if FltLec.Text <> '' then Query['LEC_ID'] := FltLec.Text;
end;

function TFBrowseSPL_ITEMS.CheckRecord: Boolean;
begin
  with UUtilityParent.CheckValid do begin
    Init(Self);
    if Trim(PER_ID.Text) = '' then addError('Wybierz: ' + LPER.Caption);
    if Trim(GRO_ID.Text) = '' then addError('Wybierz: ' + LGRO.Caption);
    if Trim(SUB_ID.Text) = '' then addError('Wybierz: ' + LSUB.Caption);
    if Trim(FOR_ID.Text) = '' then addError('Wybierz: ' + LFOR.Caption);
    if Trim(PLANNED_HOURS.Text) = '' then addError('Podaj planowan¹ liczbê godzin');
    result := ShowMessage;
  end;
end;

procedure TFBrowseSPL_ITEMS.AfterPost;
begin
  inherited;
  // link the classes of the saved item at once
  if Query.FindField('ID') <> nil then
    if Query.FieldByName('ID').AsString <> '' then
      dmodule.SQL('begin spl_pkg.recalc(null, :pItemId); end;', 'pItemId='+Query.FieldByName('ID').AsString);
end;

procedure TFBrowseSPL_ITEMS.EditIdChange(Sender: TObject);
var aTag : integer;
    v    : string;
begin
  aTag := (Sender as TComponent).Tag;
  v    := resourceName(aTag, (Sender as TDBEdit).Text);
  case aTag of
    1: LEC_VALUE.Text := v;
    2: GRO_VALUE.Text := v;
    4: SUB_VALUE.Text := v;
    5: FOR_VALUE.Text := v;
    6: PER_VALUE.Text := v;
  end;
  if aTag = 1 then embedClearButtons;
end;

procedure TFBrowseSPL_ITEMS.BEditSelClick(Sender: TObject);
var KeyValue  : ShortString;
    aTag      : integer;
    fieldName : string;
begin
  aTag := (Sender as TComponent).Tag;
  case aTag of
    1: fieldName := 'LEC_ID';
    2: fieldName := 'GRO_ID';
    4: fieldName := 'SUB_ID';
    5: fieldName := 'FOR_ID';
  else fieldName := 'PER_ID';
  end;
  KeyValue := Query.FieldByName(fieldName).AsString;
  if selectResource(aTag, KeyValue) then begin
    if not (Query.State in [dsEdit, dsInsert]) then Query.Edit;
    Query.FieldByName(fieldName).AsString := KeyValue;
  end;
end;

procedure TFBrowseSPL_ITEMS.BLecClearClick(Sender: TObject);
begin
  if not (Query.State in [dsEdit, dsInsert]) then Query.Edit;
  Query.FieldByName('LEC_ID').Clear;
end;

end.
