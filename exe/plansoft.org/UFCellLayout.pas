unit UFCellLayout;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ComCtrls, ExtCtrls, Buttons, UFMain, UFormConfig, UCommon, UTabsRegistry;

const
  CellLayoutTabCount = 8; // 2026-12: zak³adki uk³adów komórki (jak zak³adki organizera); 8 - wiêcej nie mieœci siê w oknie

type
  TFCellLayout = class(TFormConfig)
    GroupBox2: TGroupBox;
    selectFill: TSpeedButton;
    CellColor: TComboBox;
    GroupBox1: TGroupBox;
    Image1: TImage;
    BCellReset: TSpeedButton;
    BCellFont: TSpeedButton;
    ForcedCellHeight: TTrackBar;
    ForceCellWidth: TCheckBox;
    ForcedCellWidth: TTrackBar;
    ForceCellHeight: TCheckBox;
    descriptions: TGroupBox;
    D1: TComboBox;
    D2: TComboBox;
    D3: TComboBox;
    D4: TComboBox;
    D5: TComboBox;
    Shape1: TShape;
    cellTimer: TTimer;
    D6: TComboBox;
    D7: TComboBox;
    D8: TComboBox;
    HideTheSameDesc: TCheckBox;
    OneLineDesc: TCheckBox;
    tcLayouts: TTabControl; // 2026-12: zak³adki 1..8 - osobne uk³ady komórki (UTabsRegistry), zapis w rejestrze
    procedure FormCreate(Sender: TObject);
    procedure cellTimerTimer(Sender: TObject);
    procedure CellColorChange(Sender: TObject);
    procedure selectFillClick(Sender: TObject);
    procedure D1Change(Sender: TObject);
    procedure ForceCellWidthClick(Sender: TObject);
    procedure ForcedCellWidthChange(Sender: TObject);
    procedure ForcedCellHeightChange(Sender: TObject);
    procedure ForceCellHeightClick(Sender: TObject);
    procedure BCellResetClick(Sender: TObject);
    procedure BCellFontClick(Sender: TObject);
    procedure Image1Click(Sender: TObject);
    procedure GroupBox1MouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure GroupBox2MouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure descriptionsMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure HideTheSameDescClick(Sender: TObject);
    procedure OneLineDescClick(Sender: TObject);
  private
    Tabs     : TRegistryTabs;
    Applying : boolean; // ustawianie kontrolek z zak³adki - bez zapisu i bez odœwie¿ania siatki przy ka¿dej zmianie
    function  layoutText : string;
    function  defaultLayoutText : string;
    procedure applyLayoutText(const s : string);
    procedure saveCurrent;
    procedure tabEnter(slot : integer);
    procedure tabLeave(slot : integer);
    procedure tabsMouseMove(Sender : TObject);
  public
    displayFlag : boolean;
    hideDelay : integer;
    procedure displayCellLayout(immediate : boolean);
    procedure hideCellLayout(immediate : boolean);
    procedure setupWindow;
    procedure refreshLayout;
    procedure initTabs;       // po zbudowaniu list (buildMenu): zak³adki z rejestru i uk³ad bie¿¹cej zak³adki
    procedure applyActiveTab; // uk³ad bie¿¹cej zak³adki (np. po wczytaniu pulpitu - zak³adki maj¹ pierwszeñstwo)
  end;

var
  FCellLayout: TFCellLayout;

implementation

uses UUtilityParent, DM, UFProgramSettings;


{$R *.dfm}

{ TFCellLayout }

procedure TFCellLayout.setupWindow;
var point : tpoint;
begin
 Point.x := 0;
 Point.y := fmain.BShowCellLayout.Height;
 Point   := fmain.BShowCellLayout.ClientToScreen(Point);
 Left := point.X - (fcellLayout.Width div 2);
 if Left < 0 then Left := 0;
 Top  := point.Y;
 show;
end;

procedure TFCellLayout.FormCreate(Sender: TObject);
begin
  displayFlag := false;
  self.AlphaBlendValue := 0;
  self.AlphaBlend := true;
  // 2026-12: "W jednej linii" i pozosta³e ustawienia - w zak³adkach (initTabs), nie w parametrze CellLayout.OneLine
end;

procedure TFCellLayout.cellTimerTimer(Sender: TObject);

 function min(v1,v2:integer):integer;
 begin
  if v1 < v2 then result := v1 else result := v2;
 end;
 function max(v1,v2:integer):integer;
 begin
  if v1 < v2 then result := v2 else result := v1;
 end;

 var newAlpha : integer;

begin
  With FCellLayout do begin
      if displayFlag then begin
          if not Visible then setupWindow;
          if AlphaBlendValue < 255 then begin
              newAlpha := min(AlphaBlendValue + 20,255);
              AlphaBlendValue := newAlpha;
          end
          else begin
              cellTimer.Enabled := false;
          end;
      end;
      if not displayFlag then begin
        if hideDelay > 0 then begin
            hideDelay := hideDelay -1;
            exit;
        end;
        If AlphaBlendValue > 0
          then AlphaBlendValue := max(AlphaBlendValue - 20,0)
          else begin
            hide;
            cellTimer.Enabled := false;
          end;
      end;
  End;
end;

procedure TFCellLayout.CellColorChange(Sender: TObject);
begin
 if Applying then exit;
 saveCurrent;
 Fmain.ColoringChange(sender);
end;

procedure TFCellLayout.selectFillClick(Sender: TObject);
begin
 fmain.bdelpopupClick(sender);
end;

procedure TFCellLayout.D1Change(Sender: TObject);
begin
 if Applying then exit;
 refreshLayout;
 saveCurrent; // po refreshLayout - opisy ju¿ przesuniête (bez pustych miejsc)
end;


procedure TFCellLayout.ForcedCellWidthChange(Sender: TObject);
begin
 if Applying then exit;
 saveCurrent;
 if fmain.CanBuildCalendar then
   fmain.refreshGrid;
end;

procedure TFCellLayout.ForcedCellHeightChange(Sender: TObject);
begin
 if Applying then exit;
 saveCurrent;
 if fmain.CanBuildCalendar then
   fmain.refreshGrid;
end;

procedure TFCellLayout.ForceCellWidthClick(Sender: TObject);
begin
 if Applying then exit;
 saveCurrent;
 refreshLayout;
end;

procedure TFCellLayout.ForceCellHeightClick(Sender: TObject);
begin
 if Applying then exit;
 saveCurrent;
 refreshLayout;
end;

procedure TFCellLayout.BCellResetClick(Sender: TObject);
begin
 fmain.BCellResetClick(sender);
end;

procedure TFCellLayout.BCellFontClick(Sender: TObject);
begin
 fmain.BCellFontClick(nil);
end;

procedure TFCellLayout.Image1Click(Sender: TObject);
begin
 fmain.Image1Click(sender);
end;

procedure TFCellLayout.GroupBox1MouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: Integer);
begin
  displayCellLayout(false);
end;

procedure TFCellLayout.GroupBox2MouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: Integer);
begin
  displayCellLayout(false);
end;

procedure TFCellLayout.descriptionsMouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: Integer);
begin
  displayCellLayout(false);
end;

procedure TFCellLayout.displayCellLayout(immediate : boolean);
begin
  displayFlag := true;
  if (Visible) and (AlphaBlendValue=255) then exit;
  //window is in state "not visible and AlphaBlendValue=255" when modal window was displayed
  if not visible then AlphaBlendValue := 0;
  if immediate then begin
    AlphaBlendValue:=255;
    cellTimerTimer(self);
  end;
  cellTimer.Enabled := true;
end;

procedure TFCellLayout.hideCellLayout(immediate : boolean);
begin
  displayFlag := false;
  if not Visible then exit;
  if immediate then begin
    hideDelay :=0;
    AlphaBlendValue:=0;
    cellTimerTimer(self);
  end else
  if AlphaBlendValue=255 then hideDelay := (255 div 20);
  cellTimer.Enabled := true;
end;

procedure TFCellLayout.FormClose(Sender: TObject;
  var Action: TCloseAction);
begin
  inherited;
 {.}
end;

procedure TFCellLayout.refreshLayout;
begin
 With FMain do begin
	 If getCode(D1) = 'NONE' Then Begin D1.ItemIndex := D2.ItemIndex; D2.ItemIndex := getItemIndex(D2, 'NONE'); End;
	 If getCode(D2) = 'NONE' Then Begin D2.ItemIndex := D3.ItemIndex; D3.ItemIndex := getItemIndex(D3, 'NONE'); End;
	 If getCode(D3) = 'NONE' Then Begin D3.ItemIndex := D4.ItemIndex; D4.ItemIndex := getItemIndex(D4, 'NONE'); End;
	 If getCode(D4) = 'NONE' Then Begin D4.ItemIndex := D5.ItemIndex; D5.ItemIndex := getItemIndex(D5, 'NONE'); End;
	 If getCode(D5) = 'NONE' Then Begin D5.ItemIndex := D6.ItemIndex; D6.ItemIndex := getItemIndex(D6, 'NONE'); End;
	 If getCode(D6) = 'NONE' Then Begin D6.ItemIndex := D7.ItemIndex; D7.ItemIndex := getItemIndex(D7, 'NONE'); End;
	 If getCode(D7) = 'NONE' Then Begin D7.ItemIndex := D8.ItemIndex; D8.ItemIndex := getItemIndex(D8, 'NONE'); End;

	 D2.Visible := D1.ItemIndex <> getItemIndex(D1, 'NONE');
	 D3.Visible := D2.ItemIndex <> getItemIndex(D2, 'NONE');
	 D4.Visible := D3.ItemIndex <> getItemIndex(D3, 'NONE');
	 D5.Visible := D4.ItemIndex <> getItemIndex(D4, 'NONE');
	 D6.Visible := D5.ItemIndex <> getItemIndex(D5, 'NONE');
	 D7.Visible := D6.ItemIndex <> getItemIndex(D6, 'NONE');
	 D8.Visible := D7.ItemIndex <> getItemIndex(D7, 'NONE');

   FcellLayout.ForcedCellHeight.Visible := FcellLayout.ForceCellHeight.Checked;
   FcellLayout.ForcedCellWidth.Visible  := FcellLayout.ForceCellWidth.Checked;

   If CanShow Then Begin
     RefreshGrid;
   End;

 end;

end;

procedure TFCellLayout.HideTheSameDescClick(Sender: TObject);
begin
 if Applying then exit;
 saveCurrent;
 refreshLayout;
end;

procedure TFCellLayout.OneLineDescClick(Sender: TObject);
begin
 if Applying then exit;
 saveCurrent;
 refreshLayout;
end;

// ---------------------------------------------------------------------------------------------------------------
// 2026-12: zak³adki uk³adów komórki (tcLayouts, UTabsRegistry) - jak zak³adki organizera: klikniêcie - prze³¹czenie
// uk³adu, dwuklik - nazwa, przeci¹gniêcie - kolejnoœæ. Rejestr: HKCU\SOFTWARE\Software Factory\<program>\CellLayout,
// uk³ad zak³adki: LayoutN = 'COLOR=kod|D=kod1,kod2,...|HIDE=+|ONELINE=-|FW=-|FH=-|FWV=5|FHV=5' (kody pozycji list,
// nie numery - numery zale¿¹ od liczby kategorii zasobów). Ka¿da zmiana w oknie zapisuje siê w bie¿¹cej zak³adce.
// Zak³adka bez zapisanego uk³adu - uk³ad domyœlny (defaultLayoutText), taki sam dla wszystkich zak³adek.
// Zak³adki maj¹ pierwszeñstwo przed ustawieniami komórki zapisanymi w pulpicie.
// ---------------------------------------------------------------------------------------------------------------

function codeOf(cb : TComboBox) : string;
begin
  result := '';
  if (cb.ItemIndex < 0) or (cb.Items.Objects[cb.ItemIndex] = nil) then exit;
  result := getCode(cb);
end;

function boolText(b : boolean) : string;
begin
  if b then result := '+' else result := '-';
end;

function TFCellLayout.layoutText : string;
var d : array[1..8] of TComboBox;
    i : integer;
    codes : string;
begin
  d[1] := D1; d[2] := D2; d[3] := D3; d[4] := D4; d[5] := D5; d[6] := D6; d[7] := D7; d[8] := D8;
  codes := '';
  for i := 1 to 8 do begin
    if codeOf(d[i]) = 'NONE' then break;
    codes := merge(codes, codeOf(d[i]), ',');
  end;
  result := 'COLOR=' + codeOf(CellColor) + '|D=' + codes +
            '|HIDE=' + boolText(HideTheSameDesc.Checked) + '|ONELINE=' + boolText(OneLineDesc.Checked) +
            '|FW=' + boolText(ForceCellWidth.Checked) + '|FH=' + boolText(ForceCellHeight.Checked) +
            '|FWV=' + IntToStr(ForcedCellWidth.Position) + '|FHV=' + IntToStr(ForcedCellHeight.Position);
end;

// domyœlny uk³ad: kolorowanie - przedmiot; opisy: przedmiot + forma (skrót), wyk³adowca (skrót), grupa, sala,
// informacja dla studentów; ukryj takie same opisy - tak; w jednej linii - nie; sta³a szerokoœæ / wysokoœæ - nie
function TFCellLayout.defaultLayoutText : string;
var room, info, s : string;
    i, n : integer;
begin
  // sala: kategoria zasobów sal (RESOURCE_CATEGORY_ID0), a gdy jej nie ma na liœcie - pozycja o nazwie "Sal...",
  // w ostatecznoœci "Zasoby - wszystkie"
  room := '';
  if getItemIndex(D1, dmodule.pResCatId0) >= 0 then room := dmodule.pResCatId0;
  if room = '' then
    for i := 0 to D1.Items.Count - 1 do
      if (D1.Items.Objects[i] <> nil) and (Pos('SAL', AnsiUpperCase(D1.Items[i])) = 1) then begin
        room := getCode(D1, i);
        break;
      end;
  if room = '' then room := 'ALL_RES';
  // informacja dla studentów: opis zajêæ (DESC1..4), którego nazwa zawiera "info" albo "student"
  info := '';
  for n := 1 to 4 do begin
    s := AnsiUpperCase(FProgramSettings.getClassDescPlural(n));
    if (info = '') and (s <> '') and ((Pos('INFO', s) > 0) or (Pos('STUDENT', s) > 0)) then info := 'DESC' + IntToStr(n);
  end;
  result := 'COLOR=S|D=SF,L,G,' + room;
  if info <> '' then result := result + ',' + info;
  result := result + '|HIDE=+|ONELINE=-|FW=-|FH=-|FWV=5|FHV=5';
end;

procedure TFCellLayout.applyLayoutText(const s : string);
var d : array[1..8] of TComboBox;
    i, idx : integer;
    codes : string;

  function value(const name, defValue : string) : string;
  var t : integer;
      part : string;
  begin
    result := defValue;
    for t := 1 to WordCount(s, ['|']) do begin
      part := ExtractWord(t, s, ['|']);
      if Copy(part, 1, Length(name) + 1) = name + '=' then begin
        result := Copy(part, Length(name) + 2, MaxInt);
        exit;
      end;
    end;
  end;

begin
  d[1] := D1; d[2] := D2; d[3] := D3; d[4] := D4; d[5] := D5; d[6] := D6; d[7] := D7; d[8] := D8;
  Applying := true;
  try
    idx := getItemIndex(CellColor, value('COLOR', 'S'));
    if idx >= 0 then CellColor.ItemIndex := idx;
    codes := value('D', '');
    for i := 1 to 8 do begin
      idx := -1;
      if i <= WordCount(codes, [',']) then idx := getItemIndex(d[i], ExtractWord(i, codes, [',']));
      if idx < 0 then idx := getItemIndex(d[i], 'NONE');
      d[i].ItemIndex := idx;
    end;
    HideTheSameDesc.Checked := value('HIDE', '+') = '+';
    OneLineDesc.Checked     := value('ONELINE', '-') = '+';
    ForceCellWidth.Checked  := value('FW', '-') = '+';
    ForceCellHeight.Checked := value('FH', '-') = '+';
    ForcedCellWidth.Position  := StrToIntDef(value('FWV', '5'), 5);
    ForcedCellHeight.Position := StrToIntDef(value('FHV', '5'), 5);
  finally
    Applying := false;
  end;
end;

procedure TFCellLayout.saveCurrent;
begin
  if (Tabs = nil) or Applying then exit;
  Tabs.WriteValue('Layout' + IntToStr(Tabs.Active), layoutText);
end;

procedure TFCellLayout.initTabs;
begin
  if Tabs = nil then begin
    Tabs := TRegistryTabs.Create(tcLayouts, 'CellLayout', CellLayoutTabCount);
    Tabs.OnEnter := tabEnter;
    Tabs.OnLeave := tabLeave;
    Tabs.OnMouseMoveExtra := tabsMouseMove;
  end;
  Tabs.Load;
  applyActiveTab;
end;

procedure TFCellLayout.applyActiveTab;
begin
  if Tabs = nil then exit;
  applyLayoutText(Tabs.ReadValue('Layout' + IntToStr(Tabs.Active), defaultLayoutText));
end;

procedure TFCellLayout.tabLeave(slot : integer);
begin
  saveCurrent;
end;

procedure TFCellLayout.tabEnter(slot : integer);
begin
  applyActiveTab;
  fmain.setupFillButton;
  refreshLayout; // odœwie¿enie siatki
end;

procedure TFCellLayout.tabsMouseMove(Sender : TObject);
begin
  displayCellLayout(false);
end;

end.
