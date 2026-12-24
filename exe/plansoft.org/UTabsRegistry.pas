unit UTabsRegistry;

// 2026-12: zak³adki 1..N zapamiêtywane w rejestrze - jak zak³adki organizera (UFListOrganizer):
//   klikniêcie - prze³¹czenie (OnLeave dla opuszczanej, OnEnter dla wybranej), dwuklik - zmiana nazwy
//   (pusta - z powrotem numer), przeci¹gniêcie mysz¹ - zmiana kolejnoœci (jak w Notepad++).
// Rejestr: HKCU\SOFTWARE\Software Factory\<program>\<podklucz>: Name1..NameN, Order (numery po przecinku),
// Active, a tak¿e dowolne wartoœci u¿ytkownika zak³adek (ReadValue / WriteValue - bez limitu 255 znaków).
// Numer zak³adki (slot) nie zmienia siê przy zmianie kolejnoœci - to klucz jej danych w rejestrze.

interface

uses Windows, Messages, SysUtils, Classes, Controls, ComCtrls;

type
  TSlotEvent = procedure(slot : integer) of object;

  TRegistryTabs = class
  private
    FTabs      : TTabControl;
    FKey       : string;
    FCount     : integer;
    FSlots     : array of integer; // pozycja zak³adki -> slot (1..N)
    FNames     : array of string;  // slot -> nazwa (indeks 0 nieu¿ywany)
    FActive    : integer;
    FDragFrom  : integer;
    FDragOn    : boolean;
    FDragStart : TPoint;
    FOnLeave   : TSlotEvent;
    FOnEnter   : TSlotEvent;
    FOnMouseMoveExtra : TNotifyEvent;
    function  tabAt(X, Y : integer) : integer;
    procedure saveOrder;
    procedure selectActive;
    procedure TabsChanging(Sender: TObject; var AllowChange: Boolean);
    procedure TabsChange(Sender: TObject);
    procedure TabsMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure TabsMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure TabsMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
  public
    constructor Create(aTabs : TTabControl; const aSubKey : string; aCount : integer);
    procedure Load;  // nazwy, kolejnoœæ i bie¿¹ca zak³adka z rejestru; zak³adki od nowa (bez OnEnter)
    function  ReadValue(const name, defValue : string) : string;
    procedure WriteValue(const name, value : string);
    property  Active : integer read FActive;
    property  OnLeave : TSlotEvent read FOnLeave write FOnLeave;
    property  OnEnter : TSlotEvent read FOnEnter write FOnEnter;
    property  OnMouseMoveExtra : TNotifyEvent read FOnMouseMoveExtra write FOnMouseMoveExtra;
  end;

implementation

uses Forms, Dialogs, Registry, CommCtrl, UUtilityParent;

constructor TRegistryTabs.Create(aTabs : TTabControl; const aSubKey : string; aCount : integer);
var appName : string;
begin
  inherited Create;
  FTabs  := aTabs;
  FCount := aCount;
  appName := searchAndReplace(lowercase(extractFileName(Application.ExeName)), '.exe', '');
  FKey   := 'SOFTWARE\Software Factory\' + appName + '\' + aSubKey;
  SetLength(FSlots, FCount);
  SetLength(FNames, FCount + 1);
  FActive   := 1;
  FDragFrom := -1;
  FTabs.OnChanging  := TabsChanging;
  FTabs.OnChange    := TabsChange;
  FTabs.OnMouseDown := TabsMouseDown;
  FTabs.OnMouseMove := TabsMouseMove;
  FTabs.OnMouseUp   := TabsMouseUp;
end;

function TRegistryTabs.ReadValue(const name, defValue : string) : string;
var r : TRegistry;
begin
  result := defValue;
  r := TRegistry.Create;
  try
    r.RootKey := HKEY_CURRENT_USER;
    if r.OpenKey(FKey, false) and r.ValueExists(name) then result := r.ReadString(name);
  finally
    r.Free;
  end;
end;

procedure TRegistryTabs.WriteValue(const name, value : string);
var r : TRegistry;
begin
  r := TRegistry.Create;
  try
    r.RootKey := HKEY_CURRENT_USER;
    if r.OpenKey(FKey, true) then r.WriteString(name, value);
  finally
    r.Free;
  end;
end;

procedure TRegistryTabs.Load;
var order : string;
    t, slot : integer;
    used : array of boolean;
    valid : boolean;
begin
  // kolejnoœæ: ka¿dy slot dok³adnie raz, inaczej domyœlna 1..N
  order := ReadValue('Order', '');
  valid := WordCount(order, [',']) = FCount;
  SetLength(used, FCount + 1);
  for t := 0 to FCount do used[t] := false;
  if valid then
    for t := 0 to FCount - 1 do begin
      slot := StrToIntDef(ExtractWord(t + 1, order, [',']), 0);
      if (slot < 1) or (slot > FCount) or used[slot] then begin valid := false; break; end;
      used[slot] := true;
      FSlots[t] := slot;
    end;
  if not valid then
    for t := 0 to FCount - 1 do FSlots[t] := t + 1;

  for slot := 1 to FCount do
    FNames[slot] := nvl(ReadValue('Name' + IntToStr(slot), ''), IntToStr(slot));

  FActive := StrToIntDef(ReadValue('Active', '1'), 1);
  if (FActive < 1) or (FActive > FCount) then FActive := 1;

  FTabs.Tabs.BeginUpdate;
  try
    FTabs.Tabs.Clear;
    for t := 0 to FCount - 1 do FTabs.Tabs.Add(FNames[FSlots[t]]);
  finally
    FTabs.Tabs.EndUpdate;
  end;
  selectActive;
  FDragFrom := -1;
  FDragOn := false;
end;

// zak³adka bie¿¹cego slotu zaznaczona (ustawienie TabIndex nie wywo³uje OnChange)
procedure TRegistryTabs.selectActive;
var t : integer;
begin
  for t := 0 to FCount - 1 do
    if FSlots[t] = FActive then FTabs.TabIndex := t;
end;

procedure TRegistryTabs.saveOrder;
var t : integer;
    order : string;
begin
  order := '';
  for t := 0 to FCount - 1 do order := merge(order, IntToStr(FSlots[t]), ',');
  WriteValue('Order', order);
end;

// numer zak³adki pod punktem (wspó³rzêdne kontrolki); -1 - poza zak³adkami
function TRegistryTabs.tabAt(X, Y : integer) : integer;
var hti : TTCHitTestInfo;
begin
  hti.pt.x  := X;
  hti.pt.y  := Y;
  hti.flags := 0;
  result := SendMessage(FTabs.Handle, TCM_HITTEST, 0, LPARAM(@hti));
end;

procedure TRegistryTabs.TabsChanging(Sender: TObject; var AllowChange: Boolean);
begin
  if Assigned(FOnLeave) then FOnLeave(FActive);
end;

procedure TRegistryTabs.TabsChange(Sender: TObject);
begin
  if FTabs.TabIndex < 0 then exit;
  FActive := FSlots[FTabs.TabIndex];
  WriteValue('Active', IntToStr(FActive));
  if Assigned(FOnEnter) then FOnEnter(FActive);
end;

procedure TRegistryTabs.TabsMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var i, slot : integer;
    s : string;
begin
  if Button <> mbLeft then exit;
  i := tabAt(X, Y);
  if ssDouble in Shift then begin
    FDragFrom := -1;
    FDragOn := false;
    if i < 0 then exit;
    slot := FSlots[i];
    s := FNames[slot];
    if not InputQuery('Nazwa zak³adki', 'Nazwa zak³adki (pusta - numer ' + IntToStr(slot) + '):', s) then exit;
    s := Trim(StringReplace(s, ',', ' ', [rfReplaceAll]));
    if s = '' then s := IntToStr(slot);
    FNames[slot] := s;
    FTabs.Tabs[i] := s;
    if s = IntToStr(slot) then WriteValue('Name' + IntToStr(slot), '')
                          else WriteValue('Name' + IntToStr(slot), s);
    exit;
  end;
  FDragFrom := i;
  FDragOn := false;
  FDragStart.x := X;
  FDragStart.y := Y;
end;

procedure TRegistryTabs.TabsMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
begin
  if Assigned(FOnMouseMoveExtra) then FOnMouseMoveExtra(Sender);
  if (FDragFrom < 0) or not (ssLeft in Shift) then exit;
  if not FDragOn and (Abs(X - FDragStart.x) > 5) then begin
    FDragOn := true;
    SetCapture(FTabs.Handle); // puszczenie przycisku tak¿e poza zak³adkami
    FTabs.Cursor := crDrag;
  end;
end;

procedure TRegistryTabs.TabsMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var target, t, slot : integer;
begin
  if not FDragOn then begin FDragFrom := -1; exit; end;
  FDragOn := false;
  ReleaseCapture;
  FTabs.Cursor := crDefault;
  target := tabAt(X, Y);
  // za ostatni¹ zak³adk¹ / przed pierwsz¹ - na koniec / na pocz¹tek
  if target < 0 then begin
    if X < 0 then target := 0
    else if (Y >= 0) and (Y < FTabs.Height) then target := FTabs.Tabs.Count - 1;
  end;
  if (target < 0) or (target = FDragFrom) or (FDragFrom < 0) then begin FDragFrom := -1; exit; end;

  slot := FSlots[FDragFrom];
  if target > FDragFrom then
    for t := FDragFrom to target - 1 do FSlots[t] := FSlots[t + 1]
  else
    for t := FDragFrom downto target + 1 do FSlots[t] := FSlots[t - 1];
  FSlots[target] := slot;
  FTabs.Tabs.Move(FDragFrom, target);
  selectActive; // bie¿¹ca zostaje ta sama zak³adka
  saveOrder;
  FDragFrom := -1;
end;

end.
