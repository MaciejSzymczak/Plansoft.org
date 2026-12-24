unit UFListOrganizer;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, UFormConfig, StdCtrls, Buttons, ExtCtrls, ComCtrls;

const
  OrganizerTabCount = 10; // 2026-12: zak³adki organizera - tyle niezale¿nych list dla ka¿dego rodzaju zasobu

type
  TFListOrganizer = class(TFormConfig)
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    BUp: TSpeedButton;
    BDown: TSpeedButton;
    lbNames: TListBox;
    BCancel: TBitBtn;
    BDelete: TBitBtn;
    BAdd: TBitBtn;
    lbIds: TListBox;
    BitBtn1: TBitBtn;
    BClearAndSelect: TBitBtn; //2026-07: renamed from beditpopup - no longer opens a popup menu, directly clears the list and reopens the picker
    BSetPrimary: TBitBtn; //2026-07: renamed from BitBtn2 - moves the selected resource to the top of the list and confirms the dialog (shared with lbNamesDblClick), making it the primary resource
    PanelRowButtons: TPanel; //2026-12: niewidoczny - przyciski wierszy s¹ teraz wewn¹trz elementów listy (RefreshRowButtons)
    BOpenList: TBitBtn;
    BSaveList: TBitBtn;
    OpenDialog1: TOpenDialog;
    SaveDialog1: TSaveDialog;
    BDetailsTpl: TBitBtn; //2026-12: niewidoczny - ikona przycisku wiersza "Szczegó³y"
    BStatTpl: TBitBtn;    //2026-12: niewidoczny - ikona przycisku wiersza "Podsumowanie" (zmniejszana przy pierwszym u¿yciu)
    tcLists: TTabControl; //2026-12: zak³adki 1..10 - osobne listy (jak Otwórz/Zapisz, ale bez plików), nazwy i kolejnoœæ w rejestrze
    procedure lbNamesDragDrop(Sender, Source: TObject; X, Y: Integer);
    procedure lbNamesDragOver(Sender, Source: TObject; X, Y: Integer;
      State: TDragState; var Accept: Boolean);
    procedure lbNamesMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure lbNamesDrawItem(Control: TWinControl; Index: Integer; Rect: TRect; State: TOwnerDrawState);
    procedure lbNamesKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure BUpClick(Sender: TObject);
    procedure BDownClick(Sender: TObject);
    procedure BDeleteClick(Sender: TObject);
    procedure lbNamesDblClick(Sender: TObject);
    procedure BAddClick(Sender: TObject);
    procedure BitBtn1Click(Sender: TObject);
    procedure BClearAndSelectClick(Sender: TObject);
    procedure BOpenListClick(Sender: TObject);
    procedure BSaveListClick(Sender: TObject);
    procedure tcListsChanging(Sender: TObject; var AllowChange: Boolean);
    procedure tcListsChange(Sender: TObject);
    procedure tcListsMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure tcListsMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure tcListsMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
  private
    resType: string;
    RowButtonsHooked: boolean;
    OldLbNamesWndProc: TWndMethod;
    RowSetButtons: array of TBitBtn;
    RowDelButtons: array of TBitBtn;
    RowDetailsButtons: array of TBitBtn;
    RowStatButtons: array of TBitBtn;
    StatGlyphFitted: boolean;
    // zak³adki: pozycja zak³adki -> numer listy (1..10, klucz w rejestrze), nazwy list, lista bie¿¹ca i ta,
    // która by³a bie¿¹ca przy otwarciu okna (Anuluj - wraca), przeci¹ganie zak³adki
    TabSlots: array[0..OrganizerTabCount-1] of integer;
    TabNames: array[1..OrganizerTabCount] of string;
    ActiveSlot, OpenedSlot: integer;
    DragTabFrom: integer;
    DragTabOn: boolean;
    DragTabStart: TPoint;
    function  regKey : string;
    function  regRead(const name, defValue : string) : string;
    procedure regWrite(const name, value : string);
    procedure loadTabs;
    procedure saveTabOrder;
    procedure storeList(slot : integer);
    procedure loadList(slot : integer);
    function  fillIds(ids : TStrings) : integer;
    function  tabAt(X, Y : integer) : integer;
    procedure NewLbNamesWndProc(var Message: TMessage);
    procedure RefreshRowButtons;
    procedure RowSetPrimaryClick(Sender: TObject);
    procedure RowDeleteClick(Sender: TObject);
    procedure RowDetailsClick(Sender: TObject);
    procedure RowStatClick(Sender: TObject);
    procedure WMRowDelete(var Msg: TMessage); message WM_USER + 100; //2026-07: deletion is deferred via PostMessage - freeing the row button synchronously from within its own OnClick caused an intermittent Access Violation
    function  RowButtonsWidth : integer;
  public
    function showList (presType: string; Sender: TObject; ids, displayedItems : string; WordDelim : Char) : tmodalResult;
  end;

var
  FListOrganizer: TFListOrganizer;

var
  NumY, NumX: Integer;

implementation

{$R *.dfm}

Uses UUtilityParent, AutoCreate, UFProgramSettings, DM, UUtilities, UCommon, UFFloatingMessage,
  UFMain, Registry, CommCtrl;

// 2026-12: lista z pola (ids) nale¿y do bie¿¹cej zak³adki (ostatnio wybranej). Prze³¹czenie zak³adki zapisuje listê
// opuszczanej zak³adki i wczytuje listê wybranej. Po zamkniêciu okna lista bie¿¹cej zak³adki jest zapisywana;
// OK (Rozk³ad) - pole dostaje tê listê i ta zak³adka zostaje bie¿¹ca, Anuluj - bie¿¹ca zostaje zak³adka z otwarcia
// (jej lista = zawartoœæ pola, która siê nie zmieni³a).
function TFListOrganizer.showList (presType: string; Sender: TObject; ids, displayedItems : string; WordDelim : Char) : tmodalResult;
var t, len : integer;
    point : tpoint;
    btn   : tcontrol;
begin
  lbNames.Items.Clear;
  lbIds.Items.Clear;
  len := WordCount(displayedItems,[WordDelim]);

  for t := 1 to len do begin
    lbNames.Items.Add( ExtractWord(t,displayedItems,[WordDelim]) );
      lbIds.Items.Add( ExtractWord(t,ids           ,[WordDelim]) );
  end;

 btn     := sender as tcontrol;
 Point.x := 0;
 Point.y := btn.Height;
 Point   := btn.ClientToScreen(Point);
 FListOrganizer.Left:= Point.X;
 FListOrganizer.Top := Point.Y;

 lbNames.ItemIndex := 0;
 resType := presType;
 loadTabs;

 if not RowButtonsHooked then begin
   OldLbNamesWndProc := lbNames.WindowProc;
   lbNames.WindowProc := NewLbNamesWndProc;
   RowButtonsHooked := true;
 end;
 RefreshRowButtons;

 ActiveControl := lbNames;
 result := showModal;

 storeList(ActiveSlot);
 if result = mrOK then regWrite('Active', IntToStr(ActiveSlot))
                  else regWrite('Active', IntToStr(OpenedSlot));
end;

procedure TFListOrganizer.lbNamesDragDrop(Sender, Source: TObject; X,
  Y: Integer);
var
  Num1, Num2: Integer;
  Point1, Point2: TPoint;
begin
  Point1.X:=NumX;
  Point1.Y:=NumY;
  Point2.X:=X;
  Point2.Y:=Y;
  with Source as TListBox do
  begin
    Num2:=lbNames.ItemAtPos(Point1, True);
    Num1:=lbNames.ItemAtPos(Point2, True);
    lbNames.Items.Move(Num2, Num1);
    lbNames.ItemIndex := Num1;

    lbIds.Items.Move(Num2, Num1);
    lbIds.ItemIndex := Num1;
  end;
end;



procedure TFListOrganizer.lbNamesDragOver(Sender, Source: TObject; X,
  Y: Integer; State: TDragState; var Accept: Boolean);
begin
  Accept:=Source=lbNames;
end;

procedure TFListOrganizer.lbNamesDrawItem(Control: TWinControl; Index: Integer; Rect: TRect; State: TOwnerDrawState);
var s : string;
begin
  with (Control as TListBox).Canvas do begin
    if odSelected in State then begin
      Brush.Color := clHighlight;
      Font.Color  := clHighlightText;
    end else begin
      Brush.Color := (Control as TListBox).Color;
      Font.Color  := (Control as TListBox).Font.Color;
    end;
    FillRect(Rect);
    s := (Control as TListBox).Items[Index];
    // 2026-12: tekst nie wchodzi pod przyciski wiersza (s¹ wewn¹trz elementu, przy prawej krawêdzi)
    TextRect(Classes.Rect(Rect.Left, Rect.Top, Rect.Right - RowButtonsWidth, Rect.Bottom),
             Rect.Left + 4, Rect.Top + (Rect.Bottom - Rect.Top - TextHeight(s)) div 2, s);
  end;
  if odFocused in State then (Control as TListBox).Canvas.DrawFocusRect(Rect);
end;

procedure TFListOrganizer.lbNamesKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then begin
    lbNamesDblClick(Sender);
    Key := 0;
  end;
end;

procedure TFListOrganizer.lbNamesMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  NumY:=Y;
  NumX:=X;
end;

procedure TFListOrganizer.BUpClick(Sender: TObject);
var i : integer;
begin
  i := lbNames.ItemIndex;
  if i >0 then begin
    lbNames.Items.Move(i, i-1);
    lbNames.ItemIndex := i-1;
    lbIds.Items.Move(i, i-1);
    lbIds.ItemIndex := i-1;
  end
end;

procedure TFListOrganizer.BDownClick(Sender: TObject);
var i : integer;
begin
  i := lbNames.ItemIndex;
  if i <lbNames.Items.Count-1 then begin
    lbNames.Items.Move(i, i+1);
    lbNames.ItemIndex := i+1;
    lbIds.Items.Move(i, i+1);
    lbIds.ItemIndex := i+1;
  end
end;

procedure TFListOrganizer.BDeleteClick(Sender: TObject);
var i : integer;
begin
 i := lbNames.ItemIndex;
 if (i <> -1) then begin
   lbNames.Items.Delete(i);
   lbIds.Items.Delete(i);
   if (i <lbNames.Items.Count) then begin
     lbNames.ItemIndex := i;
     lbIds.ItemIndex := i;
   end
   else begin
     lbNames.ItemIndex := i-1;
     lbIds.ItemIndex := i-1;
   end
 end;

 //BSelect.Enabled := lbNames.Items.Count >0;
 RefreshRowButtons;
end;

procedure TFListOrganizer.lbNamesDblClick(Sender: TObject);
var i : integer;
begin
  i := lbNames.ItemIndex;
  if i >0 then begin
    lbNames.Items.Move(i, 0);
    lbNames.ItemIndex := 0;
    lbIds.Items.Move(i, 0);
    lbIds.ItemIndex := 0;
  end;
 modalResult := mrOK;
end;

procedure TFListOrganizer.BAddClick(Sender: TObject);
Var KeyValues : String;
    KeyValue  : string;
    t, i      : integer;
    dup       : integer;   //2026-11: resources already in the list - one fading message (FFloatingMessage) at the end
begin
dup := 0;
if resType ='L' then begin
  KeyValue := '';
  If LECTURERSShowModalAsMultiSelect(KeyValues,'','0=0','') = mrOK Then Begin
   for t := 1 to wordCount(KeyValues, [',']) do begin
     KeyValue := extractWord(t,KeyValues, [',']);
     If ExistsValue( replace(lbIds.Items.CommaText,',',';') , [';'], KeyValue)
     Then inc(dup)
     Else begin
       lbIds.Items.Add(KeyValue);
       lbNames.Items.Add( DModule.SingleValue(sql_LECDESC+KeyValue) );
       i := lbNames.Items.Count-1;
       lbNames.Items.Move(i, 0);
       lbIds.Items.Move(i, 0);
       lbNames.ItemIndex := 0;
     end;
   end;
  End;
end;

if resType='G' then begin
  KeyValue := '';
  If GROUPSShowModalAsMultiSelect(KeyValues,'','0=0','') = mrOK Then Begin
   for t := 1 to wordCount(KeyValues, [',']) do begin
     KeyValue := extractWord(t,KeyValues, [',']);
     If ExistsValue( replace(lbIds.Items.CommaText,',',';'), [';'], KeyValue)
      Then inc(dup)
      Else begin
       lbIds.Items.Add(KeyValue);
       lbNames.Items.Add( DModule.SingleValue(sql_GRODESC+KeyValue) );
       i := lbNames.Items.Count-1;
       lbNames.Items.Move(i, 0);
       lbIds.Items.Move(i, 0);
       lbNames.ItemIndex := 0;
      end;
   end;
  End;
end;

if resType='R' then begin
  KeyValue := '';
  If ROOMSShowModalAsMultiSelect(dmodule.pResCatId0,'',KeyValues,'0=0','') = mrOK Then  Begin
   for t := 1 to wordCount(KeyValues, [',']) do begin
     KeyValue := extractWord(t,KeyValues, [',']);
     If ExistsValue( replace(lbIds.Items.CommaText,',',';'), [';'], KeyValue)
      Then inc(dup)
      Else begin
       lbIds.Items.Add(KeyValue);
       lbNames.Items.Add( DModule.SingleValue(sql_ResCat0DESC+KeyValue) );
       i := lbNames.Items.Count-1;
       lbNames.Items.Move(i, 0);
       lbIds.Items.Move(i, 0);
       lbNames.ItemIndex := 0;
      end;
   end;
  End;
end;

if resType='R2' then begin
  KeyValue := '';
  If ROOMSShowModalAsMultiSelect(dmodule.pResCatId1,'',KeyValues,'0=0','') = mrOK Then  Begin
   for t := 1 to wordCount(KeyValues, [',']) do begin
     KeyValue := extractWord(t,KeyValues, [',']);
     If existsValue(replace(lbIds.Items.CommaText,',',';'), [';'], KeyValue)
      Then inc(dup)
      Else begin
       lbIds.Items.Add(KeyValue);
       lbNames.Items.Add( DModule.SingleValue(sql_ResCat1DESC+KeyValue) );
       i := lbNames.Items.Count-1;
       lbNames.Items.Move(i, 0);
       lbIds.Items.Move(i, 0);
       lbNames.ItemIndex := 0;
      end;
   end;
  End;
end;

 //BSelect.Enabled := lbNames.Items.Count >0;
 RefreshRowButtons;
 if dup = 1 then FFloatingMessage.showModal('Ten zasób ju¿ zosta³ wybrany')
 else if dup > 1 then FFloatingMessage.showModal('Te zasoby ju¿ zosta³y wybrane (' + IntToStr(dup) + ')');
end;

procedure TFListOrganizer.BitBtn1Click(Sender: TObject);
var InItems, OutItems, OutItems_dsp: String;
    t, len : integer;
    WordDelim : char;
    sqlS : string;
begin
  WordDelim := ';';
  InItems := replace(FListOrganizer.lbIds.Items.CommaText,',',';');
  OutItems := getChildsAndParents(InItems, '', true, false, false); {2026-12: only exclusions with print_exclusion='+', as the grid/WWW/ICS}
  //ConGroup.Text := getChildsAndParents(InItems, '', true, false, true);
  //conResCat0.Text := getChildsAndParents(InItems, '', true, false, true);
  //conResCat1.Text := getChildsAndParents(InItems, '', true, false, true);

  lbIds.Items.Clear;
  len := WordCount(OutItems,[WordDelim]);
  for t := 1 to len do begin
      lbIds.Items.Add( ExtractWord(t,OutItems ,[WordDelim]) );
  end;

  if resType ='L'  then sqlS := sql_LECDESC;
  if resType ='G'  then sqlS := sql_GRODESC;
  if resType ='R'  then sqlS := sql_ResCat0DESC;
  if resType ='R2' then sqlS := sql_ResCat1DESC;

  OutItems_dsp := FChange(OutItems, sqlS);

  lbNames.Items.Clear;
  len := WordCount(OutItems_dsp,[WordDelim]);
  for t := 1 to len do begin
      lbNames.Items.Add( ExtractWord(t,OutItems_dsp ,[WordDelim]) );
  end;

  RefreshRowButtons;
end;

procedure TFListOrganizer.BClearAndSelectClick(Sender: TObject);
begin
  lbNames.Items.Clear;
  lbIds.Items.Clear;
  BAddClick(Sender);
end;

procedure TFListOrganizer.BSaveListClick(Sender: TObject);
var i : integer;
    lines : TStringList;
begin
  if lbIds.Items.Count = 0 then begin
    SError('Lista jest pusta - nie ma czego zapisywaæ');
    Exit;
  end;
  if SaveDialog1.Execute then begin
    if not CanOverwriteFile( SaveDialog1.FileName ) then exit;
    lines := TStringList.Create;
    try
      for i := 0 to lbIds.Items.Count - 1 do
        lines.Add(lbIds.Items[i]);
      lines.SaveToFile(SaveDialog1.FileName);
    finally
      lines.Free;
    end;
  end;
end;

// reads back a list of ids saved by BSaveListClick, resolving each id's current display name
// the same way BAddClick does - and, per requirement, silently skipping any record the current
// user has no PLA row for (hasResourceAccess checks row existence, not ACCESS_TYPE's value).
procedure TFListOrganizer.BOpenListClick(Sender: TObject);
var skippedCount : integer;
    lines : TStringList;
begin
  if (resType <> 'L') and (resType <> 'G') and (resType <> 'R') and (resType <> 'R2') then Exit;

  if not OpenDialog1.Execute then Exit;

  lines := TStringList.Create;
  try
    lines.LoadFromFile(OpenDialog1.FileName);
    skippedCount := fillIds(lines);
  finally
    lines.Free;
  end;

  if skippedCount > 0 then
    SError('Pominiêto ' + IntToStr(skippedCount) + ' rekordów, do których nie masz dostêpu.');
end;

// lista od nowa z identyfikatorów (po jednym w wierszu): nazwy jak w BAddClick, bez rekordów, do których bie¿¹cy
// u¿ytkownik nie ma dostêpu (hasResourceAccess). Wynik: liczba pominiêtych
function TFListOrganizer.fillIds(ids : TStrings) : integer;
var i : integer;
    id, tableName, sqlS : string;
begin
  result := 0;
  tableName := '';
  sqlS := '';
  if resType = 'L'  then begin tableName := 'LECTURERS'; sqlS := sql_LECDESC; end;
  if resType = 'G'  then begin tableName := 'GROUPS';    sqlS := sql_GRODESC; end;
  if resType = 'R'  then begin tableName := 'ROOMS';     sqlS := sql_ResCat0DESC; end;
  if resType = 'R2' then begin tableName := 'ROOMS';     sqlS := sql_ResCat1DESC; end;

  lbNames.Items.Clear;
  lbIds.Items.Clear;
  if tableName <> '' then
    for i := 0 to ids.Count - 1 do begin
      id := Trim(ids[i]);
      if id = '' then continue;
      if not hasResourceAccess(tableName, id) then begin
        Inc(result);
        continue;
      end;
      lbIds.Items.Add(id);
      lbNames.Items.Add(DModule.SingleValue(sqlS + id));
    end;

  if lbNames.Items.Count > 0 then lbNames.ItemIndex := 0;
  RefreshRowButtons;
end;

procedure TFListOrganizer.NewLbNamesWndProc(var Message: TMessage);
begin
  OldLbNamesWndProc(Message);
  // przewiniêcie listy (tak¿e klawiatur¹) i zmiana rozmiaru - przyciski wierszy na nowe miejsca
  if (Message.Msg = WM_VSCROLL) or (Message.Msg = WM_MOUSEWHEEL) or (Message.Msg = WM_KEYDOWN) or (Message.Msg = WM_SIZE) then
    RefreshRowButtons;
end;

// 2026-12: przyciski wiersza wewn¹trz elementu listy, przy jego prawej krawêdzi - tak jak przyciski wewn¹trz pola
// CONLECTURER_value (FMain.embedRorButtons): ma³e, same ikony z podpowiedzi¹; od lewej: Rozk³ad, Usuñ z listy,
// Szczegó³y, Podsumowanie. Przyciski s¹ oknami (TBitBtn) - kontrolka graficzna (TSpeedButton) by³aby zamalowana
// przez listê. Lista ma styl WS_CLIPCHILDREN, ¿eby rysowanie elementów nie zamalowywa³o przycisków.
const
  RowBtnSize   = 24;
  RowBtnGap    = 2;
  RowBtnMargin = 4;
  RowBtnCount  = 4;

function TFListOrganizer.RowButtonsWidth : integer;
begin
  result := RowBtnCount * RowBtnSize + (RowBtnCount - 1) * RowBtnGap + RowBtnMargin * 2;
end;

// ikona podsumowania (25x26) jest za du¿a na przycisk wiersza - zmniejszana do 18 px (raz)
procedure fitGlyph(btn : TBitBtn);
const MaxSize = 18;
var bmp : TBitmap;
    w, h : integer;
begin
  if (btn.Glyph.Width <= MaxSize) and (btn.Glyph.Height <= MaxSize) then exit;
  if btn.Glyph.Width >= btn.Glyph.Height then begin
    w := MaxSize; h := (btn.Glyph.Height * MaxSize) div btn.Glyph.Width;
  end else begin
    h := MaxSize; w := (btn.Glyph.Width * MaxSize) div btn.Glyph.Height;
  end;
  bmp := TBitmap.Create;
  try
    bmp.PixelFormat := pf24bit;
    bmp.Width  := w;
    bmp.Height := h;
    SetStretchBltMode(bmp.Canvas.Handle, HALFTONE);
    SetBrushOrgEx(bmp.Canvas.Handle, 0, 0, nil);
    StretchBlt(bmp.Canvas.Handle, 0, 0, w, h, btn.Glyph.Canvas.Handle, 0, 0, btn.Glyph.Width, btn.Glyph.Height, SRCCOPY);
    btn.Glyph.Assign(bmp);
  finally
    bmp.Free;
  end;
end;

procedure TFListOrganizer.RefreshRowButtons;
var
  i, row, y, x, lastVisible : integer;

  function rowButton(glyphFrom : TBitBtn; const hint : string; onClickHandler : TNotifyEvent) : TBitBtn;
  begin
    result := TBitBtn.Create(lbNames);
    result.Parent   := lbNames;
    result.SetBounds(x, y, RowBtnSize, RowBtnSize);
    result.Glyph.Assign(glyphFrom.Glyph);
    result.Caption  := '';
    result.Hint     := hint;
    result.ShowHint := true;
    result.TabStop  := false;
    result.Tag      := i;
    result.OnClick  := onClickHandler;
    x := x + RowBtnSize + RowBtnGap;
  end;

begin
  for i := 0 to High(RowSetButtons) do begin
    RowSetButtons[i].Free;
    RowDelButtons[i].Free;
    RowDetailsButtons[i].Free;
    RowStatButtons[i].Free;
  end;
  SetLength(RowSetButtons, 0);
  SetLength(RowDelButtons, 0);
  SetLength(RowDetailsButtons, 0);
  SetLength(RowStatButtons, 0);

  // reordering a single item is meaningless - only show Up/Down once there is something to reorder
  BUp.Visible := lbNames.Items.Count > 1;
  BDown.Visible := lbNames.Items.Count > 1;

  if lbNames.Items.Count = 0 then Exit;

  if (GetWindowLong(lbNames.Handle, GWL_STYLE) and WS_CLIPCHILDREN) = 0 then
    SetWindowLong(lbNames.Handle, GWL_STYLE, GetWindowLong(lbNames.Handle, GWL_STYLE) or WS_CLIPCHILDREN);
  if not StatGlyphFitted then begin
    fitGlyph(BStatTpl);
    StatGlyphFitted := true;
  end;

  // tylko widoczne wiersze; tablice indeksowane numerem wiersza listy (puste pozycje - wiersze przewiniête)
  SetLength(RowSetButtons, 0);
  lastVisible := lbNames.TopIndex + (lbNames.ClientHeight div lbNames.ItemHeight);
  for i := lbNames.TopIndex to lastVisible do begin
    if (i < 0) or (i >= lbNames.Items.Count) then continue;
    row := i - lbNames.TopIndex;
    y := row * lbNames.ItemHeight + (lbNames.ItemHeight - RowBtnSize) div 2;
    if y + RowBtnSize > lbNames.ClientHeight then break;
    x := lbNames.ClientWidth - RowButtonsWidth + RowBtnMargin;

    SetLength(RowSetButtons,     Length(RowSetButtons) + 1);
    SetLength(RowDelButtons,     Length(RowSetButtons));
    SetLength(RowDetailsButtons, Length(RowSetButtons));
    SetLength(RowStatButtons,    Length(RowSetButtons));
    RowSetButtons[High(RowSetButtons)]         := rowButton(BSetPrimary, 'Rozk³ad',                RowSetPrimaryClick);
    RowDelButtons[High(RowDelButtons)]         := rowButton(BDelete,     'Usuñ z listy',           RowDeleteClick);
    RowDetailsButtons[High(RowDetailsButtons)] := rowButton(BDetailsTpl, 'Edytuj szczegó³y zasobu', RowDetailsClick);
    RowStatButtons[High(RowStatButtons)]       := rowButton(BStatTpl,    'Podsumowanie',           RowStatClick);
  end;
  lbNames.Invalidate; // tekst elementów - przyciêty przed przyciskami
end;

procedure TFListOrganizer.RowStatClick(Sender: TObject);
var idx : integer;
    recId : ShortString;
    statResType : string;
begin
  idx := TBitBtn(Sender).Tag;
  recId := lbIds.Items[idx];
  statResType := resType;
  if statResType = 'R2' then statResType := 'R'; // OpenFGrouping has no separate ResCat1 bucket - R is the closest match
  Fmain.OpenFGrouping(statResType, recId);
end;

procedure TFListOrganizer.RowSetPrimaryClick(Sender: TObject);
begin
  lbNames.ItemIndex := TBitBtn(Sender).Tag;
  lbNamesDblClick(Sender);
end;

procedure TFListOrganizer.RowDeleteClick(Sender: TObject);
begin
  lbNames.ItemIndex := TBitBtn(Sender).Tag;
  PostMessage(Handle, WM_USER + 100, 0, 0);
end;

procedure TFListOrganizer.RowDetailsClick(Sender: TObject);
var recId : ShortString;
    idx   : integer;
begin
  idx := TBitBtn(Sender).Tag;
  recId := lbIds.Items[idx];

  if resType = 'L'  then LECTURERSShowModalAsSingleRecord(AEdit, recId);
  if resType = 'G'  then GROUPSShowModalAsSingleRecord(AEdit, recId);
  if (resType = 'R') or (resType = 'R2') then ROOMSShowModalAsSingleRecord(AEdit, recId);

  if resType ='L'  then lbNames.Items[idx] := DModule.SingleValue(sql_LECDESC+recId);
  if resType ='G'  then lbNames.Items[idx] := DModule.SingleValue(sql_GRODESC+recId);
  if resType ='R'  then lbNames.Items[idx] := DModule.SingleValue(sql_ResCat0DESC+recId);
  if resType ='R2' then lbNames.Items[idx] := DModule.SingleValue(sql_ResCat1DESC+recId);
end;

procedure TFListOrganizer.WMRowDelete(var Msg: TMessage);
begin
  BDeleteClick(Self);
end;

// ---------------------------------------------------------------------------------------------------------------
// 2026-12: zak³adki organizera (tcLists) - 10 list dla ka¿dego rodzaju zasobu (L, G, R, R2).
// Rejestr: HKCU\SOFTWARE\Software Factory\<program>\Organizer\<rodzaj>:
//   Name1..Name10 - nazwy list (domyœlnie numer), Order - kolejnoœæ zak³adek (numery list po przecinku),
//   List1..List10 - identyfikatory list (po œredniku), Active - lista bie¿¹ca.
// D³ugie wartoœci - bezpoœrednio przez TRegistry (SetSystemParam przyjmuje najwy¿ej 255 znaków).
// ---------------------------------------------------------------------------------------------------------------
function TFListOrganizer.regKey : string;
var appName : string;
begin
  appName := searchAndReplace(lowercase(extractFileName(Application.ExeName)), '.exe', '');
  result := 'SOFTWARE\Software Factory\' + appName + '\Organizer\' + resType;
end;

function TFListOrganizer.regRead(const name, defValue : string) : string;
var r : TRegistry;
begin
  result := defValue;
  r := TRegistry.Create;
  try
    r.RootKey := HKEY_CURRENT_USER;
    if r.OpenKey(regKey, false) and r.ValueExists(name) then result := r.ReadString(name);
  finally
    r.Free;
  end;
end;

procedure TFListOrganizer.regWrite(const name, value : string);
var r : TRegistry;
begin
  r := TRegistry.Create;
  try
    r.RootKey := HKEY_CURRENT_USER;
    if r.OpenKey(regKey, true) then r.WriteString(name, value);
  finally
    r.Free;
  end;
end;

procedure TFListOrganizer.loadTabs;
var order : string;
    t, slot : integer;
    used : array[1..OrganizerTabCount] of boolean;
    valid : boolean;
begin
  // kolejnoœæ: ka¿da lista dok³adnie raz, inaczej domyœlna 1..10
  order := regRead('Order', '');
  valid := WordCount(order, [',']) = OrganizerTabCount;
  for t := 1 to OrganizerTabCount do used[t] := false;
  if valid then
    for t := 0 to OrganizerTabCount - 1 do begin
      slot := StrToIntDef(ExtractWord(t + 1, order, [',']), 0);
      if (slot < 1) or (slot > OrganizerTabCount) or used[slot] then begin valid := false; break; end;
      used[slot] := true;
      TabSlots[t] := slot;
    end;
  if not valid then
    for t := 0 to OrganizerTabCount - 1 do TabSlots[t] := t + 1;

  for slot := 1 to OrganizerTabCount do
    TabNames[slot] := nvl(regRead('Name' + IntToStr(slot), ''), IntToStr(slot));

  ActiveSlot := StrToIntDef(regRead('Active', '1'), 1);
  if (ActiveSlot < 1) or (ActiveSlot > OrganizerTabCount) then ActiveSlot := 1;
  OpenedSlot := ActiveSlot;

  tcLists.Tabs.BeginUpdate;
  try
    tcLists.Tabs.Clear;
    for t := 0 to OrganizerTabCount - 1 do tcLists.Tabs.Add(TabNames[TabSlots[t]]);
  finally
    tcLists.Tabs.EndUpdate;
  end;
  for t := 0 to OrganizerTabCount - 1 do
    if TabSlots[t] = ActiveSlot then tcLists.TabIndex := t;
  DragTabFrom := -1;
  DragTabOn := false;
end;

procedure TFListOrganizer.saveTabOrder;
var t : integer;
    order : string;
begin
  order := '';
  for t := 0 to OrganizerTabCount - 1 do order := merge(order, IntToStr(TabSlots[t]), ',');
  regWrite('Order', order);
end;

procedure TFListOrganizer.storeList(slot : integer);
begin
  if (slot < 1) or (slot > OrganizerTabCount) then exit;
  regWrite('List' + IntToStr(slot), replace(lbIds.Items.CommaText, ',', ';'));
end;

procedure TFListOrganizer.loadList(slot : integer);
var ids : TStringList;
    s : string;
    t, skippedCount : integer;
begin
  s := regRead('List' + IntToStr(slot), '');
  ids := TStringList.Create;
  try
    for t := 1 to WordCount(s, [';']) do ids.Add(ExtractWord(t, s, [';']));
    skippedCount := fillIds(ids);
  finally
    ids.Free;
  end;
  if skippedCount > 0 then
    SError('Pominiêto ' + IntToStr(skippedCount) + ' rekordów, do których nie masz dostêpu.');
end;

// numer zak³adki pod punktem (wspó³rzêdne kontrolki); -1 - poza zak³adkami
function TFListOrganizer.tabAt(X, Y : integer) : integer;
var hti : TTCHitTestInfo;
begin
  hti.pt.x  := X;
  hti.pt.y  := Y;
  hti.flags := 0;
  result := SendMessage(tcLists.Handle, TCM_HITTEST, 0, LPARAM(@hti));
end;

// prze³¹czenie zak³adki: lista opuszczanej zak³adki zapisywana, potem wczytywana lista wybranej (jak Otwórz)
procedure TFListOrganizer.tcListsChanging(Sender: TObject; var AllowChange: Boolean);
begin
  storeList(ActiveSlot);
end;

procedure TFListOrganizer.tcListsChange(Sender: TObject);
begin
  if tcLists.TabIndex < 0 then exit;
  ActiveSlot := TabSlots[tcLists.TabIndex];
  loadList(ActiveSlot);
end;

// dwuklik - zmiana nazwy zak³adki (pusta nazwa - z powrotem numer); przytrzymanie i przeci¹gniêcie - zmiana kolejnoœci
procedure TFListOrganizer.tcListsMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var i, slot : integer;
    s : string;
begin
  if Button <> mbLeft then exit;
  i := tabAt(X, Y);
  if ssDouble in Shift then begin
    DragTabFrom := -1;
    DragTabOn := false;
    if i < 0 then exit;
    slot := TabSlots[i];
    s := TabNames[slot];
    if not InputQuery('Nazwa zak³adki', 'Nazwa listy (pusta - numer ' + IntToStr(slot) + '):', s) then exit;
    s := Trim(StringReplace(s, ',', ' ', [rfReplaceAll]));
    if s = '' then s := IntToStr(slot);
    TabNames[slot] := s;
    tcLists.Tabs[i] := s;
    if s = IntToStr(slot) then regWrite('Name' + IntToStr(slot), '')
                          else regWrite('Name' + IntToStr(slot), s);
    exit;
  end;
  DragTabFrom := i;
  DragTabOn := false;
  DragTabStart.x := X;
  DragTabStart.y := Y;
end;

procedure TFListOrganizer.tcListsMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
begin
  if (DragTabFrom < 0) or not (ssLeft in Shift) then exit;
  if not DragTabOn and (Abs(X - DragTabStart.x) > 5) then begin
    DragTabOn := true;
    SetCapture(tcLists.Handle); // puszczenie przycisku tak¿e poza zak³adkami
    tcLists.Cursor := crDrag;
  end;
end;

procedure TFListOrganizer.tcListsMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var target, t, slot : integer;
begin
  if not DragTabOn then begin DragTabFrom := -1; exit; end;
  DragTabOn := false;
  ReleaseCapture;
  tcLists.Cursor := crDefault;
  target := tabAt(X, Y);
  // za ostatni¹ zak³adk¹ / przed pierwsz¹ - na koniec / na pocz¹tek
  if target < 0 then begin
    if X < 0 then target := 0
    else if (Y >= 0) and (Y < tcLists.Height) then target := tcLists.Tabs.Count - 1;
  end;
  if (target < 0) or (target = DragTabFrom) or (DragTabFrom < 0) then begin DragTabFrom := -1; exit; end;

  slot := TabSlots[DragTabFrom];
  if target > DragTabFrom then
    for t := DragTabFrom to target - 1 do TabSlots[t] := TabSlots[t + 1]
  else
    for t := DragTabFrom downto target + 1 do TabSlots[t] := TabSlots[t - 1];
  TabSlots[target] := slot;
  tcLists.Tabs.Move(DragTabFrom, target);
  // bie¿¹ca zostaje ta sama lista (ustawienie TabIndex nie wywo³uje OnChange)
  for t := 0 to OrganizerTabCount - 1 do
    if TabSlots[t] = ActiveSlot then tcLists.TabIndex := t;
  saveTabOrder;
  DragTabFrom := -1;
end;

end.

