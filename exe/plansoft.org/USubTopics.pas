unit USubTopics;

//2026-11: topics of classes (syllabus) - SUB_TOPICS, spl_pkg.topics_*
//  SubTopicsEdit - "Tematy zajêæ" of a subject: one topic per line (one meeting), the number of the meeting in the margin
//  SubTopicsFill - "Uzupe³nij tematy zajêæ": the period, the subjects of its classes (checked ones) -> the topic of each
//                  meeting into the field Opis 3 (CLASSES.DESC3, a direct UPDATE in spl_pkg.topics_apply); the field
//                  gets the name "Temat zajêæ" when it has none (Plik | Ustawienia konfiguracyjne | Opis dla zajêcia)

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls, DB, ADODB;

// aForId - the form shown first ('' - the first list of the subject). True - the topics were saved
function  SubTopicsEdit(const aSubId : string; const aForId : string = '') : boolean;
// aPerId - the period (semester); aGroSel - the groups chosen in the main window (';' separated) or '' - then the list
// can be limited to the subjects of their classes
procedure SubTopicsFill(const aPerId, aGroSel : string);
// a question with Polish buttons (Tak / Nie / Anuluj) - MessageBox shows the language of Windows
function  askPL(const msg : string; buttons : TMsgDlgButtons) : integer;
// the objects of the database the functions of 2026-11 need (script 2026.11.21: SPL_PKG, SUB_TOPICS) - false and a
// message when the database was not updated yet. aNames: 'SPL_PKG' or 'SPL_PKG,SUB_TOPICS'
function  DbObjectsReady(const aNames : string) : boolean;
// the name of the field of the topics - Opis 3 (CLASSES.DESC3) in Plik | Ustawienia konfiguracyjne | Opis dla zajêcia;
// no name - "Temat zajêæ" (aSave - saved as the name of the field: CLASS_DESC3, the field shown in the windows)
function  TopicsFieldName(aSave : boolean) : string;

implementation

uses DM, UUtilityParent, UUtilities, UFMain, UFProgramSettings;

const C_TOPICS_FIELD = 'Temat zajêæ';

function DbObjectsReady(const aNames : string) : boolean;
var t, n : integer;
    list : string;
begin
  list := '';
  n := WordCount(aNames, [',']);
  for t := 1 to n do list := Merge(list, '''' + UpperCase(Trim(ExtractWord(t, aNames, [',']))) + '''', ',');
  result := StrToIntDef(DModule.SingleValue('select count(distinct object_name) from all_objects where object_name in (' + list +
                                            ') and object_type in (''PACKAGE'', ''TABLE'')'), 0) >= n;
  if not result then
    SError('Ta funkcja wymaga aktualizacji bazy danych (skrypt 2026.11.21). Uruchom aktualizacjê bazy (UpdateDatabase.bat) ' +
           'albo skontaktuj siê z administratorem.');
end;

function TopicsFieldName(aSave : boolean) : string;
begin
  result := Trim(FProgramSettings.pClassDesc3GlobalPlural.Text);
  if result <> '' then exit;
  result := C_TOPICS_FIELD;
  if not aSave then exit;
  FProgramSettings.pClassDesc3GlobalPlural.Text := result;
  DModule.dbSetSystemParam('CLASS_DESC3', result);
end;

//Yes / No / Cancel with Polish captions (MessageBox shows the language of Windows)
function askPL(const msg : string; buttons : TMsgDlgButtons) : integer;
var dlg : TForm;
    t : integer;
begin
  dlg := CreateMessageDialog(msg, mtConfirmation, buttons);
  try
    dlg.Caption := 'Pytanie';
    for t := 0 to dlg.ComponentCount - 1 do
      if dlg.Components[t] is TButton then
        with TButton(dlg.Components[t]) do
          case ModalResult of
            mrYes    : Caption := 'Tak';
            mrNo     : Caption := 'Nie';
            mrCancel : Caption := 'Anuluj';
          end;
    result := dlg.ShowModal;
  finally
    dlg.Free;
  end;
end;

//withParams - the parameters :name of sql (otherwise ':' is not special)
function newQuery(const sql : string; const withParams : boolean = false) : TADOQuery;
begin
  result := TADOQuery.Create(nil);
  result.Connection := DModule.ADOConnection;
  result.ParamCheck := withParams;
  result.SQL.Text := sql;
end;

//the text prepared in the session (spl_pkg.*_prepare) in parts of 1000 characters
function readReport(len : integer) : WideString;
var off : integer;
begin
  result := '';
  off := 1;
  while off <= len do begin
    DModule.SingleValue('select spl_pkg.report_chunk('+intToStr(off)+') from dual');
    if not DModule.QWork.Fields[0].IsNull then result := result + DModule.QWork.Fields[0].Value;
    off := off + 1000;
  end;
end;

{ TTopicsEditDlg }

type
  TTopicsEditDlg = class(TForm)
  private
    subId   : string;
    LSub, LForm, LHint, LStatus : TLabel;
    CForm   : TComboBox;
    Frame   : TPanel;
    Gutter  : TPaintBox;
    Memo    : TMemo;
    BSave, BClose : TButton;
    Timer   : TTimer;
    forIds  : TStringList;   // CForm item -> form id ('' - all forms)
    curFor  : integer;       // CForm.ItemIndex of the list in Memo
    lastTop, lastCount : integer;
    saved   : boolean;
    procedure loadForms(const selForId : string);
    procedure loadTopics;
    function  saveTopics : boolean;
    function  askSave : boolean;   // false - cancel
    function  topicCount : integer;
    procedure updateStatus;
    procedure FormChange(Sender : TObject);
    procedure SaveClick(Sender : TObject);
    procedure GutterPaint(Sender : TObject);
    procedure MemoChange(Sender : TObject);
    procedure TimerTick(Sender : TObject);
    procedure DlgCloseQuery(Sender : TObject; var CanClose : boolean);
  public
    constructor CreateDlg(AOwner : TComponent; const aSubId, aForId : string);
    destructor Destroy; override;
  end;

constructor TTopicsEditDlg.CreateDlg(AOwner : TComponent; const aSubId, aForId : string);
begin
  inherited CreateNew(AOwner);
  subId  := aSubId;
  forIds := TStringList.Create;
  saved  := false;
  curFor := -1;
  Caption      := 'Tematy zajêæ';
  BorderStyle  := bsSizeable;
  BorderIcons  := [biSystemMenu, biMaximize];
  Position     := poScreenCenter;
  ClientWidth  := 760;
  ClientHeight := 560;
  Constraints.MinWidth  := 520;
  Constraints.MinHeight := 380;
  OnCloseQuery := DlgCloseQuery;
  LSub := TLabel.Create(self);
  with LSub do begin
    Parent := self; Left := 12; Top := 10; Font.Style := [fsBold];
    Caption := 'Przedmiot: ' + DModule.SingleValue('select name from subjects where id = '+subId);
  end;
  LForm := TLabel.Create(self);
  with LForm do begin
    Parent := self; Left := 12; Top := 38; Caption := 'Forma zajêæ:';
  end;
  CForm := TComboBox.Create(self);
  with CForm do begin
    Parent := self; Left := 92; Top := 34; Width := 330; Style := csDropDownList; DropDownCount := 20;
    OnChange := FormChange;
  end;
  LHint := TLabel.Create(self);
  with LHint do begin
    Parent := self; Left := 12; Top := 64; Width := 736; Height := 44; AutoSize := false; WordWrap := true;
    Anchors := [akLeft, akTop, akRight];
    Caption := 'Jeden temat w linii, w kolejnoœci spotkañ - numer z lewej to numer spotkania. Spotkanie to zajêcia grupy ' +
               'z przedmiotu i formy w kolejnych kratkach jednego dnia (np. kratki 1-2). Temat na dwa spotkania wpisz w dwóch ' +
               'liniach. Puste linie s¹ pomijane. Lista "(wszystkie formy)" jest u¿ywana dla form bez w³asnej listy. Listê ' +
               'mo¿na wkleiæ z sylabusa (Ctrl+V).';
  end;
  Frame := TPanel.Create(self);
  with Frame do begin
    Parent := self; Left := 12; Top := 112; Width := 736; Height := Self.ClientHeight - 112 - 52;
    Anchors := [akLeft, akTop, akRight, akBottom];
    BevelOuter := bvNone; BorderStyle := bsSingle; Color := clWindow; Caption := '';
  end;
  Gutter := TPaintBox.Create(self);
  with Gutter do begin
    Parent := Frame; Align := alLeft; Width := 40;
    OnPaint := GutterPaint;
  end;
  Memo := TMemo.Create(self);
  with Memo do begin
    Parent := Frame; Align := alClient; BorderStyle := bsNone; ScrollBars := ssBoth; WordWrap := false;
    Font.Name := 'Tahoma'; Font.Size := 10; MaxLength := 0;
    OnChange := MemoChange;
  end;
  LStatus := TLabel.Create(self);
  with LStatus do begin
    Parent := self; Left := 12; Top := Self.ClientHeight - 36; Anchors := [akLeft, akBottom]; Caption := '';
  end;
  BSave := TButton.Create(self);
  with BSave do begin
    Parent := self; Left := Self.ClientWidth - 12 - 90 - 8 - 90; Top := Self.ClientHeight - 40; Width := 90; Height := 27;
    Anchors := [akRight, akBottom]; Caption := 'Zapisz'; OnClick := SaveClick;
  end;
  BClose := TButton.Create(self);
  with BClose do begin
    Parent := self; Left := Self.ClientWidth - 12 - 90; Top := Self.ClientHeight - 40; Width := 90; Height := 27;
    Anchors := [akRight, akBottom]; Caption := 'Zamknij'; Cancel := true; ModalResult := mrCancel;
  end;
  Timer := TTimer.Create(self);
  Timer.Interval := 150;
  Timer.OnTimer  := TimerTick;
  loadForms(aForId);
  loadTopics;
  ActiveControl := Memo;   // typing goes to the topics (not to the list of forms)
end;

destructor TTopicsEditDlg.Destroy;
begin
  forIds.Free;
  inherited;
end;

//(wszystkie formy) and the forms: those with topics of the subject first, then those of its classes, then the others
procedure TTopicsEditDlg.loadForms(const selForId : string);
var q : TADOQuery;
    sel, first : integer;
    n : string;
    procedure add(const id, name, cnt : string);
    begin
      forIds.Add(id);
      if StrToIntDef(cnt, 0) > 0 then CForm.Items.Add(name + '   (tematów: ' + cnt + ')') else CForm.Items.Add(name);
      if (id = selForId) then sel := CForm.Items.Count - 1;
      if (first < 0) and (StrToIntDef(cnt, 0) > 0) then first := CForm.Items.Count - 1;
    end;
begin
  CForm.Items.Clear;
  forIds.Clear;
  sel := -1;
  first := -1;
  n := DModule.SingleValue('select count(*) from sub_topics where sub_id = '+subId+' and for_id is null');
  add('', '(wszystkie formy)', n);
  q := newQuery(
    'select f.id, f.name, (select count(*) from sub_topics t where t.sub_id = '+subId+' and t.for_id = f.id) n'+
    '     , case when exists (select 1 from classes c where c.sub_id = '+subId+' and c.for_id = f.id) then 1 else 0 end used'+
    '  from forms f'+
    ' order by case when (select count(*) from sub_topics t where t.sub_id = '+subId+' and t.for_id = f.id) > 0 then 0'+
    '               when exists (select 1 from classes c where c.sub_id = '+subId+' and c.for_id = f.id) then 1 else 2 end, f.name');
  try
    q.Open;
    while not q.Eof do begin
      add(q.Fields[0].AsString, q.Fields[1].AsString, q.Fields[2].AsString);
      q.Next;
    end;
  finally
    q.Free;
  end;
  if sel < 0 then sel := first;
  if sel < 0 then sel := 0;
  CForm.ItemIndex := sel;
end;

procedure TTopicsEditDlg.loadTopics;
var q : TADOQuery;
begin
  Memo.Lines.BeginUpdate;
  try
    Memo.Lines.Clear;
    q := newQuery('select topic from sub_topics where sub_id = '+subId+' and nvl(for_id, 0) = '+
                  NVL(forIds[CForm.ItemIndex], '0')+' order by topic_no');
    try
      q.Open;
      while not q.Eof do begin
        Memo.Lines.Add(q.Fields[0].AsString);
        q.Next;
      end;
    finally
      q.Free;
    end;
  finally
    Memo.Lines.EndUpdate;
  end;
  Memo.Modified := false;
  curFor := CForm.ItemIndex;
  Gutter.Invalidate;
  updateStatus;
end;

function TTopicsEditDlg.topicCount : integer;
var t : integer;
begin
  result := 0;
  for t := 0 to Memo.Lines.Count - 1 do
    if Trim(Memo.Lines[t]) <> '' then inc(result);
end;

procedure TTopicsEditDlg.updateStatus;
begin
  LStatus.Caption := 'Tematów (spotkañ): ' + IntToStr(topicCount) + iif(Memo.Modified, '   - zmiany niezapisane', '');
end;

//delete + insert of the list of the subject and form (topic_no 1, 2, ... - the lines which are not empty); saved at once
function TTopicsEditDlg.saveTopics : boolean;
var q : TADOQuery;
    t, no : integer;
    s, forSql, tooLong : string;
begin
  result := false;
  forSql := NVL(forIds[curFor], 'null');
  // the length in the database (bytes, like CLASSES.DESC3)
  tooLong := '';
  no := 0;
  q := newQuery('select lengthb(:t) from dual', true);
  try
    for t := 0 to Memo.Lines.Count - 1 do begin
      s := Trim(Memo.Lines[t]);
      if s = '' then continue;
      inc(no);
      q.Close;
      q.Parameters.ParamByName('t').Value := s;
      q.Open;
      if q.Fields[0].AsInteger > 200 then tooLong := Merge(tooLong, IntToStr(no), ', ');
    end;
  finally
    q.Free;
  end;
  if tooLong <> '' then begin
    SError('Za d³ugie tematy nr: ' + tooLong + '. Temat mo¿e mieæ najwy¿ej 200 bajtów (tyle mieœci pole "' + TopicsFieldName(false) + '"; ' +
           'polska litera zajmuje 2 bajty). Skróæ je i zapisz ponownie.');
    exit;
  end;
  DModule.CommitTrans;
  try
    q := newQuery('delete from sub_topics where sub_id = '+subId+' and nvl(for_id, 0) = '+NVL(forIds[curFor], '0'));
    try q.ExecSQL; finally q.Free; end;
    q := newQuery('insert into sub_topics (id, sub_id, for_id, topic_no, topic) values (spl_seq.nextval, '+subId+', '+forSql+', :n, :t)', true);
    try
      no := 0;
      for t := 0 to Memo.Lines.Count - 1 do begin
        s := Trim(Memo.Lines[t]);
        if s = '' then continue;
        inc(no);
        q.Parameters.ParamByName('n').Value := no;
        q.Parameters.ParamByName('t').Value := s;
        q.ExecSQL;
      end;
    finally
      q.Free;
    end;
    DModule.CommitTrans;
  except
    on E : Exception do begin
      DModule.RollbackTrans;
      SError('Nie zapisano tematów: ' + E.Message);
      exit;
    end;
  end;
  result := true;
  saved := true;
  Memo.Modified := false;
  // the numbers of topics in the list of forms
  t := CForm.ItemIndex;
  s := forIds[t];
  loadForms(s);
  curFor := CForm.ItemIndex;
  updateStatus;
end;

function TTopicsEditDlg.askSave : boolean;
begin
  result := true;
  if not Memo.Modified then exit;
  case askPL('Zapisaæ zmiany w tematach (' + Trim(ExtractWord(1, CForm.Items[curFor], ['('])) + ')?', [mbYes, mbNo, mbCancel]) of
    mrYes : result := saveTopics;
    mrNo  : result := true;
  else
    result := false;
  end;
end;

procedure TTopicsEditDlg.FormChange(Sender : TObject);
var sel : integer;
begin
  if CForm.ItemIndex = curFor then exit;
  sel := CForm.ItemIndex;
  CForm.ItemIndex := curFor;
  if not askSave then exit;
  CForm.ItemIndex := sel;
  loadTopics;
end;

procedure TTopicsEditDlg.SaveClick(Sender : TObject);
begin
  if saveTopics then Info('Zapisano tematy: ' + IntToStr(topicCount) + '.');
end;

procedure TTopicsEditDlg.DlgCloseQuery(Sender : TObject; var CanClose : boolean);
begin
  CanClose := askSave;
end;

//the numbers of the meetings: lines which are not empty, from the first line shown in the memo
procedure TTopicsEditDlg.GutterPaint(Sender : TObject);
var first, t, no, y, h : integer;
    r : TRect;
    s : string;
begin
  with Gutter.Canvas do begin
    Brush.Color := clBtnFace;
    FillRect(Rect(0, 0, Gutter.Width, Gutter.Height));
    Font.Assign(Memo.Font);
    Font.Color := clGrayText;
    h := TextHeight('Wg');
    if h <= 0 then exit;
    first := SendMessage(Memo.Handle, EM_GETFIRSTVISIBLELINE, 0, 0);
    SendMessage(Memo.Handle, EM_GETRECT, 0, LPARAM(@r));
    no := 0;
    for t := 0 to first - 1 do
      if (t < Memo.Lines.Count) and (Trim(Memo.Lines[t]) <> '') then inc(no);
    y := r.Top;
    t := first;
    while (y < Gutter.Height) and (t < Memo.Lines.Count) do begin
      if Trim(Memo.Lines[t]) <> '' then begin
        inc(no);
        s := IntToStr(no);
        TextOut(Gutter.Width - 6 - TextWidth(s), y, s);
      end;
      inc(y, h);
      inc(t);
    end;
    lastTop := first;
    lastCount := Memo.Lines.Count;
  end;
end;

procedure TTopicsEditDlg.MemoChange(Sender : TObject);
begin
  Gutter.Invalidate;
  updateStatus;
end;

//the memo has no event of scrolling: the first line shown is checked
procedure TTopicsEditDlg.TimerTick(Sender : TObject);
begin
  if not Memo.HandleAllocated then exit;
  if (SendMessage(Memo.Handle, EM_GETFIRSTVISIBLELINE, 0, 0) <> lastTop) or (Memo.Lines.Count <> lastCount) then
    Gutter.Invalidate;
end;

function SubTopicsEdit(const aSubId : string; const aForId : string = '') : boolean;
var dlg : TTopicsEditDlg;
begin
  result := false;
  if aSubId = '' then exit;
  if not DbObjectsReady('SPL_PKG,SUB_TOPICS') then exit;
  dlg := TTopicsEditDlg.CreateDlg(Application, aSubId, aForId);
  try
    dlg.ShowModal;
    result := dlg.saved;
  finally
    dlg.Free;
  end;
end;

{ TTopicsFillDlg }

type
  TTopicsFillDlg = class(TForm)
  private
    perId, groSel : string;
    LPer, LInfo, LStatus : TLabel;
    CGroups : TCheckBox;
    List    : TListView;
    BAll, BNone, BEdit, BPreview, BRun, BClose : TButton;
    subIds  : TStringList;   // List item index -> subject id
    procedure loadList;
    function  checkedIds : string;
    function  allowedOwners(const ids : string; var notOwned : string) : string;
    procedure setStatus(const msg : string; good : boolean);
    procedure GroupsClick(Sender : TObject);
    procedure AllClick(Sender : TObject);
    procedure NoneClick(Sender : TObject);
    procedure EditClick(Sender : TObject);
    procedure PreviewClick(Sender : TObject);
    procedure RunClick(Sender : TObject);
  public
    constructor CreateDlg(AOwner : TComponent; const aPerId, aGroSel : string);
    destructor Destroy; override;
  end;

constructor TTopicsFillDlg.CreateDlg(AOwner : TComponent; const aPerId, aGroSel : string);
var col : TListColumn;
    procedure button(var b : TButton; x, w : integer; const cap : string; ev : TNotifyEvent);
    begin
      b := TButton.Create(self);
      b.Parent := self; b.Left := x; b.Top := Self.ClientHeight - 40; b.Width := w; b.Height := 27;
      b.Anchors := [akLeft, akBottom]; b.Caption := cap; b.OnClick := ev;
    end;
begin
  inherited CreateNew(AOwner);
  perId  := aPerId;
  groSel := aGroSel;
  subIds := TStringList.Create;
  Caption      := 'Uzupe³nij tematy zajêæ';
  BorderStyle  := bsSizeable;
  BorderIcons  := [biSystemMenu, biMaximize];
  Position     := poScreenCenter;
  ClientWidth  := 820;
  ClientHeight := 600;
  Constraints.MinWidth  := 720;
  Constraints.MinHeight := 420;
  LPer := TLabel.Create(self);
  with LPer do begin
    Parent := self; Left := 12; Top := 10; Font.Style := [fsBold];
    Caption := 'Okres: ' + DModule.SingleValue('select name||'' (''||to_char(date_from, ''yyyy-mm-dd'')||'' - ''||'+
                                               'to_char(date_to, ''yyyy-mm-dd'')||'')'' from periods where id = '+perId);
  end;
  LInfo := TLabel.Create(self);
  with LInfo do begin
    Parent := self; Left := 12; Top := 32; Width := 796; Height := 58; AutoSize := false; WordWrap := true;
    Anchors := [akLeft, akTop, akRight];
    Caption := 'Program wpisuje tematy z listy tematów przedmiotu do pola "' + TopicsFieldName(false) + '" (Opis 3) zajêæ tego okresu: kolejnym ' +
               'spotkaniom grupy z przedmiotu (i formy) - kolejne tematy. Numeracja jest liczona od nowa przy ka¿dym ' +
               'uruchomieniu, wiêc po zmianach w rozk³adzie (przeniesienie, usuniêcie, dodanie zajêæ) wystarczy uruchomiæ ' +
               'j¹ ponownie. Zaznacz przedmioty; "Podgl¹d" pokazuje zmiany przed ich wprowadzeniem. Listê tematów przedmiotu ' +
               'zmienisz przyciskiem "Tematy przedmiotu..." (albo dwukrotnym klikniêciem).';
  end;
  CGroups := TCheckBox.Create(self);
  with CGroups do begin
    Parent := self; Left := 12; Top := 94; Width := 500;
    Caption := 'Tylko przedmioty grup wybranych w oknie g³ównym';
    Visible := groSel <> '';
    Checked := groSel <> '';
    OnClick := GroupsClick;
  end;
  List := TListView.Create(self);
  with List do begin
    Parent := self; Left := 12; Top := 118; Width := 796; Height := Self.ClientHeight - 118 - 84;
    Anchors := [akLeft, akTop, akRight, akBottom];
    ViewStyle := vsReport; Checkboxes := true; ReadOnly := true; RowSelect := true; HideSelection := false;
    col := Columns.Add; col.Caption := 'Przedmiot'; col.Width := 300;
    col := Columns.Add; col.Caption := 'Tematy (forma: liczba tematów)'; col.Width := 330;
    col := Columns.Add; col.Caption := 'Zajêæ w okresie'; col.Width := 110; col.Alignment := taRightJustify;
    OnDblClick := EditClick;
  end;
  LStatus := TLabel.Create(self);
  with LStatus do begin
    Parent := self; Left := 12; Top := Self.ClientHeight - 78; Width := 796; Height := 32; AutoSize := false; WordWrap := true;
    Anchors := [akLeft, akRight, akBottom];
  end;
  button(BAll,     12, 130, 'Zaznacz z tematami', AllClick);
  button(BNone,   148, 120, 'Odznacz wszystkie', NoneClick);
  button(BEdit,   274, 140, 'Tematy przedmiotu...', EditClick);
  button(BPreview, 432, 100, 'Podgl¹d', PreviewClick);
  button(BRun,    538, 150, 'Uzupe³nij tematy', RunClick);
  BRun.Font.Style := [fsBold];
  BClose := TButton.Create(self);
  with BClose do begin
    Parent := self; Left := Self.ClientWidth - 12 - 90; Top := Self.ClientHeight - 40; Width := 90; Height := 27;
    Anchors := [akRight, akBottom]; Caption := 'Zamknij'; Cancel := true; ModalResult := mrCancel;
  end;
  loadList;
  setStatus('Zaznacz przedmioty, a nastêpnie kliknij "Podgl¹d" albo "Uzupe³nij tematy".', true);
end;

destructor TTopicsFillDlg.Destroy;
begin
  subIds.Free;
  inherited;
end;

procedure TTopicsFillDlg.setStatus(const msg : string; good : boolean);
begin
  LStatus.Caption := msg;
  if good then LStatus.Font.Color := clWindowText else LStatus.Font.Color := clMaroon;
end;

//the subjects of the classes of the period (of the groups chosen in the main window - CGroups), those with topics first;
//the checked ones stay checked
procedure TTopicsFillDlg.loadList;
var q : TADOQuery;
    checked : TStringList;
    t : integer;
    it : TListItem;
    groCond : string;
begin
  checked := TStringList.Create;
  try
    for t := 0 to List.Items.Count - 1 do
      if List.Items[t].Checked then checked.Add(subIds[t]);
    groCond := '';
    if CGroups.Visible and CGroups.Checked then
      groCond := ' and exists (select 1 from gro_cla g where g.cla_id = c.id and g.gro_id in ('+replace(groSel, ';', ',')+'))';
    q := newQuery(
      'select sub.id, sub.name, count(*) n, spl_pkg.topics_summary(sub.id) topics'+
      '  from classes c, subjects sub, periods per'+
      ' where per.id = '+perId+' and c.day between per.date_from and per.date_to and sub.id = c.sub_id'+groCond+
      ' group by sub.id, sub.name'+
      ' order by case when exists (select 1 from sub_topics t where t.sub_id = sub.id) then 0 else 1 end, sub.name');
    Screen.Cursor := crHourGlass;
    List.Items.BeginUpdate;
    try
      List.Items.Clear;
      subIds.Clear;
      q.Open;
      while not q.Eof do begin
        it := List.Items.Add;
        it.Caption := q.Fields[1].AsString;
        if q.Fields[3].AsString = '' then it.SubItems.Add('- brak tematów -') else it.SubItems.Add(q.Fields[3].AsString);
        it.SubItems.Add(q.Fields[2].AsString);
        subIds.Add(q.Fields[0].AsString);
        it.Checked := checked.IndexOf(q.Fields[0].AsString) >= 0;
        q.Next;
      end;
    finally
      List.Items.EndUpdate;
      Screen.Cursor := crDefault;
      q.Free;
    end;
  finally
    checked.Free;
  end;
end;

function TTopicsFillDlg.checkedIds : string;
var t : integer;
begin
  result := '';
  for t := 0 to List.Items.Count - 1 do
    if List.Items[t].Checked then result := Merge(result, subIds[t], ',');
end;

//the owners of the classes concerned which the planner may change (only the owner of a class may change it; '-' - no
//owner), '|' separated; the others - notOwned
function TTopicsFillDlg.allowedOwners(const ids : string; var notOwned : string) : string;
var owners, o : string;
    t : integer;
begin
  result := '';
  notOwned := '';
  owners := DModule.SingleValue('select spl_pkg.topics_owners('+perId+', '''+ids+''') from dual');
  for t := 1 to WordCount(owners, ['|']) do begin
    o := Trim(ExtractWord(t, owners, ['|']));
    if o = '' then continue;
    if (o = '-') or isOwner(o) then result := Merge(result, replace(o, '''', ''''''), '|')
                               else notOwned := Merge(notOwned, o, ', ');
  end;
  if result = '' then result := '#';   // nobody: no class is changed
end;

procedure TTopicsFillDlg.GroupsClick(Sender : TObject);
begin
  loadList;
end;

procedure TTopicsFillDlg.AllClick(Sender : TObject);
var t : integer;
begin
  for t := 0 to List.Items.Count - 1 do
    List.Items[t].Checked := List.Items[t].SubItems[0] <> '- brak tematów -';
end;

procedure TTopicsFillDlg.NoneClick(Sender : TObject);
var t : integer;
begin
  for t := 0 to List.Items.Count - 1 do List.Items[t].Checked := false;
end;

procedure TTopicsFillDlg.EditClick(Sender : TObject);
var it : TListItem;
begin
  it := List.Selected;
  if it = nil then it := List.ItemFocused;
  if it = nil then begin SError('Zaznacz przedmiot na liœcie'); exit; end;
  if SubTopicsEdit(subIds[it.Index]) then begin
    loadList;
    setStatus('Zapisano tematy przedmiotu. Kliknij "Podgl¹d" albo "Uzupe³nij tematy".', true);
  end;
end;

procedure TTopicsFillDlg.PreviewClick(Sender : TObject);
var ids, owners, notOwned, fileName : string;
    len : integer;
    html : WideString;
begin
  ids := checkedIds;
  if ids = '' then begin SError('Zaznacz przedmioty'); exit; end;
  if Length(ids) > 3800 then begin SError('Za du¿o zaznaczonych przedmiotów - zaznacz mniej i spróbuj ponownie'); exit; end;
  fileName := uutilityParent.ApplicationDocumentsPath + 'Tematy_zajec.html';
  if not CanOverwriteFile(fileName) then exit;
  Screen.Cursor := crHourGlass;
  try
    owners := allowedOwners(ids, notOwned);
    len := StrToIntDef(DModule.SingleValue('select spl_pkg.topics_prepare('+perId+', '''+ids+''', '''+owners+''') from dual'), 0);
    html := readReport(len);
    with TStringList.Create do try Text := UTF8Encode(html); SaveToFile(fileName); finally Free; end;
  finally
    Screen.Cursor := crDefault;
  end;
  ExecuteFile(fileName, '', '', SW_SHOWMAXIMIZED);
end;

procedure TTopicsFillDlg.RunClick(Sender : TObject);
var ids, owners, notOwned, res, msg : string;
    nSub, t : integer;
    q : TADOQuery;
begin
  ids := checkedIds;
  if ids = '' then begin SError('Zaznacz przedmioty'); exit; end;
  if Length(ids) > 3800 then begin SError('Za du¿o zaznaczonych przedmiotów - zaznacz mniej i spróbuj ponownie'); exit; end;
  nSub := 0;
  for t := 0 to List.Items.Count - 1 do if List.Items[t].Checked then inc(nSub);
  owners := allowedOwners(ids, notOwned);
  msg := 'Tematy zostan¹ wpisane do pola "' + TopicsFieldName(false) + '" (Opis 3) zajêæ zaznaczonych przedmiotów (' + IntToStr(nSub) +
         ') w okresie ' + Copy(LPer.Caption, 8, 200) + '.' + cr + cr +
         'UWAGA: dotychczasowa zawartoœæ pola "' + TopicsFieldName(false) + '" tych zajêæ zostanie zast¹piona tematem ' +
         '(np. wpisana rêcznie). Zmiany mo¿esz najpierw obejrzeæ przyciskiem "Podgl¹d".' + cr + cr +
         iif(Trim(FProgramSettings.pClassDesc3GlobalPlural.Text) = '', 'Polu Opis 3 zostanie nadana nazwa "' + C_TOPICS_FIELD +
             '" (Plik | Ustawienia konfiguracyjne | Opis dla zajêcia).' + cr + cr, '') +
         iif(notOwned <> '', 'Zajêcia innych planistów (' + notOwned + ') nie zostan¹ zmienione.' + cr + cr, '') +
         'Zmiana zostanie od razu zapisana w bazie danych. Czy kontynuowaæ?';
  if askPL(msg, [mbYes, mbNo]) <> mrYes then exit;
  TopicsFieldName(true);   // Opis 3 without a name - "Temat zajêæ" (the topics are shown in the windows)
  Screen.Cursor := crHourGlass;
  try
    DModule.CommitTrans;
    try
      q := newQuery('begin spl_pkg.topics_apply('+perId+', '''+ids+''', '''+owners+'''); end;');
      try q.ExecSQL; finally q.Free; end;
      res := DModule.SingleValue('select spl_pkg.topics_result from dual');
      DModule.CommitTrans;
    except
      on E : Exception do begin
        DModule.RollbackTrans;
        Screen.Cursor := crDefault;
        SError('Nie uzupe³niono tematów: ' + E.Message);
        exit;
      end;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  FMain.DeepRefreshImmediate('subTopicsFill');
  // 'changed;same;not owned;no topic;mismatch'
  msg := 'Wpisano temat: ' + ExtractWord(1, res, [';']) + ' zajêæ. Bez zmian: temat ju¿ wpisany - ' + ExtractWord(2, res, [';']) +
         ', bez tematu (za krótka lista tematów) - ' + ExtractWord(4, res, [';']) +
         ', zajêcia innych planistów - ' + ExtractWord(3, res, [';']) + '.';
  if StrToIntDef(ExtractWord(5, res, [';']), 0) > 0 then
    msg := msg + ' Zajêcia wspólne, w których grupy mia³y ró¿n¹ liczbê wczeœniejszych spotkañ: ' + ExtractWord(5, res, [';']) +
           ' (przyjêto najwy¿szy numer spotkania - szczegó³y w podgl¹dzie).';
  setStatus(msg, true);
  Info(msg);
end;

procedure SubTopicsFill(const aPerId, aGroSel : string);
var dlg : TTopicsFillDlg;
begin
  if aPerId = '' then exit;
  dlg := TTopicsFillDlg.CreateDlg(Application, aPerId, aGroSel);
  try
    dlg.ShowModal;
  finally
    dlg.Free;
  end;
end;

end.
