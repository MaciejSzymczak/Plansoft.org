unit UFWWWGenerator;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  UFormConfig, StdCtrls, Buttons, ExtCtrls, CheckLst, StrHlder, ComCtrls, ufmain, uutilities, UCommon, db, DM,
  ADODB, inifiles, Menus, ShellApi;

type
  TFWWWGenerator = class(TFormConfig)
    Panel1: TPanel;
    PageControl1: TPageControl;
    TabSheet1: TTabSheet;
    TabSheet2: TTabSheet;
    GROSettings: TStrHolder;
    LECOrderby: TStrHolder;
    xslt: TMemo;
    TabSheet3: TTabSheet;
    css: TMemo;
    TopPanel: TPanel;
    LprofileObjectNamePeriod: TLabel;
    currentPeriod: TEdit;
    currentPeriod_VALUE: TEdit;
    BitBtnPER: TBitBtn;
    genType: TComboBox;
    PageControl2: TPageControl;
    tsWWW: TTabSheet;
    tsGoogle: TTabSheet;
    Label1: TLabel;
    Folder: TEdit;
    Label7: TLabel;
    AddText: TEdit;
    Label2: TLabel;
    pmiddle: TPanel;
    pright: TPanel;
    pleft: TPanel;
    LList: TCheckListBox;
    Splitter1: TSplitter;
    RList: TCheckListBox;
    GList: TCheckListBox;
    Splitter2: TSplitter;
    pmiddletop: TPanel;
    prighttop: TPanel;
    plefttop: TPanel;
    GL: TLabel;
    GROFilterClick: TSpeedButton;
    Groups: TCheckBox;
    GROfilerSettings_dsp: TEdit;
    Resources: TCheckBox;
    RL: TLabel;
    Lecturers: TCheckBox;
    LL: TLabel;
    lsortBy: TLabel;
    ComboSortOrder: TComboBox;
    gfilter: TLabel;
    DoNotGenerateTableOfCon: TCheckBox;
    IcssqlHolder: TMemo;
    SaveDialog: TSaveDialog;
    bcreatepopup: TSpeedButton;
    BCreate: TSpeedButton;
    createpopup: TPopupMenu;
    Utwrzrozk1: TMenuItem;
    wrzrozkadyautomatycznieautomatycznetworzenieiodwieanierozkadw1: TMenuItem;
    BClose: TSpeedButton;
    bsettings: TSpeedButton;
    ROMSettings: TStrHolder;
    LECSettings: TStrHolder;
    rfilter: TLabel;
    ROMfilerSettings_dsp: TEdit;
    ROMFilterClick: TSpeedButton;
    lfilter: TLabel;
    LECfilerSettings_dsp: TEdit;
    LECFilterClick: TSpeedButton;
    Gselector: TCheckBox;                                                          
    rselector: TCheckBox;
    lselector: TCheckBox;
    adotest: TADOQuery;
    Panel2: TPanel;
    OpenDialog: TOpenDialog;
    BShowAll: TSpeedButton;
    BOther: TSpeedButton;
    MDefault: TMemo;
    SpeedButton1: TSpeedButton;
    SpeedButton2: TSpeedButton;
    LPageName: TLabel;
    PageName: TEdit;
    LTitleSuffix: TLabel;
    TitleSuffix: TEdit;
    GenQRCodes: TCheckBox;
    QRDomain: TEdit;
    PageNameHelp: TSpeedButton;
    procedure BitBtnPERClick(Sender: TObject);
    procedure currentPeriodChange(Sender: TObject);
    procedure GroupsClick(Sender: TObject);
    procedure ResourcesClick(Sender: TObject);
    procedure LecturersClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure GROFilterClickClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure ComboSortOrderChange(Sender: TObject);
    procedure genTypeChange(Sender: TObject);
    procedure BCreateClick(Sender: TObject);
    procedure bcreatepopupClick(Sender: TObject);
    procedure Utwrzrozk1Click(Sender: TObject);
    procedure wrzrozkadyautomatycznieautomatycznetworzenieiodwieanierozkadw1Click(
      Sender: TObject);
    procedure BCloseClick(Sender: TObject);
    procedure bsettingsClick(Sender: TObject);
    procedure ROMFilterClickClick(Sender: TObject);
    procedure LECFilterClickClick(Sender: TObject);
    procedure GselectorClick(Sender: TObject);
    procedure rselectorclick(Sender: TObject);
    procedure lselectorClick(Sender: TObject);
    procedure BOtherClick(Sender: TObject);
    procedure BShowAllClick(Sender: TObject);
    procedure SpeedButton1Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure SpeedButton2Click(Sender: TObject);
    procedure currentPeriod_VALUEClick(Sender: TObject);
    procedure PageNameHelpClick(Sender: TObject);
    procedure GenQRCodesClick(Sender: TObject);
    procedure FormKeyDownEsc(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    formPrepared : boolean;
    progressDone, progressTotal : integer;   // FProgress while the website is created
    settingsLoaded : boolean;
  public
    defaultFolder : string;
    // 2026-12: FMain.GenerateWWW shows FProgress while the window is opened (the lists of the period);
    // FormShow hides it (true - the bar is still shown)
    openProgress : boolean;
    // plany tygodni utworzone przez ostatnie calendarToHTML (TWeekPlanButtons.fileBase / createdWeeks); '' - brak
    lastWeekPlanBase, lastWeekPlanWeeks : string;
    function getPageTitle : string;
    function titleSuffixText : string;
    procedure generateRoomQRCodes;
    procedure progressStep;
    procedure setStatus(i : shortString);
    procedure copyGifs (fileName: String);
    Procedure calendarToHTML(
           pPeriodId: String;
           presId : string;
           presType : string;
           D1, D2, D3, D4, D5 : shortString;
           Header, Footer : TStrings;
           ShowLegend : Boolean;
           LegendMode : Integer;
           AddCreationDate : Integer;
           ColoringIndex : shortString;
           CellWIDTH, CELLHEIGHT, CELLSIZE : ShortString;
           S1, S2, S3, S4, S5 : ShortString;
           B1, B2, B3, B4, B5 : Boolean;
           FileName : ShortString;
           pRepeatMonthNames : boolean; //powtarzaj nazwy miesiecy
           pHideEmptyRows    : boolean;  //ukrywaj puste wiersze
           pHideDows         : string;
           pSpan             : integer;  //merge
           pspanEmptyCells   : boolean;
           ptransposition : boolean;
           pVerticalLines : boolean;
           notes_before : boolean;
           notes_after : boolean;
           pdfPrintOut, pdfg, pdfl, pdfo, pdfs : boolean;
           weeklyView : boolean;
           const LegendColorBy : Integer = 0;  //ZMIANA_20270716: 0=Przedmiot (default, backward compatible), 1=Grupa
           // kolumna "Link" (Plik | Drukuj): nazwy jako linki do rozk³adów; domyœlnie bez linków (stare wywo³ania, stare pliki ustawieñ)
           const Link1 : Boolean = false; const Link2 : Boolean = false; const Link3 : Boolean = false;
           const Link4 : Boolean = false; const Link5 : Boolean = false;
           // "PrzejdŸ do planu tygodnia": nad datami przyciski do planów tygodniowych (UFWeeklySchoolPlan),
           // tworzonych razem z grafikiem; domyœlnie wy³¹czone (stare wywo³ania)
           const WeekPlans : Boolean = false
    );
  end;

var
  FWWWGenerator: TFWWWGenerator;
  // 2026-12: co generator robi w tej chwili (etap, obiekt) - zapisywane do logu, gdy eksport wsadowy
  // (FMain.commandLineWwwGenerator) zakoñczy siê b³êdem. Tylko przypisanie tekstu - nie spowalnia generowania.
  wwwDiagStep : string = '';

// zajêcia okresu dla zasobu - razem z zajêciami obiektów nadrzêdnych i podrzêdnych, z uwzglêdnieniem zale¿noœci
// (getChildsAndParents); wspólne dla wydruku semestralnego i planu tygodniowego (UFWeeklySchoolPlan)
type TclassList =
            Record
              cnt     : integer;
              classes : array of TClass_;
            End;
type tcurrentChartClasses = Class
  data : Array Of  //day
          Array Of //hour
            TclassList;
  firstDay : Integer;
  procedure init(psql, pPerId, pResId, presAlias : string; form : tform);
  function get(ts : TTimeStamp; hour: Integer) : TclassList;
End;

// kolumna "Link" w Plik | Drukuj
function  isLinkableCode(code : shortString) : boolean;
// weekSuffix <> '': linki do planów tygodniowych (UFWeeklySchoolPlan.weeklyPlanSuffix) zamiast rozk³adów semestralnych
function  linkResourceNames(code, token, lecIds, groIds, romIds, rescatIds : string; const weekSuffix : string = '') : string;
// treœæ komórki zajêæ wg ustawieñ Plik | Drukuj (Zawartoœæ, Wielkoœæ, Pogrubienie, Link) - po 5 pozycji
function  classCellText(const Class_ : TClass_; const descCodes, sizes : array of shortString;
                        const bolds, links : array of boolean; const weekSuffix : string = '';
                        const fullNames : boolean = false; const oneLine : boolean = false) : string;
procedure resetLinkFileNames;
// linki do rozk³adów prowadz¹ tylko do plików istniej¹cych w folderze tworzonego pliku (fileName - œcie¿ka tego pliku)
procedure setLinkFolder(const fileName : string);
// nazwa pliku rozk³adu bez rozszerzenia - jak w publikacji / trybie wsadowym (np. Pan_Szymanski_Adam)
function  timetableFileName(resType, resIds : string) : string;

//2026-11: TITLE of a timetable: "Plan zajêæ - <name> - <dates of the period>" + "Przyrostek do tytu³u"
function wwwTimetableTitle(name, periodId : string) : string;

implementation

uses AutoCreate, UUtilityParent, FileCtrl, UFWeeklySchoolPlan, UFSettings, uFModuleFilter, uFBrowseGROUPS,
  UFProgramSettings, UFBrowseROOMS, UFBrowseLECTURERS, UIcsGenerator, UQRCode, ComObj, Variants, UProgress;


const
MaxLegendPositions  : integer =  1000;
printMode : boolean = false;

type thtmlTable = class
       table  : array of record
                   attrs : string;
                   cells : array of record
                                      colSpan    : integer;
                                      rowSpan    : integer;
                                      body       : string;
                                      ignoreFlag : boolean;
                                    end
                end;
       lCellWidth       : string;
       lCellHeight      : string;
       rowCount, colCount : integer;
       spanEmptycellsFlag : boolean;
       verticalLines    : string;
       //
       procedure init(aCellWIDTH, aCellHeight : string; aspanEmptycellsFlag  : boolean);
       procedure AddRow (attrs : string);
       Procedure NewCell(Command, S, Color : String; const colSpan : integer = 1; const rowSpan : integer = 1 ; const ignoreFlag : boolean = false);
       Procedure NewCellCol1(Command, S, Color : String; const colSpan : integer = 1; const rowSpan : integer = 1 ; const ignoreFlag : boolean = false);
       Procedure NewCellCol2(Command, S, Color : String; const colSpan : integer = 1; const rowSpan : integer = 1 ; const ignoreFlag : boolean = false);
       Procedure NewCellWidth(Command, S, Color, Width : String);
       Procedure NewHeaderCell(Command, S, Color : String; const colSpan : integer = 1; const rowSpan : integer = 1 ; const ignoreFlag : boolean = false);
       procedure Colspan;
       procedure Rowspan;
       procedure transposite;
       function  Flush : string;
       procedure writeCell (s : string; const colSpan : integer = 1; const rowSpan : integer = 1 ; const ignoreFlag : boolean = false);
       private
       procedure doSpan ( spanType : integer );
       procedure newCellWithWidth(Command, S, Color, Width : String; const colSpan : integer; const rowSpan : integer; const ignoreFlag : boolean);
     end;

procedure thtmlTable.init(aCellWIDTH, aCellHeight : string; aspanEmptycellsFlag  : boolean);
begin
  spanEmptycellsFlag := aspanEmptycellsFlag;
  lCellWIDTH := aCellWIDTH;
  lCellHeight := aCellHeight;
  rowCount := 0;
  colCount := 0;
end;

procedure thtmlTable.addRow (attrs : string);
begin
  inc ( rowCount );
  colCount := 0;
  setLength(table, rowCount);
  table[ rowCount-1 ].attrs := attrs;
end;

procedure thtmlTable.writeCell (s : string; const colSpan : integer = 1; const rowSpan : integer = 1 ; const ignoreFlag : boolean = false);
var
  p : integer;
begin
  //add vertical lines
  if Pos(intToStr(colCount),verticalLines)<>0  then begin
    p := Pos('style="', s);
    if p<>0
      then Insert('border-right:solid 2.0pt;', s, p+7)
      else s := StringReplace(s, '<TD ', '<TD style=''border-right:solid 2.0pt''', [rfIgnoreCase]);
  end;
  inc ( colCount );
  setLength(table[ rowCount-1 ].cells, colCount);
  table[ rowCount-1 ].cells[ colCount-1 ].body := s;
  table[ rowCount-1 ].cells[ colCount-1 ].rowSpan := rowSpan;
  table[ rowCount-1 ].cells[ colCount-1 ].colSpan := colSpan;
  table[ rowCount-1 ].cells[ colCount-1 ].ignoreFlag := ignoreFlag;
end;


function htmlColorValue(Color : String) : String;
begin
  Result := Color;
  if (Length(Result) >= 2) and (Result[1] = '"') and (Result[Length(Result)] = '"') then
    Result := Copy(Result, 2, Length(Result)-2);
end;

procedure thtmlTable.newCellWithWidth(Command, S, Color, Width : String; const colSpan : integer; const rowSpan : integer; const ignoreFlag : boolean);
Begin
  If isBlank(S) Then S := '&nbsp';
  If Color <> '0' Then writeCell ( '<TD ROWSPAN="?" COLSPAN="?" style="height:'+lCellHeight+'px;width:'+Width+'px;background-color:'+htmlColorValue(Color)+'" '+Command+' >'+S+'</TD>',colSpan, rowSpan, ignoreFlag)
                  Else writeCell ( '<TD ROWSPAN="?" COLSPAN="?" style="height:'+lCellHeight+'px;width:'+Width+'px" '+Command+' >'+S+'</TD>',colSpan, rowSpan, ignoreFlag)
End;

procedure thtmlTable.newCell(Command, S, Color : String; const colSpan : integer = 1; const rowSpan : integer = 1 ; const ignoreFlag : boolean = false);
Begin
  newCellWithWidth(Command, S, Color, lCellWIDTH, colSpan, rowSpan, ignoreFlag);
End;

procedure thtmlTable.newCellCol1(Command, S, Color : String; const colSpan : integer = 1; const rowSpan : integer = 1 ; const ignoreFlag : boolean = false);
Begin
  newCellWithWidth(Command, S, Color, NVL(GetSystemParam('CellWidthDay'),lCellWIDTH), colSpan, rowSpan, ignoreFlag);
End;

procedure thtmlTable.newCellCol2(Command, S, Color : String; const colSpan : integer = 1; const rowSpan : integer = 1 ; const ignoreFlag : boolean = false);
Begin
  newCellWithWidth(Command, S, Color, NVL(GetSystemParam('CellWidthHour'),lCellWIDTH), colSpan, rowSpan, ignoreFlag);
End;


procedure thtmlTable.newCellWidth(Command, S, Color, Width : String);
Begin
  If isBlank(S) Then S := '&nbsp';
  If Color <> '0' Then writeCell ( '<TD ROWSPAN="?" COLSPAN="?" WIDTH='+WIDTH+' style="background-color:'+htmlColorValue(Color)+'" '+Command+' >'+S+'</TD>')
                  Else writeCell ( '<TD ROWSPAN="?" COLSPAN="?" WIDTH='+WIDTH+' '+Command+' >'+S+'</TD>')
End;

procedure thtmlTable.newHeaderCell(Command, S, Color : String; const colSpan : integer = 1; const rowSpan : integer = 1 ; const ignoreFlag : boolean = false);
Begin
  If isBlank(S) Then S := '&nbsp';
  If Color <> '0' Then writeCell ( '<TD ROWSPAN="?" COLSPAN="?" '+Command+' BGCOLOR='+Color+'>'+S+'</TD>',colSpan, rowSpan, ignoreFlag)
                  Else writeCell ( '<TD ROWSPAN="?" COLSPAN="?" '+Command+' >'+S+'</TD>',colSpan, rowSpan, ignoreFlag)
End;

procedure thtmlTable.transposite;
var r,c : integer;
    htmlTable : thtmlTable;
begin
 // reset span
 for r := 0 to rowCount -1 do begin
   for c := 0 to high(table[r].cells)-1 do begin
     table[r].cells[c].colSpan := 1;
     table[r].cells[c].ignoreFlag := false;
   end;
 end;

 htmlTable := thtmlTable.create;
 htmlTable.init (lCellWidth, lCellHeight, self.spanEmptycellsFlag);
 for c := 0 to high(table[0].cells)-1 do begin
   htmlTable.AddRow('ALIGN="center" VALIGN="middle"');
   for r := 0 to rowCount -1 do begin
     htmlTable.writeCell( table[r].cells[c].body );
   end;
 end;

 self.table    := nil;
 Finalize( self.table );

 self.colCount := htmlTable.colCount;
 self.rowCount := htmlTable.rowCount;
 self.table    := htmlTable.table;

 htmlTable.free;
end;

procedure thtmlTable.ColSpan;
var r,c,t : integer;
begin
 for r := 0 to rowCount -1 do begin
   for c := 0 to high(table[r].cells) do begin
     if not table[r].cells[c].ignoreFlag and (( pos('>&nbsp<', table[r].cells[c].body) = 0 ) or spanEmptycellsFlag ) then begin
       // examine all cells below cell
       for t := c+1 to high(table[r].cells) do begin
         if (table[r].cells[t].body = table[r].cells[c].body) and not ( table[r].cells[t].ignoreFlag )
            then begin
              inc ( table[r].cells[c].colSpan );
              table[r].cells[t].ignoreFlag := true;
            end
            else break;
       end;
       //s := s + table[r].cells[c].body;
     end;
   end;
 end;
 doSpan ( 2 );
end;

procedure thtmlTable.RowSpan;
var r,c,t : integer;
begin
 for r := 0 to rowCount -1 do begin
   for c := 0 to high(table[r].cells) do begin
     //SError( table[r].cells[c].body +':'+ inttostr(r) +':'+ inttostr(c) );
     if not table[r].cells[c].ignoreFlag and (( pos('>&nbsp<', table[r].cells[c].body) = 0 ) or spanEmptycellsFlag ) then begin
       // examine all cells below cell
       for t := r+1 to rowCount -1 do begin
         //cell might not exist
         if c > high ( table[t].cells ) then break;
         if (table[t].cells[c].body = table[r].cells[c].body) and not ( table[t].cells[c].ignoreFlag )
            then begin
              inc ( table[r].cells[c].rowSpan );
              table[t].cells[c].ignoreFlag := true;
            end
            else break;
       end;
       //s := s + table[r].cells[c].body;
     end;
   end;
 end;
 doSpan ( 1 );
end;

procedure thtmlTable.doSpan ( spanType : integer );
var r,c  : integer;
    colSpan, rowSpan : integer;
    cellBuffer   : string;
begin
 for r := 0 to rowCount -1 do begin
   for c := 0 to high(table[r].cells) do begin
     if not table[r].cells[c].ignoreFlag then begin
       colSpan := table[r].cells[c].colSpan;
       rowSpan := table[r].cells[c].rowSpan;
       cellBuffer := table[r].cells[c].body;
       if spanType = 1 then begin
         if rowSpan <> 1 then cellBuffer := replace( cellBuffer, 'ROWSPAN="?"', 'ROWSPAN="'+intToStr(rowSpan)+'"')
                         else cellBuffer := replace( cellBuffer, 'ROWSPAN="?"', '');
       end;
       if spanType = 2 then begin
         if colSpan <> 1 then cellBuffer := replace( cellBuffer, 'COLSPAN="?"', 'COLSPAN="'+intToStr(colSpan)+'"')
                         else cellBuffer := replace( cellBuffer, 'COLSPAN="?"', '');
       end;
       table[r].cells[c].body := cellBuffer;
     end;
   end;
 end;
end;

function thtmlTable.Flush : string;
var r,c  : integer;
    s, cellBuffer   : string;
begin
 //there might be not spanned cells passed as entry
 doSpan ( 1 );
 doSpan ( 2 );
 s := '';
 for r := 0 to rowCount -1 do begin
   s := s + '<TR '+table[r].attrs+'>';
   for c := 0 to high(table[r].cells) do begin
     if not table[r].cells[c].ignoreFlag then begin
       cellBuffer := table[r].cells[c].body;
       cellBuffer := replace( cellBuffer, 'ROWSPAN="?"', '');
       cellBuffer := replace( cellBuffer, 'COLSPAN="?"', '');
       s := s + cellBuffer+cr;
     end;
   end;
   s := s + '</TR>'+cr;
 end;
 result := s;
end;



{ tcurrentChartClasses }

function tcurrentChartClasses.get(ts: TTimeStamp;
  hour: Integer): TclassList;
begin
 result := data[TS.Date - FirstDay, hour-1];
end;

procedure tcurrentChartClasses.init(psql, pPerId, pResId, presAlias : string; form : tform);
    Var count : Integer;
        dateFrom, dateTo : String;
        queryClasses : tadoquery;
        ChildsAndParents : string;
        x : integer;
        currentResource : string;
        day, hour, t: integer;
        ci : integer;
        orderby : string;

    Procedure internalInit (count, maxHours : Integer);
    var day, hour : integer;
    Begin
      SetLength(data, count, maxHours);
      For day := 0 To count-1 Do
       For hour := 0 To maxHours-1 Do
         data[day][hour].cnt := 0;
    End;

begin
	queryClasses := tadoquery.Create(form);
  With DModule Do Begin
    Dmodule.SingleValue(CustomdateRange('SELECT TO_CHAR(DATE_FROM,''YYYY/MM/DD''),TO_CHAR(DATE_TO,''YYYY/MM/DD''), date_to-date_from, DATE_FROM, HOURS_PER_DAY FROM PERIODS WHERE ID='+pPerId));
    dateFrom := 'TO_DATE('''+QWork.Fields[0].AsString+''',''YYYY/MM/DD'')';
    dateTo   := 'TO_DATE('''+QWork.Fields[1].AsString+''',''YYYY/MM/DD'')';

    FirstDay := DateTimeToTimeStamp(QWork.Fields[3].AsDateTime).Date;
    internalInit (QWork.Fields[2].AsInteger+1, QWork.Fields[4].AsInteger);

	ChildsAndParents := getChildsAndParents (pResId, '', true, false, printMode);  //2024.07.25 ignoreExclusiveParent=false (it was: true)
	for x := 1 To WordCount(ChildsAndParents,[';']) do begin
		currentResource := ExtractWord(x, ChildsAndParents, [';']);

    if (presAlias='LEC') then orderby := 'calc_lecturers';
    if (presAlias='GRO') then orderby := 'calc_groups';
    if (presAlias='ROM') then orderby := 'calc_rooms';
		with queryClasses do begin
			try
        //2020.05.02 Include also parent classes on the printouts (like Inauguracja roku)
				//dmodule.openSQL(queryClasses, psql + ' and c.id in (select cla_id from '+presAlias+'_cla where is_child=''N'' and '+presAlias+'_id = :pres_id) order by '+orderby
				dmodule.openSQL(queryClasses, psql + ' and c.id in (select cla_id from '+presAlias+'_cla where '+presAlias+'_id = :pres_id) order by '+orderby
				,'pres_id='      + currentResource +
        ';per_id_from1='+ pPerId    +
        ';per_id_to1='  + pPerId    +
        ';per_id_from2='+ pPerId    +
        ';per_id_to2='  + pPerId
				);
				open;
				except
				on E:exception do begin
				  CopyToClipboard( queryClasses.SQL.text);
			   	raise;
				end;
			end;

			First;
			while not Eof do begin

      day := DateTimeToTimeStamp(FieldByName('DAY').AsDateTime).Date;
      hour := FieldByName('HOUR').AsInteger;

      t := day-firstDay;

      Data[t][hour-1].cnt := Data[t][hour-1].cnt + 1;
      setLength(Data[t][hour-1].classes, Data[t][hour-1].cnt);
      ci := Data[t][hour-1].cnt - 1;

      with Data[t][hour-1].classes[ci] do begin
        id                 := fieldbyname('id').asinteger;
        day                := datetimetotimestamp(fieldbyname('day').asdatetime);
        hour               := fieldbyname('hour').asinteger;
        fill               := fieldbyname('fill').asinteger;
        sub_id             := fieldbyname('sub_id').asinteger;
        for_id             := fieldbyname('for_id').asinteger;
        for_kind           := fieldbyname('for_kind').asString;
        sub_abbreviation   := Copy(fieldbyname('sub_abbreviation').asString, 1, 30);
        sub_name           := Copy(fieldbyname('sub_name').asString, 1, 100);
        sub_colour         := fieldbyname('sub_colour').asinteger;
        for_colour         := fieldbyname('for_colour').asinteger;
        owner_colour       := fieldbyname('owner_colour').asinteger;
        creator_colour     := fieldbyname('creator_colour').asinteger;
        class_colour       := fieldbyname('class_colour').asinteger;
        desc1              := fieldbyname('desc1').asString;
        desc2              := fieldbyname('desc2').asString;
        desc3              := fieldbyname('desc3').asString;
        desc4              := fieldbyname('desc4').asString;
        for_abbreviation   := fieldbyname('for_abbreviation').asString;
        for_name           := fieldbyname('for_name').asString;
        calc_lecturers     := fieldbyname('calc_lecturers').asString;
        calc_groups        := fieldbyname('calc_groups').asString;
        calc_rooms         := fieldbyname('calc_rooms').asString;
        calc_lec_ids       := fieldbyname('calc_lec_ids').asString;
        calc_gro_ids       := fieldbyname('calc_gro_ids').asString;
        calc_rom_ids       := fieldbyname('calc_rom_ids').asString;
        calc_rescat_ids    := fieldbyname('calc_rescat_ids').asString;
        created_by         := fieldbyname('created_by').asString;
        owner              := fieldbyname('owner').asString;
      end;

			Next;
			end;
		end;

	End;

  End;
  queryClasses.Free;
end;

{$R *.DFM}

// 2026-12: what is being done now - in the progress bar (was: the Status panel at the bottom of the window);
// while the website is created with the counter "(12 z 300)". Also kept for the diagnostics (wwwDiagStep).
procedure TFWWWGenerator.setStatus(i : shortString);
begin
  wwwDiagStep := i;
  if progressTotal > 0
    then progressText('Tworzenie witryny www (' + IntToStr(progressDone + 1) + ' z ' + IntToStr(progressTotal) + '): ' + i)
    else progressText(i);
  Application.ProcessMessages;
end;


procedure TFWWWGenerator.BitBtnPERClick(Sender: TObject);
var KeyValue : ShortString;
begin
  inherited;
  KeyValue := currentPeriod.Text;
  If PERIODSShowModalAsSelect(KeyValue) = mrOK Then Begin
   currentPeriod.Text := KeyValue;
  End;
end;

procedure TFWWWGenerator.currentPeriodChange(Sender: TObject);
var periodClauseXXX, periodClauseGRO_CLA, periodClauseLEC_CLA, periodClauseROM_CLA : String;
begin
  if not formPrepared then exit;
  If isBlank(currentPeriod.Text) Then Exit;
  //SError(((TControl(Sender).Name) as tedit).text);

   DModule.RefreshLookupEdit(Self, currentPeriod.Name ,'NAME','PERIODS','');

  GList.Items.Clear;
  LList.Items.Clear;
  RList.Items.Clear;

    With DModule Do Begin

     periodClauseXXX  :=UCommon.getWhereClausefromPeriod('ID = ' + NVL(currentPeriod.Text,'-1') ,'XXX.');
     periodClauseGRO_CLA  := replace(periodClauseXXX,'XXX.','GRO_CLA.');
     periodClauseLEC_CLA  := replace(periodClauseXXX,'XXX.','LEC_CLA.');
     periodClauseROM_CLA  := replace(periodClauseXXX,'XXX.','ROM_CLA.');

     //@@@sql_GRONAME vs nvl(GRO.NAME,GRO.abbreviation)
     OpenSQL('SELECT DISTINCT nvl(GROUPS.NAME,GROUPS.abbreviation) GRO_NAME, GROUPS.ID ' +
            'FROM GRO_CLA, GROUPS '+
            'WHERE GROUPS.Id>0 and GRO_ID=GROUPS.ID AND '+periodClauseGRO_CLA+' '+
            'AND GROUPS.ID IN (SELECT GRO_ID FROM GRO_PLA WHERE PLA_ID = '+FMain.getUserOrRoleID+') '+
            ' AND (' + nvl(GROSettings.Strings.Values['SQL.Category:DEFAULT'],'0=0') + ') ' +
            'ORDER BY GRO_NAME');
     While Not QWork.Eof Do Begin
      GList.Items.Add(QWork.Fields[0].AsString);
      GList.Checked[GList.Count-1] := true;
      GList.Items.Objects[GList.Count-1] := pointer(QWork.Fields[1].AsInteger);
      QWork.Next;
     End;
     progressSet(60, 'Wczytywanie listy wyk³adowców');

     OpenSQL('SELECT DISTINCT '+sql_LECNAME+' LEC_NAME, LEC.ID, TITLE, LAST_NAME, FIRST_NAME ' +
            'FROM LEC_CLA, LECTURERS LEC '+
            'WHERE LEC.Id>0 and LEC_ID=LEC.ID AND '+periodClauseLEC_CLA+' '+
            'AND LEC.ID IN (SELECT LEC_ID FROM LEC_PLA WHERE PLA_ID = '+FMain.getUserOrRoleID+') '+
            ' AND (' + NVL(LECSettings.Strings.Values['SQL.Category:DEFAULT'],'0=0') + ') ' +
            'ORDER BY ' + LECOrderby.Strings.ValueFromIndex [ ComboSortOrder.ItemIndex ]);

     While Not QWork.Eof Do Begin
      LList.Items.Add(QWork.Fields[0].AsString);
      LList.Checked[LList.Count-1] := true;
      LList.Items.Objects[LList.Count-1] := pointer(QWork.Fields[1].AsInteger);
      QWork.Next;
     End;
     progressSet(80, 'Wczytywanie listy sal');

     OpenSQL('SELECT DISTINCT '+sql_ResCat0NAME+'  ROM_NAME, ROM.ID ' +
            'FROM ROM_CLA, ROOMS ROM '+
            'WHERE ROM.Id>0 and ROM_ID=ROM.ID AND '+periodClauseROM_CLA+' '+
            'AND ROM.ID IN (SELECT ROM_ID FROM ROM_PLA WHERE PLA_ID = '+FMain.getUserOrRoleID+') '+
            ' AND (' + NVL(ROMSettings.Strings.Values['SQL.Category:DEFAULT'],'0=0') + ') ' +
            'ORDER BY ROM_NAME');
     While Not QWork.Eof Do Begin
      RList.Items.Add(QWork.Fields[0].AsString);
      RList.Checked[RList.Count-1] := true;
      RList.Items.Objects[RList.Count-1] := pointer(QWork.Fields[1].AsInteger);
      QWork.Next;
     End;
  End;

end;

procedure TFWWWGenerator.GroupsClick(Sender: TObject);
begin
  inherited;
  GList.visible := Groups.Checked;
  Gselector.visible := Groups.Checked;
  GL.visible := Groups.Checked;
  gfilter.visible := Groups.Checked;
  GROfilerSettings_dsp.visible := Groups.Checked;
  GROFilterClick.visible := Groups.Checked;
end;

procedure TFWWWGenerator.ResourcesClick(Sender: TObject);
begin
  inherited;
  RList.visible := Resources.Checked;
  rselector.visible := Resources.Checked;
  RL.visible := Resources.Checked;
  rfilter.visible := Resources.Checked;
  ROMfilerSettings_dsp.visible := Resources.Checked;
  ROMFilterClick.visible := Resources.Checked;
end;

procedure TFWWWGenerator.LecturersClick(Sender: TObject);
begin
  inherited;
  LList.visible := Lecturers.Checked;
  ComboSortOrder.Visible := Lecturers.Checked;
  lsortBy.Visible := Lecturers.Checked;
  Lselector.visible := Lecturers.Checked;
  LL.visible := Lecturers.Checked;
  lfilter.visible := Lecturers.Checked;
  LECfilerSettings_dsp.visible := Lecturers.Checked;
  LECFilterClick.visible := Lecturers.Checked;
end;

procedure TFWWWGenerator.FormShow(Sender: TObject);
 var t : integer;
begin
  inherited;
  genTypeChange (nil);
  QRDomain.Visible := GenQRCodes.Checked; //2026-11: the address of the website - only with QR codes

  with fprogramSettings do begin
   //set by autogenerator
   if defaultFolder <> '' then folder.Text := defaultFolder;

   //empty value for variable
   if folder.Text = '' then folder.Text := uutilityParent.ApplicationDocumentsPath + profileObjectNamePeriods.Text;

   LprofileObjectNamePeriod.Caption := profileObjectNamePeriod.Text;
   //
   Groups.Caption    := profileObjectNameGs.Text + '- utwórz';
   Lecturers.Caption := profileObjectNameLs.Text + '- utwórz';
   //
   GL.Caption := profileObjectNameGs.Text;
   LL.Caption := profileObjectNameLs.Text;
  end;

  progressSet(20, 'Przygotowanie okna'); // 2026-12: opening the window - FMain.GenerateWWW (without it - nothing)
  GroupsClick   (nil);
  ResourcesClick(nil);
  LecturersClick(nil);

  autocreate.GROUPSCreate;
  autocreate.ROOMSCreate('');
  autocreate.LECTURERSCreate;
  autocreate.ROOMSInit(dmodule.pResCatId0,'','0=0','');

  With LECOrderby do begin
    Strings.CommaText :=
      'Tytu³=TITLE'
   + ',Imiê=FIRST_NAME'
   + ',Nazwisko=LAST_NAME'
   + ',"Tytu³, nazwisko, imiê='+sql_LECNAME+'"';

    for t := 0 to Strings.count -1 do begin
     ComboSortOrder.Items.Add( strings.Names[t] );
    end;
    ComboSortOrder.ItemIndex := 2;
  end;

  //uFModuleFilter.initializeFilerSettings ( GROSettings.strings, 'DEFAULT' ) ;
  //uFModuleFilter.GetSQLAndNotes( GROSettings.Strings, FBrowseGROUPS.AvailColumnsWhereClause.Strings, 'DEFAULT');
  //GROfilerSettings_dsp.Text := GROSettings.Strings.Values['Notes.Category:DEFAULT'];
  formPrepared := true;
  progressSet(40, 'Wczytywanie listy grup');
  currentPeriodChange(self);
  progressSet(95);


  if FileExists(UUtilityParent.StringsPATH + extractFileName(Application.ExeName) + '.FWWWGenerator.xslt.ini') then
  xslt.Lines.LoadFromFile(UUtilityParent.StringsPATH + extractFileName(Application.ExeName) + '.FWWWGenerator.xslt.ini');

  // .css.ini by³ zapisywany z memo xslt, dlatego css ma nowy plik
  if FileExists(UUtilityParent.StringsPATH + extractFileName(Application.ExeName) + '.FWWWGenerator.menucss.ini') then
  css.Lines.LoadFromFile(UUtilityParent.StringsPATH + extractFileName(Application.ExeName) + '.FWWWGenerator.menucss.ini');

  //if FileExists(UUtilityParent.StringsPATH + extractFileName(Application.ExeName) + '.FWWWGenerator.ini') then
  //   UutilityParent.LoadFromIni (UUtilityParent.StringsPATH + extractFileName(Application.ExeName) + '.FWWWGenerator.ini','main',[xslt, css]);

  if openProgress then begin
    openProgress := false;
    progressEnd;
  end;
end;

procedure setAll( L : TCheckListBox; v : boolean);
 var t : integer;
begin
  for t := 0 to L.Count - 1 do
   L.Checked[t] := v;
end;

procedure TFWWWGenerator.GROFilterClickClick(Sender: TObject);
begin
  If UFModuleFilter.ShowModal( GROSettings.Strings, FBrowseGROUPS.AvailColumnsWhereClause.Strings, 'DEFAULT') = mrOK Then Begin
     GROfilerSettings_dsp.Text := GROSettings.Strings.Values['Notes.Category:DEFAULT'];
    currentPeriodChange(self);
  End;
end;

//2026-11: .htaccess in the folder of the website (Apache compatible servers, e.g. home.pl; other servers ignore it):
//the timetables (.htm, .html) are sent with "Cache-Control: no-cache" - a browser (especially in a phone) checks
//every time whether the page changed (a short "304 Not Modified" answer if not) instead of showing an old copy.
//Without it a phone could show an old timetable, e.g. without the "?CurrentWeek=Y" redirect, after the website is updated.
//An existing .htaccess (settings of the IT department) is kept - the block is added only once (marker).
procedure writeHtaccess(folder : string);
const marker = '# Plansoft.org: timetables are always checked for changes';
var fileName : string;
    lines : TStringList;
begin
  fileName := IncludeTrailingPathDelimiter(folder) + '.htaccess';
  lines := TStringList.Create;
  try
    try
      if FileExists(fileName) then lines.LoadFromFile(fileName);
      if Pos(marker, lines.Text) > 0 then exit;
      if lines.Count > 0 then lines.Add('');
      lines.Add(marker);
      lines.Add('<IfModule mod_headers.c>');
      lines.Add('  <FilesMatch "\.(htm|html|HTM|HTML)$">');
      lines.Add('    Header set Cache-Control "no-cache"');
      lines.Add('  </FilesMatch>');
      lines.Add('</IfModule>');
      lines.SaveToFile(fileName);
    except
      // the website works without .htaccess
    end;
  finally
    lines.Free;
  end;
end;

// 2026-11: Esc closes the window like the other windows (BClose is a TSpeedButton, it cannot be Cancel)
procedure TFWWWGenerator.FormKeyDownEsc(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) and (Shift = []) and (Screen.ActiveForm = Self) then begin
    Key := 0;
    Close;
  end;
end;

procedure TFWWWGenerator.FormCreate(Sender: TObject);
begin
  inherited;
  KeyPreview := true;
  OnKeyDown  := FormKeyDownEsc;
  defaultFolder := '';
  formPrepared  := false;
  settingsLoaded := false;
end;

//--------------------------------------------------------------------------------------
// Kolumna "Link" (Plik | Drukuj): nazwy wyk³adowców / grup / zasobów w komórce jako linki do ich rozk³adów.
// Nazwy plików jak w publikacji (BCreateClick): StringToValidFileName(nazwa z listy) + .htm albo .pdf
var linkKeys        : TStringList = nil; // posortowane klucze 'L123', 'G45', 'R6'; Objects = indeks w linkNames
    linkNames       : TStringList = nil;
    linkKindsLoaded : string = '';

// pe³ne nazwy wyk³adowców (z tytu³em) i grup na grafiku tygodniowym: 'L123=dr Jan Kowalski', 'G45=Informatyka rok 1'
var fullNameCache   : TStringList = nil;

// folder tworzonego pliku i zapamiêtane wyniki sprawdzenia, czy plik docelowy linku istnieje (Objects <> nil = istnieje)
var linkFolder      : string = '';
    linkExists      : TStringList = nil;

procedure resetLinkFileNames;
begin
  FreeAndNil(linkKeys);
  FreeAndNil(linkNames);
  linkKindsLoaded := '';
  FreeAndNil(fullNameCache);
  FreeAndNil(linkExists);
end;

procedure setLinkFolder(const fileName : string);
var dir : string;
begin
  // œcie¿ka bywa sklejana z "/" (publikacja)
  dir := Copy(fileName, 1, LastDelimiter('\/:', fileName));
  if not SameText(dir, linkFolder) then begin
    linkFolder := dir;
    FreeAndNil(linkExists);
  end;
end;

// Rozk³ady wyk³adowców / grup / sal innego wydzia³u nie s¹ publikowane - link do nieistniej¹cego pliku nie powstaje.
// Publikacja zapisuje najpierw puste pliki wszystkich tworzonych rozk³adów, wiêc link do rozk³adu tworzonego
// póŸniej te¿ powstaje; do rozk³adów opublikowanych w tym folderze wczeœniej - równie¿.
function linkTargetExists(const fileName : string) : boolean;
var i : integer;
begin
  if linkFolder = '' then begin result := true; exit; end;
  if linkExists = nil then begin
    linkExists := TStringList.Create;
    linkExists.CaseSensitive := false;
    linkExists.Sorted := true;
  end;
  if linkExists.Find(fileName, i) then result := linkExists.Objects[i] <> nil
  else begin
    result := FileExists(linkFolder + fileName);
    linkExists.AddObject(fileName, TObject(ord(result)));
  end;
end;

// zawartoœæ, która ma swój rozk³ad: wyk³adowca, grupa, zasoby (wszystkie albo kategoria)
function isLinkableCode(code : shortString) : boolean;
var dummy : integer;
begin
  result := (code = 'L') or (code = 'L+') or (code = 'G') or (code = 'ALL_RES') or TryStrToInt(code, dummy);
end;

function linkFileName(kind : char; id : string) : string;
var idx : integer;
    sql : string;
begin
  result := '';
  if linkKeys = nil then begin
    linkKeys  := TStringList.Create;
    linkNames := TStringList.Create;
  end;
  // nazwy wczytywane raz dla rodzaju - tymi samymi wyra¿eniami co listy publikacji (currentPeriodChange)
  if Pos(kind, linkKindsLoaded) = 0 then begin
    linkKindsLoaded := linkKindsLoaded + kind;
    case kind of
      'L': sql := 'SELECT ID, '+sql_LECNAME+' FROM LECTURERS';
      'G': sql := 'SELECT ID, nvl(NAME,abbreviation) FROM GROUPS';
      else sql := 'SELECT ID, '+sql_ResCat0NAME+' FROM ROOMS';
    end;
    linkKeys.Sorted := false;
    DModule.OpenSQL(sql);
    while not DModule.QWork.Eof do begin
      linkKeys.AddObject(kind+DModule.QWork.Fields[0].AsString, TObject(linkNames.Add(StringToValidFileName(DModule.QWork.Fields[1].AsString))));
      DModule.QWork.Next;
    end;
    linkKeys.Sorted := true;
  end;
  if linkKeys.Find(kind+id, idx) then result := linkNames[integer(linkKeys.Objects[idx])];
end;

// resType: LEC/GRO/ROM/SUB, resIds: jeden lub kilka ID oddzielonych ";" (uk³ad tygodniowy z obiektami w kolumnach)
function timetableFileName(resType, resIds : string) : string;
const maxFileNameLength = 80; // kilka obiektów (grafik tygodniowy) - nazwy sklejane, wiêc ograniczamy d³ugoœæ
var t : integer;
    id, fname : string;
    h : Int64;
begin
  result := '';
  for t := 1 to WordCount(resIds, [';']) do begin
    id := Trim(ExtractWord(t, resIds, [';']));
    if resType = 'LEC' then fname := linkFileName('L', id) else
    if resType = 'GRO' then fname := linkFileName('G', id) else
    if resType = 'ROM' then fname := linkFileName('R', id) else
    if resType = 'SUB' then fname := StringToValidFileName(DModule.SingleValue('SELECT NAME FROM SUBJECTS WHERE ID='+id))
                       else fname := '';
    result := merge(result, fname, '_');
  end;
  // za d³uga nazwa: pocz¹tek nazwy + skrót FNV-1a (32 bity) z pe³nej nazwy - ró¿ne zestawy obiektów daj¹ ró¿ne pliki
  if Length(result) > maxFileNameLength then begin
    h := 2166136261;
    for t := 1 to Length(result) do
      h := ((h xor Ord(result[t])) * 16777619) mod 4294967296; // Int64: bez przepe³nienia przy $Q+
    result := Copy(result, 1, maxFileNameLength - 9) + '_' + IntToHex(h, 8);
  end;
end;

// token: nazwy oddzielone ";" w kolejnoœci identyfikatorów (planner_utils.update_lgr) - ka¿da staje siê linkiem
function linkResourceNames(code, token, lecIds, groIds, romIds, rescatIds : string; const weekSuffix : string = '') : string;
var kind : char;
    ids, ext, part, lead, fname, id : string;
    t : integer;
begin
  result := token;
  if isBlank(token) or not isLinkableCode(code) then exit;
  if (code = 'L') or (code = 'L+') then begin
    kind := 'L'; ids := lecIds; ext := iif(FSettings.LPdfPrintOut.Checked, '.pdf', '.htm');
  end else if code = 'G' then begin
    kind := 'G'; ids := groIds; ext := iif(FSettings.GPdfPrintOut.Checked, '.pdf', '.htm');
  end else begin
    kind := 'R';
    if code = 'ALL_RES' then ids := romIds
                        else ids := ucommon.getResourcesByType(code, rescatIds, romIds);
    ext := iif(FSettings.RPdfPrintOut.Checked, '.pdf', '.htm');
  end;

  result := '';
  for t := 1 to WordCount(token, [';']) do begin
    part  := ExtractWord(t, token, [';']);
    id    := Trim(ExtractWord(t, ids, [';']));
    if weekSuffix = '' then fname := linkFileName(kind, id)
    else begin
      // plan tygodniowy: nazwa jak w UFWeeklySchoolPlan.weeklyPlanFileName
      fname := '';
      if id <> '' then
        case kind of
          'L': fname := timetableFileName('LEC', id) + weekSuffix;
          'G': fname := timetableFileName('GRO', id) + weekSuffix;
          else fname := timetableFileName('ROM', id) + weekSuffix;
        end;
      ext := '.htm';
    end;
    if (fname <> '') and (Trim(part) <> '') and linkTargetExists(fname + ext) then begin
      lead := Copy(part, 1, Length(part) - Length(TrimLeft(part)));
      part := lead + '<a href="'+XMLescapeChars(fname)+ext+'" style="color:inherit">'+Trim(part)+'</a>';
    end;
    if t > 1 then result := result + ';';
    result := result + part;
  end;
end;

// pe³ne nazwy wyk³adowców ('L') lub grup ('G') wg identyfikatorów zajêcia, w tej samej kolejnoœci (linkResourceNames)
function fullNamesOf(kind : char; ids : string) : string;
var t   : integer;
    id, key, sql : string;
begin
  result := '';
  if fullNameCache = nil then fullNameCache := TStringList.Create;
  for t := 1 to WordCount(ids, [';']) do begin
    id := Trim(ExtractWord(t, ids, [';']));
    if id = '' then continue;
    key := kind + id;
    if fullNameCache.IndexOfName(key) = -1 then begin
      if kind = 'L' then sql := sql_LECDESC + id
                    else sql := 'SELECT nvl(name, abbreviation) FROM groups WHERE ID=' + id;
      fullNameCache.Add(key + '=' + Trim(DModule.SingleValue(sql)));
    end;
    result := Merge(result, fullNameCache.Values[key], '; ');
  end;
end;

// fullNames: grafik tygodniowy - zawsze pe³ne nazwy (wyk³adowców, grup, przedmiotów, form), bez skracania tekstów
function classCellText(const Class_ : TClass_; const descCodes, sizes : array of shortString;
                       const bolds, links : array of boolean; const weekSuffix : string = '';
                       const fullNames : boolean = false; const oneLine : boolean = false) : string;
var t : integer;
    token, forName : string;

  // MaxLength* z parametrów systemu; na grafiku tygodniowym bez obcinania
  function maxLen(param : string) : integer;
  begin
    if fullNames then result := MaxInt
                 else result := StrToInt(NVL(GetSystemParam(param),'1000'));
  end;

begin
  result := '';
  forName := Class_.FOR_name;
  if isBlank(forName) then forName := Class_.FOR_abbreviation;
  If Class_.FILL <> 100 Then result := '<FONT style="font-size:'+sizes[0]+'px;">'+intToStr(Class_.FILL)+'%'+'</FONT>';
  For t := 0 To High(descCodes) Do Begin
    Token := '';
    if fullNames and ((descCodes[t] = 'L') or (descCodes[t] = 'L+'))   then Token := fullNamesOf('L', Class_.CALC_LEC_IDS) else
    if fullNames and  (descCodes[t] = 'G')                             then Token := fullNamesOf('G', Class_.CALC_GRO_IDS) else
    if fullNames and  (descCodes[t] = 'S')                             then Token := Class_.SUB_name                       else
    if fullNames and  (descCodes[t] = 'F')                             then Token := forName                               else
    if fullNames and ((descCodes[t] = 'SF') or (descCodes[t] = 'SF+')) then Token := Class_.SUB_name+' ('+forName+')'      else
    if  descCodes[t]= 'L'          then Token := Copy(Class_.CALC_LECTURERS,   1, maxLen('MaxLengthCALC_LECTURERS'))    else
    if  descCodes[t]= 'L+'         then Token := fmain.LecToNames (Class_.calc_lec_ids)    else
    if  descCodes[t]= 'G'          then Token := Copy(Class_.CALC_GROUPS,      1, maxLen('MaxLengthCALC_GROUPS'))       else
    if  descCodes[t]= 'S'          then Token := Copy(Class_.SUB_abbreviation, 1, maxLen('MaxLengthSUB_abbreviation'))  else
    if  descCodes[t]= 'F'          then Token := Copy(Class_.FOR_abbreviation, 1, maxLen('MaxLengthFOR_abbreviation'))  else
    if  descCodes[t]= 'SF'         then Token := Copy(Class_.SUB_abbreviation+'('+Class_.FOR_abbreviation+')', 1, maxLen('MaxLengthSUB_abbreviation')) else
    if  descCodes[t]= 'SF+'        then Token := Class_.SUB_name+'('+Class_.FOR_abbreviation+')' else
    if  descCodes[t]= 'OWNER'      then Token := Copy(Class_.Owner,            1, maxLen('MaxLengthOwner'))             else
    if  descCodes[t]= 'CREATED_BY' then Token := Copy(Class_.Created_by,       1, maxLen('MaxLengthCreated_by'))        else
    if  descCodes[t]= 'NONE'       then {}                                                                              else
    if  descCodes[t]= 'DESC1'      then Token := Copy(Class_.desc1,            1, maxLen('MaxLengthDesc1'))             else
    if  descCodes[t]= 'DESC2'      then Token := Copy(Class_.desc2,            1, maxLen('MaxLengthDesc2'))             else
    if  descCodes[t]= 'DESC3'      then Token := Copy(Class_.desc3,            1, maxLen('MaxLengthDesc3'))             else
    if  descCodes[t]= 'DESC4'      then Token := Copy(Class_.desc4,            1, maxLen('MaxLengthDesc4'))             else
    if  descCodes[t]= 'ALL_RES'    then Token := Copy(Class_.CALC_ROOMS,       1, maxLen('MaxLengthCALC_ROOMS'))
    else token := Copy(ucommon.getResourcesByType(descCodes[t], Class_.CALC_RESCAT_IDS, Class_.CALC_ROOMS ), 1, maxLen('MaxLengthCALC_ROOMS'));

    // Link: ka¿da nazwa wyk³adowcy / grupy / zasobu prowadzi do jego rozk³adu
    If links[t] Then Token := linkResourceNames(descCodes[t], Token, Class_.CALC_LEC_IDS, Class_.CALC_GRO_IDS, Class_.CALC_ROM_IDS, Class_.CALC_RESCAT_IDS, weekSuffix);

    If Not isBlank(Token) Then Begin
      Token := '<FONT style="font-size:'+sizes[t]+'px;">'+Token+'</FONT>';
      If bolds[t] Then Token := '<B>'+Token+'</B>';
    End;
    result := Merge(result, Token, iif(oneLine, ' - ', '<BR/>'));
  End;
  // w jednej linii: bez zawijania - w w¹skiej komórce przegl¹darka ³ama³aby tekst na spacjach
  If oneLine and not isBlank(result) Then result := '<SPAN style="white-space:nowrap;">'+result+'</SPAN>';
end;

procedure TFWWWGenerator.ComboSortOrderChange(Sender: TObject);
begin
  inherited;
  currentPeriodChange(self);
end;

// index.html na telefonie (ekran jak w @media indexPageHead): klikniêcie linku z data-week-plan otwiera plan tygodnia
// z dzisiejsz¹ dat¹ - przed semestrem / miêdzy tygodniami najbli¿szy nastêpny, po semestrze ostatni.
// Na serwerze www sprawdza, czy plan istnieje (HEAD) - jeœli nie, otwiera grafik semestralny. weeks: ["od","do"],...
function weekPlanScript(const weeks : string) : string;
begin
  result :=
    '<script>'+#13#10+
    '(function () {'+#13#10+
    '  var weeks = ['+weeks+'];'+#13#10+
    '  function pad(n) { return (n < 10 ? "0" : "") + n; }'+#13#10+
    '  function today() { var d = new Date(); return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()); }'+#13#10+
    '  function weekFor(day) { for (var i = 0; i < weeks.length; i++) if (day <= weeks[i][1]) return weeks[i]; return weeks[weeks.length - 1]; }'+#13#10+
    '  document.addEventListener("click", function (e) {'+#13#10+
    '    var a = e.target.closest ? e.target.closest("a[data-week-plan]") : null;'+#13#10+
    '    if (!a || !weeks.length || !window.matchMedia || !window.matchMedia("(max-width: 760px)").matches) return;'+#13#10+
    '    if (e.ctrlKey || e.metaKey || e.shiftKey || e.altKey) return;'+#13#10+
    '    var w = weekFor(today()), url = a.getAttribute("data-week-plan") + "_" + w[0] + "_" + w[1] + ".htm";'+#13#10+
    '    e.preventDefault();'+#13#10+
    '    if (location.protocol.indexOf("http") !== 0 || !window.fetch) { location.href = url; return; }'+#13#10+
    '    fetch(url, { method: "HEAD" }).then(function (r) { location.href = r.ok ? url : a.href; }, function () { location.href = a.href; });'+#13#10+
    '  });'+#13#10+
    '})();'+#13#10+
    '</script>';
end;

Procedure TFWWWGenerator.CalendarToHTML(
           pPeriodId: String;
           presId : string;
           presType : string;
           D1, D2, D3, D4, D5 : shortString;
           Header, Footer : TStrings;
           ShowLegend : Boolean;
           LegendMode : Integer;
           AddCreationDate : Integer;
           ColoringIndex : shortString;
           CellWIDTH, CELLHEIGHT, CELLSIZE : ShortString;
           S1, S2, S3, S4, S5 : ShortString;
           B1, B2, B3, B4, B5 : Boolean;
           FileName : ShortString;
           pRepeatMonthNames : boolean; //powtarzaj nazwy miesiecy
           pHideEmptyRows    : boolean;  //ukrywaj puste wiersze
           pHideDows         : string;
           pSpan             : integer;  //merge
           pspanEmptyCells   : boolean;
           ptransposition : boolean;
           pVerticalLines : boolean;
           notes_before : boolean;
           notes_after : boolean;
           pdfPrintOut, pdfg, pdfl, pdfo, pdfs : boolean;
           weeklyView : boolean;
           const LegendColorBy : Integer = 0;
           // kolumna "Link" (Plik | Drukuj): nazwy jako linki do rozk³adów; domyœlnie bez linków (stare wywo³ania, stare pliki ustawieñ)
           const Link1 : Boolean = false; const Link2 : Boolean = false; const Link3 : Boolean = false;
           const Link4 : Boolean = false; const Link5 : Boolean = false;
           // "PrzejdŸ do planu tygodnia": nad datami przyciski do planów tygodniowych (UFWeeklySchoolPlan),
           // tworzonych razem z grafikiem; domyœlnie wy³¹czone (stare wywo³ania)
           const WeekPlans : Boolean = false
    );

    Var F : TextFile;
        Status : Integer;
        Class_ : TClass_;
        sHeader, sFooter : String;
        fuse : Integer;
        currentChartClasses : tcurrentChartClasses;
        classList : TclassList;
        ReservationsCache     : tReservationsCache;

    Var Lgnd : Array Of Record Name, ShortCut : String;  Colour : Integer; End;
        LgndCnt : integer;

    //--------------------------------------------------------
    procedure htmlToPdf (fileName : String; pdfg,pdfl,pdfo,pdfs : boolean);
    Var parameters : String;
        exeName : String;
        pdfFileName : String;
    begin
      exeName := ApplicationDir+'\wkhtmltopdf.exe';
      pdfFileName := searchAndreplace(filename,'.htm','.pdf');

      parameters := '"'+filename+'" "'+ pdfFileName +'"';
      if pdfg then parameters := '-g ' + parameters;
      if pdfl then parameters := '-l ' + parameters;
      if pdfo then parameters := '-O Landscape ' + parameters;
      if pdfs then parameters := '-s A3 ' + parameters;
      if not fileexists(exeName) then SError('Ups.. Utworzenie pdf nie powiedzie siê, poniewa¿ nie odnaleziono pliku: '+exeName+cr);
      {if not fsettings.Debug.Checked then}
      //ShellApi.ShellExecute(Application.MainForm.Handle,'open',PChar(exeName), PChar(parameters),'',SW_HIDE);
      fmain.wlog(exeName+' '+parameters);
      executeFileAndWait(exeName+' '+parameters);
    end;

    //--------------------------------------------------------
    function DrawRect (
      Class_ : TClass_;
      D1, D2, D3, D4, D5 : shortString;
      S1, S2, S3, S4, S5 : ShortString;
      B1, B2, B3, B4, B5 : Boolean;
      ColoringIndex : shortString;
      CellWIDTH : shortString) : string;

      procedure writeLn(s : string);
      begin
       result := result + s;
      end;

      //--------------------------------------------------------
      Procedure AddCell(Command, S, Color : String);
      var width : String;
      Begin
        If isBlank(S) Then S := '&nbsp';
        width := '';
        if  CellWIDTH <> '' then  width := ' WIDTH="'+CellWIDTH+'"' ;
        If Color <> '0' Then Writeln( '<TD HEIGHT="'+CELLHEIGHT+'" '+width+Command+' BGCOLOR="'+Color+'">'+S+'</TD>')
                        Else Writeln( '<TD HEIGHT="'+CELLHEIGHT+'" '+width+Command+' >'+S+'</TD>')
      End;

    //--------------------------------------------------------
     Procedure Common (Counter : Integer; CommonAttr : TColors);
     Var t : Integer;
         Colour : Integer;
         S : String;
     Begin
       // for reservation show always form regardless of view settings
       If Class_.FOR_KIND = 'R' Then Begin
         AddCell('',Copy(Class_.FOR_abbreviation,1,StrToInt(NVL(GetSystemParam('MaxLengthFOR_abbreviation'),'1000'))),'"silver"');
         Exit;
       End;

       // dla non reservations do:
       If Counter > 0 Then
       Begin
         If ColoringIndex <> 'None' Then Begin
           Colour := 0;
           For t:=0 To Counter-1 Do Begin
             Colour := Colour + CommonAttr[t];
           End;
           Colour := Colour div Counter; //average
         End;
       End
       Else Colour := clRed {ikona alert};

       S := classCellText(Class_, [D1, D2, D3, D4, D5], [S1, S2, S3, S4, S5], [B1, B2, B3, B4, B5], [Link1, Link2, Link3, Link4, Link5], '', weeklyView,
                        TCheckBox(FSettings.FindComponent(iif(presType = 'LEC', 'L', iif(presType = 'GRO', 'G', 'R')) + 'OneLine')).Checked);

       If Class_.FILL <> 100 Then AddCell('BORDERCOLORDARK=red BORDERCOLORLIGHT=RED',S,DelphiColourToHTML(Colour))
                             Else AddCell('',S,DelphiColourToHTML(Colour));

     End;

    //--------------------------------------------------------
     Var CommonAttr : TColors;

    //--------------------------------------------------------
     procedure DrawL;
     var Count,t : Integer;
     begin
       Count := WordCount(Class_.CALC_LEC_IDS, [';']);
       If Count > maxInClass Then Count := maxInClass;
       For t := 1 To Count Do CommonAttr[t-1] := dmodule.LecturerGetColour(ExtractWord(t,Class_.CALC_LEC_IDS, [';']));
       Common(Count, CommonAttr);
     end;

    //--------------------------------------------------------
     procedure DrawG;
     var Count,t : Integer;
     begin
       Count := WordCount(Class_.CALC_GRO_IDS, [';']);
       If Count > maxInClass Then Count := maxInClass;
       For t := 1 To Count Do CommonAttr[t-1] := dmodule.GroupGetColour(ExtractWord(t,Class_.CALC_GRO_IDS, [';']));
       Common(Count, CommonAttr);
     end;

    //--------------------------------------------------------
     procedure DrawR;
     var Count,t : Integer;
         resourceIdList : string;
     begin
       if ColoringIndex = 'ALL_RES' then resourceIdList := Class_.CALC_ROM_IDS
                                    else resourceIdList := ucommon.getResourcesByType(ColoringIndex, Class_.CALC_RESCAT_IDS, Class_.CALC_ROM_IDS );
       Count := WordCount(resourceIdList, [';']);
       If Count > maxInClass Then Count := maxInClass;
       For t := 1 To Count Do CommonAttr[t-1] := dmodule.RoomGetColour(ExtractWord(t,resourceIdList, [';']));
       Common(Count, CommonAttr);
     end;

    //--------------------------------------------------------
     procedure DrawDesc;
     begin
       if ColoringIndex = 'DESC1' then begin if not isBlank(Class_.desc1) then CommonAttr[0] := clRed else CommonAttr[0] := clSilver; end;
       if ColoringIndex = 'DESC2' then begin if not isBlank(Class_.desc2) then CommonAttr[0] := clRed else CommonAttr[0] := clSilver; end;
       if ColoringIndex = 'DESC3' then begin if not isBlank(Class_.desc3) then CommonAttr[0] := clRed else CommonAttr[0] := clSilver; end;
       if ColoringIndex = 'DESC4' then begin if not isBlank(Class_.desc4) then CommonAttr[0] := clRed else CommonAttr[0] := clSilver; end;
       Common(1, CommonAttr);
     end;

    //--------------------------------------------------------
     procedure DrawS;
     begin
       CommonAttr[0] := Class_.SUB_COLOUR;
       Common(1, CommonAttr);
     end;

    //--------------------------------------------------------
     procedure DrawF;
      begin
       CommonAttr[0] := Class_.FOR_COLOUR;
       Common(1, CommonAttr);
      end;

    //--------------------------------------------------------
     procedure DrawOwner;
      begin
       CommonAttr[0] := Class_.OWNER_COLOUR;
       Common(1, CommonAttr);
      end;

    //--------------------------------------------------------
     procedure DrawCreatedBy;
      begin
       CommonAttr[0] := Class_.CREATOR_COLOUR;
       Common(1, CommonAttr);
      end;

    //--------------------------------------------------------
     procedure DrawClass;
      begin
       CommonAttr[0] := Class_.class_colour;
       Common(1, CommonAttr);
      end;

    //--------------------------------------------------------
     procedure DrawEmpty;
      begin
       Common(1, CommonAttr);
      end;

    // -------- DrawCell ---------------------------------
     Begin
      result := '';
      if ColoringIndex = 'L'          then DrawL         else
      if ColoringIndex = 'G'          then DrawG         else
      if ColoringIndex = 'S'          then DrawS         else
      if ColoringIndex = 'F'          then DrawF         else
      if ColoringIndex = 'OWNER'      then DrawOwner     else
      if ColoringIndex = 'CREATED_BY' then DrawCreatedBy else
      if ColoringIndex = 'CLASS'      then DrawClass     else
      if ColoringIndex = 'NONE'       then DrawEmpty     else
      if ColoringIndex = 'DESC1'      then DrawDesc{red color for description} else
      if ColoringIndex = 'DESC2'      then DrawDesc{red color for description} else
      if ColoringIndex = 'DESC3'      then DrawDesc{red color for description} else
      if ColoringIndex = 'DESC4'      then DrawDesc{red color for description} else
      if ColoringIndex = 'ALL_RES'    then DrawR     else DrawR;
    End;
    // -------- END DrawCell ---------------------------------

    //--------------------------------------------------------
    function RefreshLegend : integer;
      var periodClause : String;
          weekVisibilityClause : string;
          LegendRowNumber : Integer;
          MaxL : Integer;
          ChildsAndParents : string;
          groupByGroup : boolean;
          groupLabelExpr, groupSelect, groupByCol : string;
          outerScopeClause : string;
    const
      LEGEND_COLOR_SUBJECT  = 0;
      LEGEND_COLOR_GROUP    = 1;
      LEGEND_COLOR_LECTURER = 2;
      LEGEND_COLOR_FORM     = 3;
      LEGEND_COLOR_ROOM     = 4;
    begin
    ChildsAndParents := '('+replace(getChildsAndParents(presId, '', true, false, printMode),';',',')+')';  //2024.07.25 ignoreExclusiveParent=false
    MaxL := StrToInt(NVL(GetSystemParam('MaxLecturersInLegend'),'1000'));

    //ZMIANA_20270711: additional grouping by GROUPS.NAME in legend (bit 8 of LegendMode).
    //groupLabelExpr is a scalar correlated subquery (not a join!) so a class linked to several groups
    //produces ONE combined label (e.g. 'GR1,GR2') instead of fanning out into duplicate/double-counted rows.
    groupByGroup := (LegendMode and 8 = 8);
    groupLabelExpr := 'NVL((SELECT LISTAGG(G.NAME, '','') WITHIN GROUP (ORDER BY G.NAME) FROM GRO_CLA GC, GROUPS G WHERE GC.CLA_ID = CLA.ID AND GC.IS_CHILD = ''N'' AND G.ID = GC.GRO_ID), ''Brak grupy'')';
    if groupByGroup then begin
      groupSelect := ' || '' '' || '+groupLabelExpr;
      groupByCol  := ','+groupLabelExpr;
    end else begin
      groupSelect := '';
      groupByCol  := '';
    end;

    //ZMIANA_20270721: "Kolory w legendzie" (FSettings) -- LegendColorBy selects which dimension the legend's outer
    //entries (and thus the colours used both here and on the calendar cells) enumerate: 0=Przedmiot (default,
    //backward compatible), 1=Grupa, 2=Wykladowca, 3=Forma, 4=Sala. outerScopeClause replaces the old hardcoded
    //CLA.SUB_ID=:SUB_ID in every inner query below with the right scoping condition for whichever dimension is
    //currently selected. Adding a further dimension means adding one more branch here and one more outer-query
    //variant per presType (LEC/GRO/ROM), nothing else in this function changes.
    if LegendColorBy = LEGEND_COLOR_GROUP then
      outerScopeClause := 'CLA.ID in (select CLA_ID from GRO_CLA where GRO_ID = :SUB_ID and IS_CHILD=''N'') '
    else if LegendColorBy = LEGEND_COLOR_LECTURER then
      outerScopeClause := 'CLA.ID in (select CLA_ID from LEC_CLA where LEC_ID = :SUB_ID and IS_CHILD=''N'') '
    else if LegendColorBy = LEGEND_COLOR_FORM then
      outerScopeClause := 'CLA.FOR_ID    = :SUB_ID '
    else if LegendColorBy = LEGEND_COLOR_ROOM then
      outerScopeClause := 'CLA.ID in (select CLA_ID from ROM_CLA where ROM_ID = :SUB_ID and IS_CHILD=''N'') '
    else
      outerScopeClause := 'CLA.SUB_ID     = :SUB_ID ';

    For LegendRowNumber := 1 To High(Lgnd) Do Begin
     Lgnd[LegendRowNumber].Name     := '';
     Lgnd[LegendRowNumber].ShortCut := '';
     Lgnd[LegendRowNumber].Colour   := 0;
    End;

    setLength(Lgnd, MaxLegendPositions+1);
    LegendRowNumber := 0;
    With DModule Do Begin

     periodClause  :=UCommon.getWhereClausefromPeriod('ID = ' + pPeriodId ,'CLA.');
     weekVisibilityClause := UCommon.getWeekVisibilityClause(pPeriodId);

     if (presType='LEC') and (LegendColorBy=LEGEND_COLOR_SUBJECT) then
        OpenSQL('SELECT DISTINCT SUB.ID, SUB.NAME, SUB.ABBREVIATION, SUB.COLOUR '+
                '  FROM CLASSES CLA, SUBJECTS SUB, LEC_CLA '+
                ' WHERE CLA_ID = CLA.ID'+
                '   AND LEC_ID in '+ChildsAndParents+
                '   AND LEC_CLA.IS_CHILD = ''N'' '+
                '   AND CLA.SUB_ID = SUB.ID AND SUB.ID<>-1 AND SUB.ID<>-2 '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY SUB.NAME');

     if (presType='LEC') and (LegendColorBy=LEGEND_COLOR_GROUP) then
        OpenSQL('SELECT DISTINCT GRO.ID, GRO.NAME, GRO.ABBREVIATION, GRO.COLOUR '+
                '  FROM CLASSES CLA, GROUPS GRO, GRO_CLA GCO, LEC_CLA '+
                ' WHERE LEC_CLA.CLA_ID = CLA.ID'+
                '   AND LEC_CLA.LEC_ID in '+ChildsAndParents+
                '   AND LEC_CLA.IS_CHILD = ''N'' '+
                '   AND GCO.CLA_ID = CLA.ID AND GCO.GRO_ID = GRO.ID AND GCO.IS_CHILD = ''N'' '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY GRO.NAME');

     if (presType='LEC') and (LegendColorBy=LEGEND_COLOR_LECTURER) then
        OpenSQL('SELECT DISTINCT LEC.ID, '+sql_LECNAME+' LEC_NAME, LEC.ABBREVIATION, LEC.COLOUR '+
                '  FROM CLASSES CLA, LECTURERS LEC, LEC_CLA '+
                ' WHERE LEC_CLA.CLA_ID = CLA.ID'+
                '   AND LEC_CLA.LEC_ID = LEC.ID'+
                '   AND LEC_CLA.LEC_ID in '+ChildsAndParents+
                '   AND LEC_CLA.IS_CHILD = ''N'' '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY LEC_NAME');

     if (presType='LEC') and (LegendColorBy=LEGEND_COLOR_FORM) then
        OpenSQL('SELECT DISTINCT FORM.ID, FORM.NAME, FORM.ABBREVIATION, FORM.COLOUR '+
                '  FROM CLASSES CLA, FORMS FORM, LEC_CLA '+
                ' WHERE LEC_CLA.CLA_ID = CLA.ID'+
                '   AND LEC_CLA.LEC_ID in '+ChildsAndParents+
                '   AND LEC_CLA.IS_CHILD = ''N'' '+
                '   AND FORM.ID = CLA.FOR_ID '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY FORM.NAME');

     if (presType='LEC') and (LegendColorBy=LEGEND_COLOR_ROOM) then
        OpenSQL('SELECT DISTINCT ROM.ID, ROM.NAME, ROM.NAME, ROM.COLOUR '+
                '  FROM CLASSES CLA, ROOMS ROM, ROM_CLA RCO, LEC_CLA '+
                ' WHERE LEC_CLA.CLA_ID = CLA.ID'+
                '   AND LEC_CLA.LEC_ID in '+ChildsAndParents+
                '   AND LEC_CLA.IS_CHILD = ''N'' '+
                '   AND RCO.CLA_ID = CLA.ID AND RCO.ROM_ID = ROM.ID AND RCO.IS_CHILD = ''N'' '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY ROM.NAME');

      if (presType='GRO') and (LegendColorBy=LEGEND_COLOR_SUBJECT) then
        OpenSQL('SELECT DISTINCT SUB.ID, SUB.NAME, SUB.ABBREVIATION, SUB.COLOUR '+
                '  FROM CLASSES CLA, SUBJECTS SUB, GRO_CLA '+
                ' WHERE CLA_ID = CLA.ID'+
                '   AND GRO_ID in '+ChildsAndParents+
                '   AND GRO_CLA.IS_CHILD = ''N'' '+
                '   AND CLA.SUB_ID = SUB.ID AND SUB.ID<>-1 AND SUB.ID<>-2 '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY SUB.NAME');

      if (presType='GRO') and (LegendColorBy=LEGEND_COLOR_GROUP) then
        OpenSQL('SELECT DISTINCT GRO.ID, GRO.NAME, GRO.ABBREVIATION, GRO.COLOUR '+
                '  FROM CLASSES CLA, GROUPS GRO, GRO_CLA '+
                ' WHERE GRO_CLA.CLA_ID = CLA.ID'+
                '   AND GRO_CLA.GRO_ID = GRO.ID'+
                '   AND GRO_CLA.GRO_ID in '+ChildsAndParents+
                '   AND GRO_CLA.IS_CHILD = ''N'' '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY GRO.NAME');

      if (presType='GRO') and (LegendColorBy=LEGEND_COLOR_LECTURER) then
        OpenSQL('SELECT DISTINCT LEC.ID, '+sql_LECNAME+' LEC_NAME, LEC.ABBREVIATION, LEC.COLOUR '+
                '  FROM CLASSES CLA, LECTURERS LEC, LEC_CLA LCO, GRO_CLA '+
                ' WHERE GRO_CLA.CLA_ID = CLA.ID'+
                '   AND GRO_CLA.GRO_ID in '+ChildsAndParents+
                '   AND GRO_CLA.IS_CHILD = ''N'' '+
                '   AND LCO.CLA_ID = CLA.ID AND LCO.LEC_ID = LEC.ID AND LCO.IS_CHILD = ''N'' '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY LEC_NAME');

      if (presType='GRO') and (LegendColorBy=LEGEND_COLOR_FORM) then
        OpenSQL('SELECT DISTINCT FORM.ID, FORM.NAME, FORM.ABBREVIATION, FORM.COLOUR '+
                '  FROM CLASSES CLA, FORMS FORM, GRO_CLA '+
                ' WHERE GRO_CLA.CLA_ID = CLA.ID'+
                '   AND GRO_CLA.GRO_ID in '+ChildsAndParents+
                '   AND GRO_CLA.IS_CHILD = ''N'' '+
                '   AND FORM.ID = CLA.FOR_ID '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY FORM.NAME');

      if (presType='GRO') and (LegendColorBy=LEGEND_COLOR_ROOM) then
        OpenSQL('SELECT DISTINCT ROM.ID, ROM.NAME, ROM.NAME, ROM.COLOUR '+
                '  FROM CLASSES CLA, ROOMS ROM, ROM_CLA RCO, GRO_CLA '+
                ' WHERE GRO_CLA.CLA_ID = CLA.ID'+
                '   AND GRO_CLA.GRO_ID in '+ChildsAndParents+
                '   AND GRO_CLA.IS_CHILD = ''N'' '+
                '   AND RCO.CLA_ID = CLA.ID AND RCO.ROM_ID = ROM.ID AND RCO.IS_CHILD = ''N'' '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY ROM.NAME');

      if (presType='ROM') and (LegendColorBy=LEGEND_COLOR_SUBJECT) then
        OpenSQL('SELECT DISTINCT SUB.ID, SUB.NAME, SUB.ABBREVIATION, SUB.COLOUR '+
                '  FROM CLASSES CLA, SUBJECTS SUB, ROM_CLA '+
                ' WHERE CLA_ID = CLA.ID'+
                '   AND ROM_ID in '+ChildsAndParents+
                '   AND ROM_CLA.IS_CHILD = ''N'' '+
                '   AND CLA.SUB_ID = SUB.ID AND SUB.ID<>-1 AND SUB.ID<>-2 '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY SUB.NAME');

      if (presType='ROM') and (LegendColorBy=LEGEND_COLOR_GROUP) then
        OpenSQL('SELECT DISTINCT GRO.ID, GRO.NAME, GRO.ABBREVIATION, GRO.COLOUR '+
                '  FROM CLASSES CLA, GROUPS GRO, GRO_CLA GCO, ROM_CLA '+
                ' WHERE ROM_CLA.CLA_ID = CLA.ID'+
                '   AND ROM_CLA.ROM_ID in '+ChildsAndParents+
                '   AND ROM_CLA.IS_CHILD = ''N'' '+
                '   AND GCO.CLA_ID = CLA.ID AND GCO.GRO_ID = GRO.ID AND GCO.IS_CHILD = ''N'' '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY GRO.NAME');

      if (presType='ROM') and (LegendColorBy=LEGEND_COLOR_LECTURER) then
        OpenSQL('SELECT DISTINCT LEC.ID, '+sql_LECNAME+' LEC_NAME, LEC.ABBREVIATION, LEC.COLOUR '+
                '  FROM CLASSES CLA, LECTURERS LEC, LEC_CLA LCO, ROM_CLA '+
                ' WHERE ROM_CLA.CLA_ID = CLA.ID'+
                '   AND ROM_CLA.ROM_ID in '+ChildsAndParents+
                '   AND ROM_CLA.IS_CHILD = ''N'' '+
                '   AND LCO.CLA_ID = CLA.ID AND LCO.LEC_ID = LEC.ID AND LCO.IS_CHILD = ''N'' '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY LEC_NAME');

      if (presType='ROM') and (LegendColorBy=LEGEND_COLOR_FORM) then
        OpenSQL('SELECT DISTINCT FORM.ID, FORM.NAME, FORM.ABBREVIATION, FORM.COLOUR '+
                '  FROM CLASSES CLA, FORMS FORM, ROM_CLA '+
                ' WHERE ROM_CLA.CLA_ID = CLA.ID'+
                '   AND ROM_CLA.ROM_ID in '+ChildsAndParents+
                '   AND ROM_CLA.IS_CHILD = ''N'' '+
                '   AND FORM.ID = CLA.FOR_ID '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY FORM.NAME');

      if (presType='ROM') and (LegendColorBy=LEGEND_COLOR_ROOM) then
        OpenSQL('SELECT DISTINCT ROM.ID, ROM.NAME, ROM.NAME, ROM.COLOUR '+
                '  FROM CLASSES CLA, ROOMS ROM, ROM_CLA '+
                ' WHERE ROM_CLA.CLA_ID = CLA.ID'+
                '   AND ROM_CLA.ROM_ID = ROM.ID'+
                '   AND ROM_CLA.ROM_ID in '+ChildsAndParents+
                '   AND ROM_CLA.IS_CHILD = ''N'' '+
                '   AND '+periodClause+weekVisibilityClause+' '+
                'ORDER BY ROM.NAME');

     While Not QWork.Eof Do Begin
      LegendRowNumber := LegendRowNumber + 1;
      if LegendRowNumber > MaxLegendPositions then begin
       //SError('Wyst¹pi³o zdarzenie "t > MaxLegendPositions"(1). t = '+inttostr(t)+', zg³oœ problem serwisowi');
       MaxLegendPositions := MaxLegendPositions + 100;
       setLength(Lgnd, MaxLegendPositions+1);
      end;
      Lgnd[LegendRowNumber].Name     := QWork.Fields[1].AsString;

      if (D1='SF+') OR (D2='SF+') OR (D3='SF+') OR (D4='SF+') OR (D5='SF+') then
        Lgnd[LegendRowNumber].ShortCut := ''
      else
        Lgnd[LegendRowNumber].ShortCut := QWork.Fields[2].AsString;

      Lgnd[LegendRowNumber].Colour   := QWork.Fields[3].AsInteger;

      LegendRowNumber := LegendRowNumber + 1;
      if LegendRowNumber > MaxLegendPositions then begin
       MaxLegendPositions := MaxLegendPositions + 100;
       setLength(Lgnd, MaxLegendPositions+1);
      end;
      Lgnd[LegendRowNumber].Name     := '';
      Lgnd[LegendRowNumber].ShortCut := '';
      Lgnd[LegendRowNumber].Colour   := 0;

      //no summary mode
      //no summary, no group mode -- unchanged, original behaviour (backward compatible)
      if (LegendMode and 1 = 0) and (not groupByGroup) then begin
        if presType='LEC' then
         OpenSQL2('SELECT DISTINCT lec.abbreviation, '+sql_LECNAME+' NAME, NULL '+
                  'FROM CLASSES CLA'+
                  '   , LEC_CLA'+
                  '   , LECTURERS LEC'+
                  '   , LEC_CLA LEC_CLA2 '+   //  LEC_CLA2 >- CLA -< LEC_CLA >- LEC
                  'WHERE LEC_CLA2.CLA_ID =  CLA.ID '+
                    'AND LEC_CLA.LEC_ID =  LEC.ID(+) '+
                    'AND LEC_CLA.CLA_ID =  CLA.ID '+
                    'AND LEC_CLA2.LEC_ID in '+ChildsAndParents+
                    'AND '+outerScopeClause+
                    'AND '+periodClause+weekVisibilityClause+' '+
                  'ORDER BY 1'
                , 'SUB_ID='+QWork.Fields[0].AsString);

        if presType='GRO' then
         OpenSQL2('SELECT DISTINCT lec.abbreviation, '+sql_LECNAME+' NAME, NULL '+
                  'FROM CLASSES CLA'+
                  '   , LEC_CLA'+
                  '   , LECTURERS LEC'+
                  '   , GRO_CLA '+   //  GRO_CLA >- CLA -< LEC_CLA >- LEC
                  'WHERE GRO_CLA.CLA_ID =  CLA.ID '+
                    'AND LEC_CLA.LEC_ID =  LEC.ID(+) '+
                    'AND LEC_CLA.CLA_ID =  CLA.ID '+
                    'AND GRO_CLA.GRO_ID in '+ChildsAndParents+
                    'AND '+outerScopeClause+
                    'AND '+periodClause+weekVisibilityClause+' '+
                  'ORDER BY 1'
                , 'SUB_ID='+QWork.Fields[0].AsString);

        if presType='ROM' then
         OpenSQL2('SELECT DISTINCT lec.abbreviation, '+sql_LECNAME+' NAME, NULL '+
                  'FROM CLASSES CLA'+
                  '   , LEC_CLA'+
                  '   , LECTURERS LEC'+
                  '   , ROM_CLA '+   //  ROM_CLA >- CLA -< LEC_CLA >- LEC
                  'WHERE ROM_CLA.CLA_ID =  CLA.ID '+
                    'AND LEC_CLA.LEC_ID =  LEC.ID(+) '+
                    'AND LEC_CLA.CLA_ID =  CLA.ID '+
                    'AND ROM_CLA.ROM_ID in '+ChildsAndParents+
                    'AND '+outerScopeClause+
                    'AND '+periodClause+weekVisibilityClause+' '+
                  'ORDER BY 1'
                , 'SUB_ID='+QWork.Fields[0].AsString);
      end;

      //ZMIANA_20270711b: group-only mode (Summary off, SummaryGroup on) -- exclusively lists class counts per group combination.
      //Oracle forbids a subquery expression directly in GROUP BY (ORA-22818), so the label is computed once in an inline
      //view (o.GRP) and the outer query groups by that column instead of by the subquery itself.
      if (LegendMode and 1 = 0) and groupByGroup then begin
        if presType='LEC' then
         OpenSQL2('SELECT NULL, NULL NAME, o.GRP || '' '' || TO_CHAR(COUNT(*)) FROM ('+
                  'SELECT CLA.ID, '+groupLabelExpr+' GRP '+
                  'FROM CLASSES CLA'+
                  '   , LEC_CLA LEC_CLA2 '+   //  LEC_CLA2 >- CLA -< LEC
                  'WHERE LEC_CLA2.CLA_ID =  CLA.ID '+
                    'AND LEC_CLA2.LEC_ID in '+ChildsAndParents+
                    'AND '+outerScopeClause+
                    'AND '+periodClause+weekVisibilityClause+
                  ') o '+
                  'GROUP BY o.GRP '+
                  'ORDER BY 3'
                , 'SUB_ID='+QWork.Fields[0].AsString);

        if presType='GRO' then
         OpenSQL2('SELECT NULL, NULL NAME, o.GRP || '' '' || TO_CHAR(COUNT(*)) FROM ('+
                  'SELECT CLA.ID, '+groupLabelExpr+' GRP '+
                  'FROM CLASSES CLA '+
                  'WHERE CLA.ID in (SELECT CLA_ID FROM GRO_CLA where IS_CHILD = ''N'' and  GRO_ID in '+ChildsAndParents+' ) '+
                    'AND '+outerScopeClause+
                    'AND '+periodClause+weekVisibilityClause+
                  ') o '+
                  'GROUP BY o.GRP '+
                  'ORDER BY 3'
                , 'SUB_ID='+QWork.Fields[0].AsString);

        if presType='ROM' then
         OpenSQL2('SELECT NULL, NULL NAME, o.GRP || '' '' || TO_CHAR(COUNT(*)) FROM ('+
                  'SELECT CLA.ID, '+groupLabelExpr+' GRP '+
                  'FROM CLASSES CLA '+
                  'WHERE CLA.ID in (SELECT CLA_ID FROM ROM_CLA where IS_CHILD = ''N'' and  ROM_ID in '+ChildsAndParents+' ) '+
                    'AND '+outerScopeClause+
                    'AND '+periodClause+weekVisibilityClause+
                  ') o '+
                  'GROUP BY o.GRP '+
                  'ORDER BY 3'
                , 'SUB_ID='+QWork.Fields[0].AsString);
      end;

      //summary mode. When groupByGroup is set, wrapped in an inline view for the same ORA-22818 reason as above;
      //when not set, the SQL is byte-identical to the original (pre-group-feature) query -- backward compatible.
      if (LegendMode and 1 = 1) then begin
        if presType='LEC' then begin
         if not groupByGroup then
          //todo:  2025.09.10 Change the query around LEC_CLA like it was done for GRO_CLA in section GRO
          OpenSQL2('SELECT lec.abbreviation, '+sql_LECNAME+' NAME, FORM.abbreviation || '' '' || SUM( GRIDS.DURATION*CLA.FILL/100), FORM.SORT_ORDER_ON_REPORTS '+
                  'FROM CLASSES CLA'+
                  '   , FORMS FORM'+
                  '   , GRIDS '+
                  '   , LEC_CLA'+
                  '   , LECTURERS LEC'+
                  '   , LEC_CLA LEC_CLA2 '+   //  LEC_CLA2 >- CLA -< LEC_CLA >- LEC
                  'WHERE LEC_CLA2.CLA_ID =  CLA.ID '+
                    'AND LEC_CLA.LEC_ID =  LEC.ID(+) '+
                    'AND LEC_CLA.CLA_ID(+) =  CLA.ID '+
                    'AND LEC_CLA2.LEC_ID in '+ChildsAndParents+
                    'AND '+outerScopeClause+
                    'AND LEC_CLA.IS_CHILD = ''N'' '+
                    'AND '+periodClause+weekVisibilityClause+' '+
                    'AND FORM.ID = CLA.FOR_ID '+
                    'and cla.hour = grids.no '+
                    'GROUP BY lec.abbreviation, LEC.TITLE, LEC.FIRST_NAME, LEC.LAST_NAME,FORM.abbreviation,FORM.SORT_ORDER_ON_REPORTS '+
                  'ORDER BY FORM.SORT_ORDER_ON_REPORTS'
                , 'SUB_ID='+QWork.Fields[0].AsString)
         else
          OpenSQL2('SELECT o.abbreviation, o.NAME, o.FORM_ABBR || '' '' || o.GRP || '' '' || SUM(o.DUR), o.SORT FROM ('+
                  'SELECT lec.abbreviation abbreviation, '+sql_LECNAME+' NAME, FORM.abbreviation FORM_ABBR, GRIDS.DURATION*CLA.FILL/100 DUR, FORM.SORT_ORDER_ON_REPORTS SORT, '+groupLabelExpr+' GRP '+
                  'FROM CLASSES CLA'+
                  '   , FORMS FORM'+
                  '   , GRIDS '+
                  '   , LEC_CLA'+
                  '   , LECTURERS LEC'+
                  '   , LEC_CLA LEC_CLA2 '+   //  LEC_CLA2 >- CLA -< LEC_CLA >- LEC
                  'WHERE LEC_CLA2.CLA_ID =  CLA.ID '+
                    'AND LEC_CLA.LEC_ID =  LEC.ID(+) '+
                    'AND LEC_CLA.CLA_ID(+) =  CLA.ID '+
                    'AND LEC_CLA2.LEC_ID in '+ChildsAndParents+
                    'AND '+outerScopeClause+
                    'AND LEC_CLA.IS_CHILD = ''N'' '+
                    'AND '+periodClause+weekVisibilityClause+' '+
                    'AND FORM.ID = CLA.FOR_ID '+
                    'and cla.hour = grids.no '+
                  ') o '+
                  'GROUP BY o.abbreviation, o.NAME, o.FORM_ABBR, o.SORT, o.GRP '+
                  'ORDER BY o.SORT'
                , 'SUB_ID='+QWork.Fields[0].AsString);
        end;
        if presType='GRO' then begin
         if not groupByGroup then
          OpenSQL2('SELECT lec.abbreviation, '+sql_LECNAME+' NAME, FORM.abbreviation|| '' '' || SUM( GRIDS.DURATION*CLA.FILL/100), FORM.SORT_ORDER_ON_REPORTS '+
                  'FROM CLASSES CLA'+
                  '   , FORMS FORM'+
                  '   , GRIDS '+
                  '   , LEC_CLA'+
                  '   , LECTURERS LEC '+
                  //'   , GRO_CLA '+
                   //  GRO_CLA >- CLA -< LEC_CLA >- LEC
                  //'WHERE GRO_CLA.CLA_ID =  CLA.ID '+
                    'WHERE LEC_CLA.LEC_ID =  LEC.ID(+) '+
                    'AND LEC_CLA.CLA_ID(+) =  CLA.ID '+
                    //'AND GRO_CLA.GRO_ID in '+ChildsAndParents+
                    'AND '+outerScopeClause+
                    //'AND GRO_CLA.IS_CHILD = ''N'' '+
                    'AND CLA.ID in (SELECT CLA_ID FROM GRO_CLA where IS_CHILD = ''N'' and  GRO_ID in '+ChildsAndParents+' ) '+
                    'AND '+periodClause+weekVisibilityClause+' '+
                    'AND FORM.ID = CLA.FOR_ID '+
                    'and cla.hour = grids.no '+
                    'GROUP BY lec.abbreviation, LEC.TITLE, LEC.FIRST_NAME, LEC.LAST_NAME,FORM.abbreviation,FORM.SORT_ORDER_ON_REPORTS '+
                  'ORDER BY FORM.SORT_ORDER_ON_REPORTS'
                , 'SUB_ID='+QWork.Fields[0].AsString)
         else
          OpenSQL2('SELECT o.abbreviation, o.NAME, o.FORM_ABBR || '' '' || o.GRP || '' '' || SUM(o.DUR), o.SORT FROM ('+
                  'SELECT lec.abbreviation abbreviation, '+sql_LECNAME+' NAME, FORM.abbreviation FORM_ABBR, GRIDS.DURATION*CLA.FILL/100 DUR, FORM.SORT_ORDER_ON_REPORTS SORT, '+groupLabelExpr+' GRP '+
                  'FROM CLASSES CLA'+
                  '   , FORMS FORM'+
                  '   , GRIDS '+
                  '   , LEC_CLA'+
                  '   , LECTURERS LEC '+
                    'WHERE LEC_CLA.LEC_ID =  LEC.ID(+) '+
                    'AND LEC_CLA.CLA_ID(+) =  CLA.ID '+
                    'AND '+outerScopeClause+
                    'AND CLA.ID in (SELECT CLA_ID FROM GRO_CLA where IS_CHILD = ''N'' and  GRO_ID in '+ChildsAndParents+' ) '+
                    'AND '+periodClause+weekVisibilityClause+' '+
                    'AND FORM.ID = CLA.FOR_ID '+
                    'and cla.hour = grids.no '+
                  ') o '+
                  'GROUP BY o.abbreviation, o.NAME, o.FORM_ABBR, o.SORT, o.GRP '+
                  'ORDER BY o.SORT'
                , 'SUB_ID='+QWork.Fields[0].AsString);
        end;
        if presType='ROM' then begin
         if not groupByGroup then
          OpenSQL2('SELECT lec.abbreviation, '+sql_LECNAME+' NAME, FORM.abbreviation|| '' '' || SUM( GRIDS.DURATION*CLA.FILL/100), FORM.SORT_ORDER_ON_REPORTS '+
                  'FROM CLASSES CLA'+
                  '   , FORMS FORM'+
                  '   , GRIDS '+
                  '   , LEC_CLA'+
                  '   , LECTURERS LEC '+
                  //'   , ROM_CLA '+
                  //  ROM_CLA >- CLA -< LEC_CLA >- LEC
                  //'WHERE ROM_CLA.CLA_ID =  CLA.ID '+
                  'WHERE LEC_CLA.LEC_ID =  LEC.ID(+) '+
                    'AND LEC_CLA.CLA_ID(+) =  CLA.ID '+
                    //'AND ROM_CLA.ROM_ID in '+ChildsAndParents+
                    'AND '+outerScopeClause+
                    //'AND ROM_CLA.IS_CHILD = ''N'' '+
                    'AND CLA.ID in (SELECT CLA_ID FROM ROM_CLA where IS_CHILD = ''N'' and  ROM_ID in '+ChildsAndParents+' ) '+
                    'AND '+periodClause+weekVisibilityClause+' '+
                    'AND FORM.ID = CLA.FOR_ID '+
                    'and cla.hour = grids.no '+
                    'GROUP BY lec.abbreviation, LEC.TITLE, LEC.FIRST_NAME, LEC.LAST_NAME,FORM.abbreviation,FORM.SORT_ORDER_ON_REPORTS '+
                  'ORDER BY FORM.SORT_ORDER_ON_REPORTS'
                , 'SUB_ID='+QWork.Fields[0].AsString)
         else
          OpenSQL2('SELECT o.abbreviation, o.NAME, o.FORM_ABBR || '' '' || o.GRP || '' '' || SUM(o.DUR), o.SORT FROM ('+
                  'SELECT lec.abbreviation abbreviation, '+sql_LECNAME+' NAME, FORM.abbreviation FORM_ABBR, GRIDS.DURATION*CLA.FILL/100 DUR, FORM.SORT_ORDER_ON_REPORTS SORT, '+groupLabelExpr+' GRP '+
                  'FROM CLASSES CLA'+
                  '   , FORMS FORM'+
                  '   , GRIDS '+
                  '   , LEC_CLA'+
                  '   , LECTURERS LEC '+
                  'WHERE LEC_CLA.LEC_ID =  LEC.ID(+) '+
                    'AND LEC_CLA.CLA_ID(+) =  CLA.ID '+
                    'AND '+outerScopeClause+
                    'AND CLA.ID in (SELECT CLA_ID FROM ROM_CLA where IS_CHILD = ''N'' and  ROM_ID in '+ChildsAndParents+' ) '+
                    'AND '+periodClause+weekVisibilityClause+' '+
                    'AND FORM.ID = CLA.FOR_ID '+
                    'and cla.hour = grids.no '+
                  ') o '+
                  'GROUP BY o.abbreviation, o.NAME, o.FORM_ABBR, o.SORT, o.GRP '+
                  'ORDER BY o.SORT'
                , 'SUB_ID='+QWork.Fields[0].AsString);
        end;
      end;


      fuse := 1;
      While Not QWork2.Eof Do Begin

        //2023.04.03 Split (rather than aggregate) the list of lecturers in the legend
        if (fuse > 1) then begin
          LegendRowNumber := LegendRowNumber + 1;
          if LegendRowNumber > MaxLegendPositions then begin
           MaxLegendPositions := MaxLegendPositions + 100;
           setLength(Lgnd, MaxLegendPositions+1);
          end;
        end;

        Lgnd[LegendRowNumber].Name     := Merge(Lgnd[LegendRowNumber].Name,QWork2.Fields[1].AsString,'<BR/>');

        if (LegendMode and 2 = 2) then
            Lgnd[LegendRowNumber].shortcut := Merge(Lgnd[LegendRowNumber].shortcut,QWork2.Fields[0].AsString,'<BR/>');

        if (LegendMode and 1 = 1) or groupByGroup then  //ZMIANA_20270712: group-only text (field[2]) must land in shortcut (left column), same as summary text
            Lgnd[LegendRowNumber].shortcut := Merge(Lgnd[LegendRowNumber].shortcut,QWork2.Fields[2].AsString,'<BR/>');

        Qwork2.Next;
        fuse := fuse + 1;
        If fuse > MaxL Then Begin Lgnd[LegendRowNumber].Name := Lgnd[LegendRowNumber].Name + ' ...'; Break; End;
      End;

      Qwork.Next;
     End;
    End;

    result := LegendRowNumber;

    For LegendRowNumber := 1 To High(Lgnd) Do Begin
     If Not isBlank(Lgnd[LegendRowNumber].Name) Then Lgnd[LegendRowNumber].Name     := '<P align=left>'+Lgnd[LegendRowNumber].Name+'</P>';
    End;
    end; //RefreshLegend

Var xp, yp          : Integer;
    legendRow       : Integer;
    i               : integer;
    priorDayOfWeek  : integer;
    currentDayOfWeek: integer;
    showLine        : boolean;
    cellPrior       : string;
    uniqueCnt       : integer;
    cellCurrent     : string;
    cells           : string;
    htmlTable       : thtmlTable;
    notesBeforeText : string;
    notesAfterText  : string;
    tmp             : integer;
    dummy          : integer;
    colCnt, rowCnt : integer;
    addECTSflag    : boolean;
    // okres tygodniowy z obiektami w kolumnach: presId = kilka ID oddzielonych ";" (zob. FSettings.HTML)
    weekObjectsMode : boolean;
    objectCharts    : array of tcurrentChartClasses; // zajêcia kolejnych kolumn, indeksy jak convertGrid.weekObjIds
    objNames        : string;
    objName         : string;
    titleName       : string;
    firstResId      : string;
    savedWeekMode   : integer;
    savedWeekIds, savedWeekNames : string;
    weekPlanButtons : TWeekPlanButtons;
    o               : integer;

    //--------------------------------------------------------
    // zajêcia komórki: w trybie obiektów w kolumnach z zestawu kolumny objId (convertGrid.ColRowToDate)
    function cellClasses (objId : integer) : TclassList;
    var k : integer;
    begin
      if weekObjectsMode then
        for k := 0 to High(objectCharts) do
          if convertGrid.weekObjIds[k] = objId then begin
            result := objectCharts[k].get(TS, Zajecia);
            exit;
          end;
      result := currentChartClasses.get(TS, Zajecia);
    end;

    //--------------------------------------------------------
    // wiersz nag³ówka z nazwami obiektów kolumn (odpowiednik addMonthsRow)
    procedure addObjectsRow (addECTSflag: boolean);
    var xp : integer;
    begin
      htmlTable.AddRow('ALIGN="center" VALIGN="middle"');
      htmlTable.newCellWidth('','','"silver"',  NVL(GetSystemParam('CellWidthDay'),'0') );
      htmlTable.newCellWidth('','','"silver"',  NVL(GetSystemParam('CellWidthHour'),'0') );
      For xp := 2 To colCnt-1 Do
        htmlTable.newHeaderCell('ALIGN="CENTER"', convertGrid.weekObjectName(xp), '0');
      if ShowLegend then begin
        htmlTable.newCell('','','0');
        htmlTable.newCellWidth('','','0',NVL(GetSystemParam('CellWidthInLegend'),'100'));
        if (addECTSflag) then begin
          htmlTable.newCell('','Spos.<br/>zal.','0');
          htmlTable.newCell('','ECTS','0');
        end;
      end;
    end;

    //--------------------------------------------------------
    // wiersz z przyciskami "PrzejdŸ do planu tygodnia" nad datami - kolumna siatki = tydzieñ
    procedure addWeekPlansRow (addECTSflag: boolean);
    var xw : integer;
    begin
      htmlTable.AddRow('ALIGN="center" VALIGN="middle"');
      htmlTable.newCellWidth('','','"silver"',  NVL(GetSystemParam('CellWidthDay'),'0') );
      htmlTable.newCellWidth('','<FONT style="font-size:9px;">tydz.</FONT>','"silver"',  NVL(GetSystemParam('CellWidthHour'),'0') );
      For xw := 2 To colCnt-1 Do
        htmlTable.newHeaderCell('ALIGN="CENTER"', weekPlanButtons.columnButton(xw), '0');
      if ShowLegend then begin
        htmlTable.newCell('','','0');
        htmlTable.newCellWidth('','','0',NVL(GetSystemParam('CellWidthInLegend'),'100'));
        if (addECTSflag) then begin
          htmlTable.newCell('','','0');
          htmlTable.newCell('','','0');
        end;
      end;
    end;

    //--------------------------------------------------------
    procedure addMonthsRow (addECTSflag: boolean);
    Var xp     : Integer;
    Var SPAN   : Integer;
        oldMonthName : ShortString;
        newMonthName : ShortString;
        dummy : integer;
    begin
        //Names of months
        htmlTable.AddRow('ALIGN="center" VALIGN="middle"');

        htmlTable.newCellWidth('','','"silver"',  NVL(GetSystemParam('CellWidthDay'),'0') );
        htmlTable.newCellWidth('','','"silver"',  NVL(GetSystemParam('CellWidthHour'),'0') );
        //ConvertDateColRow.ColRowToDate(TS,Zajecia,0+2,0);
        oldMonthName := GetLongMonthName(convertGrid.convertSingleObject.ColRowDate[1].Date);
        newMonthName := oldMonthName;
        SPAN := 0;
        For xp:=0+2 To colCnt-1 Do Begin
          If convertGrid.ColRowToDate(dummy, TS,Zajecia,xp,0) = ConvHeader Then
            newMonthName := GetLongMonthName(TS.Date);
          If newMonthName = oldMonthName Then Begin
           SPAN := SPAN + 1;
           // add spaned cell to be compilant with span algorythm
           htmlTable.newHeaderCell('ALIGN="CENTER"',oldMonthName,'0',1,1,true);
          End Else Begin
           htmlTable.newHeaderCell('ALIGN="CENTER"',oldMonthName,'0',SPAN,1,false);
           oldMonthName := newMonthName;
           SPAN := 1;
          End;
        End;
        htmlTable.newHeaderCell('ALIGN="CENTER" COLSPAN="'+IntToStr(SPAN)+'"',oldMonthName,'0');

        if ShowLegend then begin
          htmlTable.newCell('','','0');
          htmlTable.newCellWidth('','','0',NVL(GetSystemParam('CellWidthInLegend'),'100'));
          if (addECTSflag) then begin
            htmlTable.newCell('','Spos.<br/>zal.','0');
            htmlTable.newCell('','ECTS','0');
          end;
        end;
    end;

    //--------------------------------------------------------
    procedure calculateVerticalLines;
    Var xp     : Integer;
    Var oldMonthName : ShortString;
        newMonthName : ShortString;
        dummy : integer;
    begin
      htmlTable.verticalLines := ',';
      oldMonthName := GetLongMonthName(convertGrid.convertSingleObject.ColRowDate[1].Date);
      newMonthName := oldMonthName;
      For xp:=0+2 To colCnt-1 Do Begin
        If convertGrid.ColRowToDate(dummy, TS,Zajecia,xp,0) = ConvHeader Then
          newMonthName := GetLongMonthName(TS.Date);
        If newMonthName = oldMonthName Then Begin
         {};
        End Else Begin
         oldMonthName := newMonthName;
         htmlTable.verticalLines := htmlTable.verticalLines + intToStr(xp-1)+',';
        End;
      End;
    end;

    //--------------------------------------------------------
    procedure addLegendRow (addECTSflag : Boolean);
    Begin

      If Lgnd[legendRow].Colour = 0 Then Begin
		      htmlTable.newCell(
            //mergeWith attribute is to avoid merge for cells inside legend. ZMIANA_20270713: appended legendRow (always
            //unique) -- grouped legend rows can legitimately repeat the same lecturer Name on adjacent rows, which used
            //to defeat this anti-merge guard and let the generic grid RowSpan() collapse them into one visible row.
			      'mergeWith="'+Lgnd[legendRow].Name+IntToStr(legendRow)+'"'
			      ,Lgnd[legendRow].ShortCut
			      ,'0'
		      );
		     htmlTable.newCellWidth(
			      ''
			     ,'<FONT style="font-size:'+IntToStr(StrToInt(CELLSIZE)-2)+'px;">'+NVL(Lgnd[legendRow].Name,'&nbsp')+'</FONT>'
			     ,'0'
			     , NVL(GetSystemParam('CellWidthInLegend'),'100')
		      );
      End
      Else Begin
		      htmlTable.newCell(
            //mergeWith attribute is to avoid merge for cells inside legend. ZMIANA_20270713: see note above.
			       'mergeWith="'+Lgnd[legendRow].Name+IntToStr(legendRow)+'"'
			      ,Lgnd[legendRow].ShortCut
			      ,DelphiColourToHTML(Lgnd[legendRow].Colour)
		      );
		      htmlTable.newCellWidth(
			      ''
			     ,'<FONT style="font-size:'+CELLSIZE+'px;"><B>'+NVL(Lgnd[legendRow].Name,'&nbsp')+'</B></FONT>'
			     ,'0'
			     ,NVL(GetSystemParam('CellWidthInLegend'),'100')
		      );
      End;
      if (addECTSflag) then begin
          htmlTable.newCell('','','0');
          htmlTable.newCell('','','0');
      end;

    End;

    var     tmpPERName    : string;
    var     tmpLECName    : string;
    var     tmpGROName    : string;
    var     tmpROMName    : string;

    function replacePlaceHolders(s : string) : string;
    begin
     result := SearchAndReplace(s,'_','&nbsp;');
     result := SearchAndReplace(result,'%PERIOD',tmpPERName);
     result := SearchAndReplace(result,'%LECTURER',tmpLECName);
     result := SearchAndReplace(result,'%GROUP',tmpGROName);
     result := SearchAndReplace(result,'%ROOM',tmpROMName);
     //pure txt text
     if (pos('<',result)=0) and (pos('>',result)=0) then
       result := SearchAndReplace(result,#13#10, '<br/>');
    end;

    function getDayName ( i: word) : string;
    begin
      if weeklyView then result := LongDayNames[i]
                    else result := ShortDayNames[i];
    end;

//-------------------------------------------------------------------------------------------
begin
 setLinkFolder(FileName); // kolumna Link: tylko do rozk³adów istniej¹cych w folderze tego pliku
 addECTSflag := (LegendMode and 4 = 4);
 currentChartClasses := tcurrentChartClasses.create();
 ReservationsCache := tReservationsCache.Create;
 //If Not (fmain.TabViewType.TabIndex in [0,1,2,3]) Then Begin
 //  SError( format('Zaznacz kalendarz %s, %s lub zasobu', [fprogramSettings.profileObjectNameLgen.Text, fprogramSettings.profileObjectNameGgen.Text]) );
 // Exit;
 //End;

 firstResId      := ExtractWord(1, presId, [';']);
 weekObjectsMode := weeklyView and (WordCount(presId, [';']) > 1);
 // convertGrid jest wspólny z siatk¹ na ekranie - zapamiêtaj jej uk³ad, przywracany na koñcu
 savedWeekMode  := convertGrid.convertMode;
 savedWeekIds   := convertGrid.weekObjectIdList;
 savedWeekNames := convertGrid.weekObjectNameList;
 objNames := '';
 if weekObjectsMode then
   for o := 1 to WordCount(presId, [';']) do begin
     objName := '';
     if (presType='LEC') then objName := DModule.SingleValue(sql_LECDESC+ExtractWord(o, presId, [';']));
     if (presType='GRO') then objName := DModule.SingleValue(sql_GRODESC+ExtractWord(o, presId, [';']));
     if (presType='ROM') then objName := DModule.SingleValue(sql_ResCat0DESC+ExtractWord(o, presId, [';']));
     if objName = '' then objName := ExtractWord(o, presId, [';']);
     if o > 1 then objNames := objNames + ';';
     objNames := objNames + objName;
   end;
 // jawnie: obiekty w kolumnach tylko na ¿¹danie (np. Publikacja przekazuje pojedyncze ID)
 if weekObjectsMode then convertGrid.setWeekObjects(presId, objNames)
                    else convertGrid.setWeekObjects('', '');

 currentChartClasses.init(IcsSQLHolder.Lines.Text, pPeriodId, firstResId, presType, FWWWGenerator);
 ReservationsCache.ReservationsCacheLoadPeriod(pPeriodId);

 if (presType='LEC') then convertGrid.setupGrid (pPeriodId, 0, colCnt, rowCnt);
 if (presType='GRO') then convertGrid.setupGrid (pPeriodId, 1, colCnt, rowCnt);
 if (presType='ROM') then convertGrid.setupGrid (pPeriodId, 2, colCnt, rowCnt);

 weekObjectsMode := weekObjectsMode and (convertGrid.convertMode = ConvWeekObjects);
 if weekObjectsMode then begin
   SetLength(objectCharts, Length(convertGrid.weekObjIds));
   for o := 0 to High(objectCharts) do begin
     objectCharts[o] := tcurrentChartClasses.create();
     objectCharts[o].init(IcsSQLHolder.Lines.Text, pPeriodId, IntToStr(convertGrid.weekObjIds[o]), presType, FWWWGenerator);
   end;
 end;

 If ShowLegend Then LgndCnt := RefreshLegend;

 // PrzejdŸ do planu tygodnia: plany tygodni tworzone razem z grafikiem semestralnym
 weekPlanButtons := nil;
 if WeekPlans and not weeklyView and not weekObjectsMode then
   weekPlanButtons := TWeekPlanButtons.Create(pPeriodId, presType, firstResId, FileName, self);

 AssignFile(F, FileName);
 Rewrite(F);
 Writeln(f, '<!DOCTYPE html>');
 WriteLn(f, '<HTML>');

 WriteLn(f, '<HEAD>');
 WriteLn(f, '<META HTTP-EQUIV="Content-Type" CONTENT="text/html; charset=utf-8">');
 if weekPlanButtons <> nil then WriteLn(f, weekPlanButtons.currentWeekScript); //2026-11: ?CurrentWeek=Y - the plan of the current week
 //2026-11: TITLE like in the weekly plan: the name of the object and the dates (was "Plansoft.org - zajêcia")
 if weekObjectsMode then titleName := SearchAndReplace(objNames, ';', ', ')
 else if presType = 'LEC' then titleName := DModule.SingleValue(sql_LECDESC+firstResId)
 else if presType = 'GRO' then titleName := DModule.SingleValue(sql_GRODESC+firstResId)
 else titleName := DModule.SingleValue(sql_ResCat0DESC+firstResId);
 WriteLn(f, '<TITLE>'+ wwwTimetableTitle(titleName, pPeriodId) +'</TITLE>');

 WriteLn(f, ' <style>');
 WriteLn(f, 'table, td, th {');
 WriteLn(f, '  border: 1px solid black;');
 WriteLn(f, '}');

 WriteLn(f, 'table {');
 WriteLn(f, '  width: 100%;');
 WriteLn(f, '  border-collapse: collapse;');
 WriteLn(f, '  padding: 0px;');
 WriteLn(f, '  margin:0 auto;');
 //the combination of height: 1px; (parent table) and height: 100% (child table) streaches the child table to entire available area
 //see https://limebrains.com/blog/2021-03-02T13:00-heigh-100-inside-table-td/
 WriteLn(f, '  height: 1px;');
 WriteLn(f, '}');
 if weekPlanButtons <> nil then WriteLn(f, weekPlanButtonCss);
 WriteLn(f, '</style>');

 //2026-11: website icon (favicon.png in the folder of the website)
 WriteLn(f, '<link rel="icon" type="image/png" href="favicon.png">');
 WriteLn(f, '</HEAD>');
 WriteLn(f, '<BODY>');

 tmpPERName := DModule.SingleValue(sql_PERDESC+pPeriodId);
 if pResType='LEC' then tmpLECName := DModule.SingleValue(sql_LECDESC+firstResId);
 if pResType='GRO' then tmpGROName := DModule.SingleValue(sql_GRODESC+firstResId);
 if pResType='ROM' then tmpROMName := DModule.SingleValue(sql_ResCat0DESC+firstResId);
 if weekObjectsMode then begin
   if pResType='LEC' then tmpLECName := SearchAndReplace(objNames, ';', ', ');
   if pResType='GRO' then tmpGROName := SearchAndReplace(objNames, ';', ', ');
   if pResType='ROM' then tmpROMName := SearchAndReplace(objNames, ';', ', ');
 end;
 setStatus('Rozk³ad: '+tmpLECName+tmpGROName+tmpROMName);

 notesBeforeText := '';
 notesAfterText := '';


 if (notes_before or notes_after) then begin
   //if not elementEnabled('"Nag³ówki rozk³adów zajêæ"','2015.12.04', true) then begin
   //  SError('Nie mo¿esz korzystaæ z funkcji "Nag³ówki rozk³adów zajêæ", skontaktuj siê z dostawc¹ oprogramowania',showOnceaday);
   //  notes_before := false;
   //  notes_after := false;
   //end;
    dmodule.openSQL(
         'select id, per_id, res_id, notes_before, notes_after, internal_notes from timetable_notes where per_id=:per_id and res_id=:res_id' ,
         'per_id='+ pPeriodId+
         ';res_id='+ firstResId
         );
    notesBeforeText := replacePlaceHolders( dmodule.QWork.fieldByName('notes_before').AsString);
    notesAfterText :=  replacePlaceHolders( dmodule.QWork.fieldByName('notes_after').AsString)
  End;

 If Assigned(Header) Then sHeader := replacePlaceHolders(Header.Text);
 If Assigned(Footer) Then sFooter := replacePlaceHolders(Footer.Text);

 If Assigned(Header) Then WriteLn(F, sHeader);
 if (notes_before) then WriteLn(F, notesBeforeText);
 if addCreationDate=1 then writeLn(f,'<br/><div style="font-size:10px;">'+'Data aktualizacji: '+DateTimeToStr(Now())+'</div>');

 WriteLn(f, '<table style="font-size:'+CELLSIZE+'px;">');

 htmlTable := thtmlTable.create;
 htmlTable.init (CellWIDTH, CellHeight, pspanEmptyCells);

 if weeklyView=false then
   if not pRepeatMonthNames then addMonthsRow(addECTSflag);
 if weekPlanButtons <> nil then addWeekPlansRow(addECTSflag);
 if weekObjectsMode then addObjectsRow(addECTSflag);
 if pVerticalLines then calculateVerticalLines;

 legendRow := 0;


 For yp:=0 To rowCnt-1 Do Begin

  //there are no classes in line ? hide this line
  if pHideEmptyRows then begin
    showLine := false;
    For xp:=0 To colCnt-1 Do Begin
      if convertGrid.ColRowToDate(dummy, TS, Zajecia, xp, yp ) = ConvClass then begin
         tmp := DayOfWeek(TimeStampToDateTime(TS));
         //tmp=2(Monday) => pHideDows[2] = '-' => not selected to merge
         if pHideDows[tmp]='-' then showLine := true
         else begin
           classList := cellClasses(dummy);
           if (classList.cnt>0) then showLine := true;
         end;
      end;
      if Zajecia = 0 then showLine := true;
    end;
  end else showLine := true;

  //addMonthHeader
  if pRepeatMonthNames then begin
    if showLine then begin
        if convertGrid.ColRowToDate(dummy, TS,Zajecia,0,yp) = ConvDayOfWeek then begin
          currentDayOfWeek := -1;
          if TS.Date <> -1 then
            currentDayOfWeek := DayOfWeek(TimeStampToDateTime(TS));
          if priorDayOfWeek <> currentDayOfWeek then begin
            addMonthsRow (addECTSflag);
            priorDayOfWeek := currentDayOfWeek;
          end;
        end;
    end;
  end;

  if showLine then begin
  htmlTable.AddRow('ALIGN="center" VALIGN="middle"'); //style="display:none;"
  //content
  For xp:=0 To colCnt-1 Do Begin
   Case convertGrid.ColRowToDate(dummy, TS,Zajecia,xp,yp) Of
    ConvDayOfWeek: begin
                     // in pHideEmptyRows mode disable rowspan
                     if pHideEmptyRows
                     then begin
                            If TS.Date<>-1 Then htmlTable.newCellCol1('',getDayName(DayOfWeek(TimeStampToDateTime(TS))),'"silver"')
                                           Else htmlTable.newCellCol1('',''                                            ,'"silver"')
                     end
                     else begin
                            If TS.Date<>-1 Then begin
                              If Zajecia=0
                                Then htmlTable.newCellCol1('',getDayName(DayOfWeek(TimeStampToDateTime(TS))),'"silver"', 1, HOURS_PER_DAY+1, false)
                                // add spaned cells with ignoreflag=true to be compilant with span algorythm
                                else htmlTable.newCellCol1('',getDayName(DayOfWeek(TimeStampToDateTime(TS))),'"silver"', 1, 1, true);      
                            end;
                          end;
                   end;
    ConvNumeryZajec: begin
                       If Zajecia<>0 Then htmlTable.newCellCol2('',gridDefinition.getLabel(Zajecia),'"silver"') Else htmlTable.newCell('','&nbsp','0');
                     end;
    convOutOfRange : Begin
                       //no width (auto) in weeklyView.
                       if weeklyView then htmlTable.writeCell ( '<TD ROWSPAN="?" COLSPAN="?" style="background-color:silver">&nbsp;</TD>')
                       else htmlTable.newCell('background="outofrange.gif"','','"silver"');
                     End;
    ConvHeader     : Begin
                       if weeklyView then htmlTable.writeCell ( '<TD ROWSPAN="?" COLSPAN="?" style="background-color:silver">&nbsp;</TD>')
                       else htmlTable.newCell('',GetDate(TS.Date),'"silver"');
                      ;
                     End;
    ConvClass:
     Begin
      classList := cellClasses(dummy);
      if (classList.cnt=0) then
       begin
         If ReservationsCache.IsReserved(TS, Zajecia)<>'' Then htmlTable.newCell('background="reservation.gif"','','0') Else htmlTable.newCell('','','0');
       end
       else begin
         if (classList.cnt=1) then begin
           Class_ := classList.classes[0];
           cellCurrent :=
             DrawRect (Class_
               ,D1, D2, D3, D4, D5
               ,S1, S2, S3, S4, S5
               ,B1, B2, B3, B4, B5
               , ColoringIndex
               //no width (auto) in weeklyView.
               , iif(weeklyView,'',CellWIDTH)
               );
               cellCurrent := StringReplace(cellCurrent, '<TD ', '<TD ROWSPAN="?" COLSPAN="?"', [rfReplaceAll, rfIgnoreCase]);
               htmlTable.writeCell(cellCurrent);
         end else begin
           cells := '';
           cellPrior := '';
           uniqueCnt := 0;
           for i := 0 to classList.cnt-1 do begin
             Class_ := classList.classes[i];
             cellCurrent :=
               DrawRect (Class_
                 ,D1, D2, D3, D4, D5
                 ,S1, S2, S3, S4, S5
                 ,B1, B2, B3, B4, B5
                 , ColoringIndex
                 //no width (auto) in weeklyView.
                 , iif(weeklyView,'',CellWIDTH)
                 );
               if cellPrior <> cellCurrent then begin
                 cells := cells + '<td_removed>'+cellCurrent+'</td_removed>';
                 uniqueCnt := uniqueCnt + 1;
               end;
             cellPrior := cellCurrent;
           end;

           if (uniqueCnt>1) then begin
             htmlTable.writeCell('<td ROWSPAN="?" COLSPAN="?"><table style="border: 0px; width:100%; height: 100%"><tr>'+cells+'</tr></table></td>');
           end else begin
             //uniqueCnt=1
             cellCurrent := StringReplace(cellCurrent, '<TD ', '<TD ROWSPAN="?" COLSPAN="?"', [rfReplaceAll, rfIgnoreCase]);
             htmlTable.writeCell(cellCurrent);
           end;

         end;
       end;

     End;
    end;
  End; //for
  if showLine then
    if ShowLegend Then Begin
      legendRow := legendRow + 1;
      addLegendRow(addECTSflag);
    End;
  //Writeln(f, '</TR>');
  end; // if showLine
  end; //For yp:=0 To RowCount-1 Do

  {add missing legend items here}
  if ShowLegend Then
  While legendRow<LgndCnt do begin
       htmlTable.AddRow('ALIGN="center" VALIGN="middle"'); //style="display:none;"
       For xp:=0 To colCnt-1 Do Begin
          htmlTable.newCell('','','"silver"');
       End;
       legendRow := legendRow + 1;
       AddLegendRow(addECTSflag);
  end;


 if ptransposition then htmlTable.transposite;
 case pSpan of
  0:begin
      htmlTable.colSpan;
      htmlTable.rowSpan;
    end;
  1:begin
    end;
  2:begin
      htmlTable.colSpan;
    end;
  3:begin
      htmlTable.rowSpan;
    end;
  4:begin
      htmlTable.colSpan;
      htmlTable.rowSpan;
    end;
  5:begin
      htmlTable.rowSpan;
      htmlTable.colSpan;
    end;
  else {}
 end;

 Writeln(f, htmlTable.Flush);
 htmlTable.free;

 WriteLn(f, '</TABLE></FONT>');
 If Assigned(Footer) Then WriteLn(F, sFooter);
 if (notes_after) then WriteLn(F, notesAfterText);
 if addCreationDate=0 then writeLn(f,'<FONT style="font-size:10px;">'+'Data aktualizacji: '+DateTimeToStr(Now())+'</FONT>');
 writeLn(f,'<hr/><FONT style="font-size:10px;">'+'Dokument zosta³ utworzony za pomoc¹ programu <a href="https://www.plansoft.org">Plansoft.org</a></FONT>');

 WriteLn(f, '</BODY></HTML>');

 CloseFile(f);
 ConvertAnsiFileToUtf8(fileName);

 if pdfPrintOut then htmlToPdf(fileName, pdfg,pdfl,pdfo,pdfs);
 //UUTilityParent.ExecuteFile('winword.exe','c:\test.htm','',SW_SHOWMAXIMIZED);
 // spis treœci witryny: na telefonie link prowadzi do planu bie¿¹cego tygodnia
 if weekPlanButtons <> nil then begin
   lastWeekPlanBase  := weekPlanButtons.fileBase;
   lastWeekPlanWeeks := weekPlanButtons.createdWeeks;
 end;
 weekPlanButtons.Free;
 currentChartClasses.free;
 for o := 0 to High(objectCharts) do objectCharts[o].free;
 ReservationsCache.Free;
 // przywróæ uk³ad siatki na ekranie, jeœli by³y to obiekty w kolumnach
 if savedWeekMode = ConvWeekObjects then begin
   convertGrid.setWeekObjects(savedWeekIds, savedWeekNames);
   convertGrid.setupGrid(fmain.conPeriod.Text, fmain.TabViewType.TabIndex, colCnt, rowCnt);
 end;

 copyGifs (fileName);

end;

procedure TFWWWGenerator.copyGifs;
var filePath : string;
var exePath : string;

begin
  filePath :=  extractFilePath(fileName);
  exePath  :=  GetD +'\';

 if not fileExists( filePath+'Reservation.gif') then
     copyFile(PAnsiChar(exePath+'graph\Reservation.gif'), PAnsiChar(filePath+'Reservation.gif'), false);

 if not fileExists( filePath+'outofrange.gif') then
     copyFile(PAnsiChar(exePath+'graph\outofrange.gif'), PAnsiChar(filePath+'outofrange.gif'), false);
end;


procedure TFWWWGenerator.genTypeChange(Sender: TObject);
begin
  tsWWW.TabVisible := true;
  tsGoogle.TabVisible := false;

  case genType.ItemIndex of
   0: begin
        FWWWGenerator.Caption := 'Tworzenie witryny www';
      end;
   1: begin
        FWWWGenerator.Caption := 'Eksport do iKalendarz';
      end;
  end;

  tabsheet2.TabVisible  := false; // Zaawansowane - uk³ad (layout.xslt dla index.xml) - index.xml wycofany
  tabsheet3.TabVisible  := genType.ItemIndex =0;
end;

procedure TFWWWGenerator.BCreateClick(Sender: TObject);
var ColoringIndex    : shortString;



    // ------------------------------------------------------
    procedure generateWebPage;
      Var fileExt : string;
          f : textFile;
          fh : textFile;
          t : integer;
          pageTitle : string;
          allWeeks : TStringList; // tygodnie z planami tygodni (skrypt weekPlanScript)
          weeksJs : string;
          placeholders : TStringList; // puste pliki zapisane przed tworzeniem rozk³adów

      // Kolumna Link: najpierw puste pliki wszystkich tworzonych rozk³adów (i planów tygodni) - przy tworzeniu
      // rozk³adów link powstaje tylko wtedy, gdy plik jest w folderze (linkTargetExists). Istniej¹ce pliki
      // (rozk³ady opublikowane wczeœniej) zostaj¹ bez zmian - tworzone rozk³ady je nadpisz¹.
      procedure createPlaceholders;
      var weekSuffixes : TStringList;

        procedure one(const name : string);
        var f : textFile;
        begin
          if FileExists(Folder.Text+'\'+name) then exit;
          AssignFile(f, Folder.Text+'\'+name);
          Rewrite(f);
          CloseFile(f);
          placeholders.Add(Folder.Text+'\'+name);
        end;

        procedure list(L : TCheckListBox; resType : string; pdf, weekPlans : boolean);
        var t, w : integer;
            id : string;
        begin
          for t := 0 to L.Count - 1 do
            if L.Checked[t] then begin
              one(StringToValidFileName(L.Items[t]) + iif(pdf, '.pdf', '.htm'));
              // plany tygodni: nazwy jak UFWeeklySchoolPlan.weeklyPlanFileName
              if weekPlans and not FSettings.weeklyView.Checked then begin
                id := inttostr(integer(L.Items.Objects[t]));
                for w := 0 to weekSuffixes.Count - 1 do
                  one(timetableFileName(resType, id) + weekSuffixes[w] + '.htm');
              end;
            end;
        end;

      begin
        weekSuffixes := TStringList.Create;
        try
          if (Groups.Checked and FSettings.GWeekPlans.Checked) or (lecturers.Checked and FSettings.LWeekPlans.Checked) or
             (Resources.Checked and FSettings.RWeekPlans.Checked) then begin
            // tygodnie okresu - jak TWeekPlanButtons.Create (brak - tworzone teraz, a nie dopiero przy rozk³adzie)
            if DModule.SingleValue('select count(1) from periods where sub_period_parent = '+currentPeriod.Text) = '0' then
              fmain.createWeeks(currentPeriod.Text);
            DModule.openSQL('select to_char(date_from,''yyyy-mm-dd''), to_char(date_to,''yyyy-mm-dd'')'+
                            '  from periods where sub_period_parent = '+currentPeriod.Text+' order by sub_period_num');
            while not DModule.QWork.Eof do begin
              weekSuffixes.Add('_'+DModule.QWork.Fields[0].AsString+'_'+DModule.QWork.Fields[1].AsString); // weeklyPlanSuffix
              DModule.QWork.Next;
            end;
          end;
          if Groups.Checked    then list(GList, 'GRO', FSettings.GPdfPrintOut.Checked, FSettings.GWeekPlans.Checked);
          if lecturers.Checked then list(LList, 'LEC', FSettings.LPdfPrintOut.Checked, FSettings.LWeekPlans.Checked);
          if Resources.Checked then list(RList, 'ROM', FSettings.RPdfPrintOut.Checked, FSettings.RWeekPlans.Checked);
        finally
          weekSuffixes.Free;
        end;
        FreeAndNil(linkExists); // pliki w folderze siê zmieni³y - sprawdzane od nowa
      end;

      // puste pliki, które nie zosta³y wype³nione (tydzieñ bez planu, przerwane tworzenie) - usuwane
      procedure removeEmptyPlaceholders;
      var t : integer;
          sr : TSearchRec;
      begin
        for t := 0 to placeholders.Count - 1 do
          if FindFirst(placeholders[t], faAnyFile, sr) = 0 then begin
            if sr.Size = 0 then DeleteFile(placeholders[t]);
            FindClose(sr);
          end;
      end;

      // link spisu treœci; data-week-plan: pocz¹tek nazwy planów tygodni obiektu (telefon - plan bie¿¹cego tygodnia)
      // currentWeek ("Wyœwietl bie¿¹cy tydzieñ"): link with ?CurrentWeek=Y - the timetable opens the plan of the current week
      procedure link(const item : string; currentWeek : boolean);
      var i : integer;
          attr, param : string;
      begin
        attr := '';
        param := '';
        if lastWeekPlanWeeks <> '' then begin
          attr := ' data-week-plan="'+XMLescapeChars(lastWeekPlanBase)+'"';
          for i := 1 to WordCount(lastWeekPlanWeeks, [';']) do allWeeks.Add(ExtractWord(i, lastWeekPlanWeeks, [';']));
          if currentWeek and (fileExt = '.htm') then param := '?CurrentWeek=Y';
        end;
        WriteLn(fh, UTF8Encode('<a href="'+XMLescapeChars(StringToValidFileName(item))+fileExt+param+'"'+attr+'>'+XMLescapeChars(item)+'</a>'));
        lastWeekPlanBase  := '';
        lastWeekPlanWeeks := '';
      end;

    begin
      pageTitle := getPageTitle;
      //2026-11: FProgress - one step per timetable (and per room of KodyQR.docx)
      progressDone  := 0;
      progressTotal := 0;
      for t := 0 to GList.Count - 1 do if Groups.Checked    and GList.Checked[t] then inc(progressTotal);
      for t := 0 to LList.Count - 1 do if lecturers.Checked and LList.Checked[t] then inc(progressTotal);
      for t := 0 to RList.Count - 1 do if Resources.Checked and RList.Checked[t] then inc(progressTotal, iif(GenQRCodes.Checked, 2, 1));
      // 2026-12: progressBegin/progressEnd - inside an outer bar (the login of the batch export) the same bar
      // is used: the text and the position change, the outer progressEnd hides it
      progressBegin(0, 'Tworzenie witryny www');
      lastWeekPlanBase  := '';
      lastWeekPlanWeeks := '';
      allWeeks := TStringList.Create;
      allWeeks.Sorted := true;
      allWeeks.Duplicates := dupIgnore;
      placeholders := TStringList.Create;
      try
      wwwDiagStep := 'przygotowanie plików witryny';
      createPlaceholders;
      // spis treœci: tylko index.html (index.xml i layout.xslt nie s¹ ju¿ tworzone); index.html i menu.css w UTF-8
      assignFile(f, Folder.Text+'\menu.css');
      Rewrite(f);
      WriteLn(f, UTF8Encode(css.Lines.Text)); // UTF-8 jak index.html
      CloseFile(f);

      if DoNotGenerateTableOfCon.Checked then   AssignFile(fh, Folder.Text+'\eraseme2.htm')
                                         else   AssignFile(fh, Folder.Text+'\index.html');
      Rewrite(fh);
      WriteLn(fh, UTF8Encode('<!DOCTYPE html>'));
      WriteLn(fh, UTF8Encode('<html>'));
      WriteLn(fh, UTF8Encode('<head>'));
      WriteLn(fh, UTF8Encode(indexPageHead));
      WriteLn(fh, UTF8Encode('<title>Zajêcia'+titleSuffixText+'</title>')); //2026-11: was "Plansoft.org - zajêcia", + "Tytu³: Przyrostek"
      //2026-11: website icon (favicon.png in the folder of the website)
      WriteLn(fh, UTF8Encode('<link rel="icon" type="image/png" href="favicon.png">'));
      WriteLn(fh, UTF8Encode('</head>'));
      WriteLn(fh, UTF8Encode('<body>'));
      // wygl¹d (kolory, czcionki) w menu.css - zak³adka Zaawansowane - css
      WriteLn(fh, UTF8Encode('<h1 class="pageName">'+XMLescapeChars(pageTitle)+'</h1>'));
      WriteLn(fh, UTF8Encode('<div class="description">'+XMLescapeChars(AddText.Text)+'</div>'));
      WriteLn(fh, UTF8Encode('<table border="1" class="contents">'));
      WriteLn(fh, UTF8Encode('<tr class="contentsHeader">'));
      if Groups.Checked    then WriteLn(fh, UTF8Encode('<td>Grupy</td>'));
      if lecturers.Checked then WriteLn(fh, UTF8Encode('<td>Wyk&#322;adowcy</td>'));
      if Resources.Checked then WriteLn(fh, UTF8Encode('<td>Zasoby</td>'));
      WriteLn(fh, UTF8Encode('</tr>'));
      WriteLn(fh, UTF8Encode('<tr>'));

         If Groups.Checked Then Begin
           WriteLn(fh, UTF8Encode('<td class="contentsColumn"><div id="container"><ul class="menu">'));
           fileExt := iif(FSettings.GPdfPrintOut.Checked,'.pdf','.htm');
           for t := 0 to GList.Count - 1 do begin
             if GList.Checked[t] then begin
               wwwDiagStep := 'rozk³ad grupy: ' + GList.Items[t];
               ColoringIndex := getCode(FSettings.GViewType);
               With FSettings Do CalendarToHTML(
               currentPeriod.Text
               , inttostr(integer(GList.Items.Objects[t]))
               , 'GRO'
               , getCode(GD1)
               , getCode(GD2)
               , getCode(GD3)
               , getCode(GD4)
               , getCode(GD5)
               , GHEADER.Lines
               , GFOOTER.Lines
               , gGShowLegend.Checked
               , iif(glegendAbbr.checked,1,0)*2+iif(glegendSummary.checked,1,0)*1
               , gAddCreationDate.itemindex
               , ColoringIndex
               , GW.Text
               , GH.Text
               , GCELLSIZE.Text
               , GS1.Text
               , GS2.Text
               , GS3.Text
               , GS4.Text
               , GS5.Text
               , GB1.Checked
               , GB2.Checked
               , GB3.Checked
               , GB4.Checked
               , GB5.Checked
               , Folder.Text+'/'+StringToValidFileName(GList.Items[t])+'.htm'
               , GRepeatMonthNames.Checked
               , GHideEmptyRows.Checked
               , GHideDows
               , GcomboSpan.itemIndex
               , gspanEmptyCells.checked
               , gtransposition.Checked
               , gVerticalLines.checked
               , gnotes_before.Checked
               , gnotes_after.Checked
               , gPdfprintOut.checked
               , gpdfg.checked
               , gpdfl.checked
               , gpdfo.checked
               , gpdfs.checked, weeklyView.Checked, glegendColorBy.ItemIndex
               , GLink1.Checked, GLink2.Checked, GLink3.Checked, GLink4.Checked, GLink5.Checked, GWeekPlans.Checked );
               link(GList.Items[t], FSettings.GCurrentWeek.Checked);
               progressStep;
             end;
           end;
           WriteLn(fh, UTF8Encode('</ul></div></td>'));
         end;
         If lecturers.Checked Then Begin
           WriteLn(fh, UTF8Encode('<td class="contentsColumn"><div id="container"><ul class="menu">'));
           fileExt := iif(FSettings.LPdfPrintOut.Checked,'.pdf','.htm');
           for t := 0 to LList.Count - 1 do begin
             if LList.Checked[t] then begin
               wwwDiagStep := 'rozk³ad wyk³adowcy: ' + LList.Items[t];
               ColoringIndex := getCode(FSettings.LViewType);
               With FSettings Do CalendarToHTML(currentPeriod.Text, inttostr(integer(LList.Items.Objects[t])), 'LEC', getCode(LD1), getCode(LD2), getCode(LD3), getCode(LD4), getCode(LD5), LHEADER.Lines, LFOOTER.Lines, llShowLegend.Checked, iif(llegendAbbr.checked,1,0)*2+iif(llegendSummary.checked,1,0)*1 , lAddCreationDate.itemindex, ColoringIndex, LW.Text, LH.Text, LCELLSIZE.Text, LS1.Text, LS2.Text, LS3.Text, LS4.Text, LS5.Text, LB1.Checked, LB2.Checked, LB3.Checked, LB4.Checked, LB5.Checked,Folder.Text+'/'+StringToValidFileName(LList.Items[t])+'.htm', LRepeatMonthNames.Checked, LHideEmptyRows.Checked, LHideDows, lcomboSpan.itemIndex, lspanEmptyCells.checked,  ltransposition.Checked, lVerticalLines.checked, lnotes_before.Checked, lnotes_after.Checked, LPdfprintOut.checked, lpdfg.checked, lpdfl.checked, lpdfo.checked, lpdfs.checked, weeklyView.Checked, llegendColorBy.ItemIndex, LLink1.Checked, LLink2.Checked, LLink3.Checked, LLink4.Checked, LLink5.Checked, LWeekPlans.Checked);
               link(LList.Items[t], FSettings.LCurrentWeek.Checked);
               progressStep;
             end;
           end;
           WriteLn(fh, UTF8Encode('</ul></div></td>'));
         end;
          If Resources.Checked Then Begin
           WriteLn(fh, UTF8Encode('<td class="contentsColumn"><div id="container"><ul class="menu">'));
           fileExt := iif(FSettings.RPdfPrintOut.Checked,'.pdf','.htm');
           for t := 0 to RList.Count - 1 do begin
             if RList.Checked[t] then begin
               wwwDiagStep := 'rozk³ad sali (zasobu): ' + RList.Items[t];
               try
                 ColoringIndex := getCode(FSettings.RViewType);
                 With FSettings Do CalendarToHTML(currentPeriod.Text, inttostr(integer(RList.Items.Objects[t])), 'ROM', getCode(RD1), getCode(RD2), getCode(RD3), getCode(RD4), getCode(RD5), RHEADER.Lines, RFOOTER.Lines, rRShowLegend.Checked, iif(rlegendAbbr.checked,1,0)*2+iif(rlegendSummary.checked,1,0)*1, rAddCreationDate.itemindex, ColoringIndex, RW.Text, RH.Text, RCELLSIZE.Text, RS1.Text, RS2.Text, RS3.Text, RS4.Text, RS5.Text, RB1.Checked, RB2.Checked, RB3.Checked, RB4.Checked, RB5.Checked,Folder.Text+'/'+StringToValidFileName(RList.Items[t])+'.htm' , RRepeatMonthNames.Checked, RHideEmptyRows.Checked, RHideDows, rcomboSpan.itemIndex, rspanEmptyCells.checked,  rtransposition.Checked, rVerticalLines.checked, rnotes_before.Checked, rnotes_after.Checked, rPdfprintOut.checked, rpdfg.checked, rpdfl.checked, rpdfo.checked, rpdfs.checked, weeklyView.Checked, rlegendColorBy.ItemIndex, RLink1.Checked, RLink2.Checked, RLink3.Checked, RLink4.Checked, RLink5.Checked, RWeekPlans.Checked );
               except
                 on E:EDatabaseError do If Question('Wyst¹pi³ b³¹d bazy danych podczas tworzenia rozk³adu dla zasobu '+Folder.Text+'/'+StringToValidFileName(RList.Items[t])+'.htm'+'. Przeka¿ treœæ tego komunikatu serwisowi technicznemu. Czy chcesz kontynuowaæ proces generowania witryny ?'+CR+E.Message) <> ID_YES Then Raise;
                 on E:exception      do If Question('Wyst¹pi³ b³¹d podczas tworzenia rozk³adu dla zasobu '+Folder.Text+'/'+StringToValidFileName(RList.Items[t])+'.htm'+'. Przeka¿ treœæ tego komunikatu serwisowi technicznemu. Czy chcesz kontynuowaæ proces generowania witryny ?'+CR+E.Message) <> ID_YES Then Raise;
               end;
               link(RList.Items[t], FSettings.RCurrentWeek.Checked);
               progressStep;
             end;
           end;
           WriteLn(fh, UTF8Encode('</ul></div></td>')); // zamkniêcie kolumny Zasoby - tylko gdy kolumna jest w tabeli
          end;
          wwwDiagStep := 'spis treœci (index.html)';
          WriteLn(fh, UTF8Encode('</tr>'));
          WriteLn(fh, UTF8Encode('</table>'));
          WriteLn(fh, UTF8Encode('<div class="lastUpdate">Aktualizacja: '+DateTimeToStr(Now())+'</div>'));
      if allWeeks.Count > 0 then begin
        weeksJs := '';
        for t := 0 to allWeeks.Count - 1 do
          weeksJs := weeksJs + iif(t > 0, ',', '') + '["'+Copy(allWeeks[t], 1, 10)+'","'+Copy(allWeeks[t], 12, 10)+'"]';
        WriteLn(fh, UTF8Encode(weekPlanScript(weeksJs)));
      end;
      WriteLn(fh, UTF8Encode('</body>'));
      WriteLn(fh, UTF8Encode('</html>'));
      flush(fh);
      CloseFile(fh);
      finally
        removeEmptyPlaceholders;
        placeholders.Free;
        allWeeks.Free;
        progressEnd;
      end;
      wwwDiagStep := 'plik .htaccess';
      writeHtaccess(Folder.Text); //2026-11: browsers check every time whether the timetables changed
      wwwDiagStep := 'kody QR dla sal (KodyQR.docx)';
      if GenQRCodes.Checked then begin //2026-11: KodyQR.docx - QR codes for the doors of rooms
        progressBegin(0, 'Tworzenie kodów QR dla sal');
        try
          generateRoomQRCodes;
        finally
          progressEnd;
        end;
      end;
      progressTotal := 0; // setStatus outside this run (e.g. a single timetable) - without the counter
      if not fmain.silentMode then begin
          ShowFolder(Folder.Text);
          SError('Zrobione! Poproœ swojego informatyka, aby umieœci³ zawartoœæ tego folderu na serwerze Uczelni.');
          uUtilityParent.ExecuteFile(Folder.Text+'\index.html','','',SW_SHOWMAXIMIZED);
      end;
    End;

begin
  resetLinkFileNames; // kolumna Link: aktualne nazwy plików
  if not settingsLoaded then
      with fsettings do begin
          Show;
          BCloseSettingsClick(nil);
          Close;
      end;

  ForceDirectories(Folder.Text);
  case genType.ItemIndex of
   0:generateWebPage;
   1:begin
       wwwDiagStep := 'kalendarze ICS';
       fmain.wlog('generateIcsCalendars: Start');
       UIcsGenerator.generateIcsCalendars (self, currentPeriod.text, getPageTitle, Folder.Text, xslt.Lines.Text, css.Lines.Text, IcsSQLHolder.Lines.Text, AddText.Text, Groups.Checked, lecturers.Checked, Resources.Checked, DoNotGenerateTableOfCon.Checked, GList, LList, RList);
       fmain.wlog('generateIcsCalendars: Stop');
     end;
  end;
end;


procedure TFWWWGenerator.bcreatepopupClick(Sender: TObject);
var point : tpoint;
begin
 Point.x := 0;
 Point.y := (sender as tspeedbutton).Height;
 Point   := (sender as tspeedbutton).ClientToScreen(Point);
 createpopup.Popup(Point.X,Point.Y);
end;

procedure TFWWWGenerator.Utwrzrozk1Click(Sender: TObject);
begin
  bcreateClick(bcreate);
end;

procedure TFWWWGenerator.wrzrozkadyautomatycznieautomatycznetworzenieiodwieanierozkadw1Click(
  Sender: TObject);
var iniFile : TIniFile;
    s : string;
    f : textFile;
begin
  if not saveDialog.Execute then exit;

  iniFile := TIniFile.Create( saveDialog.FileName );
  With iniFile do begin
    WriteString ('initype','initype','wwwgenerator');
    WriteString ('wwwgenerator','PeriodName',currentPeriod_VALUE.Text);
    WriteInteger('wwwgenerator','GenType',genType.ItemIndex);
    WriteString ('wwwgenerator','DefaultFolder',Folder.Text);
    WriteString ('wwwgenerator','PageName',PageName.Text);
    WriteString ('wwwgenerator','TitleSuffix',TitleSuffix.Text); //2026-11: "Tytu³: Przyrostek"
    WriteBool   ('wwwgenerator','QRCodes',GenQRCodes.Checked);    //2026-11: KodyQR.docx
    WriteString ('wwwgenerator','QRDomain',QRDomain.Text);
    WriteString ('wwwgenerator','AddText',AddText.Text);
    WriteBool   ('wwwgenerator','DoNotGenerateTableOfCon',DoNotGenerateTableOfCon.Checked);
    WriteString ('wwwgenerator','RoleName',fmain.CONROLE_VALUE.text);
    WriteBool   ('wwwgenerator','Groups',Groups.Checked);
    WriteBool   ('wwwgenerator','Resources',Resources.Checked);
    WriteBool   ('wwwgenerator','Lecturers',Lecturers.Checked);
    fsettings.FormShow(nil);
    fsettings.Save( extractFileDir(saveDialog.FileName)+'\settings.ini' );
    WriteString ('wwwgenerator','PrintSettingsFileName',extractFileDir(saveDialog.FileName)+'\settings.ini');
  end;
  iniFile.Free;

  AssignFile(f, extractFileDir(saveDialog.FileName)+'\publikacja.bat' );
  reWrite(f);

  writeLn(f, '"'+ApplicationDir + '\' + 'planowanie.exe" '+userName+' '+uutilityparent.EncryptShortString(1, 'PASSWORD:'+password, 'SoftwareFactory')+' '+DBname+' "inifile='+ saveDialog.FileName +'"');
  closeFile(f);

  s :=
  'Pliki zosta³y pomyœlnie zapisane.'+cr+
  'Teraz lub póŸniej mo¿esz rozpocz¹æ eksport uruchamiaj¹c plik publikacja.bat.'+cr+
  'Spowoduje to automatyczne odœwie¿enie danych, bez potrzeby uruchamiania programu.'+cr+
  'Mo¿esz te¿ zaharmonogramowaæ automatyczne tworzenie rozk³adów za pomoc¹ funkcji Panel sterowania->Zaplanowane zadania';

  SError(s);
end;

procedure TFWWWGenerator.BCloseClick(Sender: TObject);
begin
  Close;
end;

procedure TFWWWGenerator.bsettingsClick(Sender: TObject);
var     revertCaption    : shortString;
begin
  With FSettings do begin
    revertCaption := caption;
    BWord.Visible := False;
    BHtml.Visible := False;
    BCloseSettings.Caption   := 'Zamknij';
    caption       := 'Ustawienia eksportu';
    tsAdvanced.TabVisible := genType.ItemIndex =0;
    LCellSizes.Visible    := genType.ItemIndex =0;
    GCellSizes.Visible    := genType.ItemIndex =0;
    RCellSizes.Visible    := genType.ItemIndex =0;
    lheadergroup.Visible  := genType.ItemIndex =0;
    gheadergroup.Visible  := genType.ItemIndex =0;
    rheadergroup.Visible  := genType.ItemIndex =0;
    lfootergroup.Visible  := genType.ItemIndex =0;
    gfootergroup.Visible  := genType.ItemIndex =0;
    rfootergroup.Visible  := genType.ItemIndex =0;
    LLShowLegend.Visible  := genType.ItemIndex =0;
    LAddCreationDate.Visible   := genType.ItemIndex =0;
    LRepeatMonthNames.Visible  := genType.ItemIndex =0;
    LHideEmptyRows.Visible     := genType.ItemIndex =0;
    LHideEmptyRowsB.Visible     := genType.ItemIndex =0;
    GHideEmptyRowsB.Visible     := genType.ItemIndex =0;
    RHideEmptyRowsB.Visible     := genType.ItemIndex =0;
    Ltransposition.Visible       := genType.ItemIndex =0;
    lVerticalLines.visible     := genType.ItemIndex =0;
    lspanEmptyCells.Visible    := genType.ItemIndex =0;
    LcomboSpan.Visible         := genType.ItemIndex =0;
    LcomboSpanlabel.Visible    := genType.ItemIndex =0;
    ggShowLegend.Visible       := genType.ItemIndex =0;
    gAddCreationDate.Visible   := genType.ItemIndex =0;
    gRepeatMonthNames.Visible  := genType.ItemIndex =0;
    gHideEmptyRows.Visible     := genType.ItemIndex =0;
    gtransposition.Visible     := genType.ItemIndex =0;
    gVerticalLines.Visible     := genType.ItemIndex =0;
    gspanEmptyCells.Visible    := genType.ItemIndex =0;
    gcomboSpan.Visible         := genType.ItemIndex =0;
    gcomboSpanlabel.Visible    := genType.ItemIndex =0;
    rrShowLegend.Visible       := genType.ItemIndex =0;
    rAddCreationDate.Visible   := genType.ItemIndex =0;
    rRepeatMonthNames.Visible  := genType.ItemIndex =0;
    rHideEmptyRows.Visible     := genType.ItemIndex =0;
    rtransposition.Visible     := genType.ItemIndex =0;
    rVerticalLines.Visible     := genType.ItemIndex =0;
    rspanEmptyCells.Visible    := genType.ItemIndex =0;
    rcomboSpan.Visible         := genType.ItemIndex =0;
    rcomboSpanlabel.Visible    := genType.ItemIndex =0;
    rcomboSpan.Visible         := genType.ItemIndex =0;
    rcomboSpanlabel.Visible    := genType.ItemIndex =0;
    lhelp.Visible     := genType.ItemIndex =0;
    ghelp.Visible     := genType.ItemIndex =0;
    rhelp.Visible     := genType.ItemIndex =0;
    Lnotes_before.Visible     := genType.ItemIndex =0;
    Lnotes_after.Visible      := genType.ItemIndex =0;
    gnotes_before.Visible     := genType.ItemIndex =0;
    gnotes_after.Visible      := genType.ItemIndex =0;
    rnotes_before.Visible     := genType.ItemIndex =0;
    rnotes_after.Visible      := genType.ItemIndex =0;
    LPdfPrintOut.Visible      := genType.ItemIndex =0;
    gPdfPrintOut.Visible      := genType.ItemIndex =0;
    rPdfPrintOut.Visible      := genType.ItemIndex =0;

    lpdfg.visible      := (genType.ItemIndex =0) and (LPdfPrintOut.Checked);
    lpdfl.visible      := (genType.ItemIndex =0) and (LPdfPrintOut.Checked);
    lpdfo.visible      := (genType.ItemIndex =0) and (LPdfPrintOut.Checked);
    lpdfs.visible      := (genType.ItemIndex =0) and (LPdfPrintOut.Checked);

    gpdfg.visible      := (genType.ItemIndex =0) and (gPdfPrintOut.Checked);
    gpdfl.visible      := (genType.ItemIndex =0) and (gPdfPrintOut.Checked);
    gpdfo.visible      := (genType.ItemIndex =0) and (GPdfPrintOut.Checked);
    gpdfs.visible      := (genType.ItemIndex =0) and (gPdfPrintOut.Checked);

    rpdfg.visible      := (genType.ItemIndex =0) and (rPdfPrintOut.Checked);
    rpdfl.visible      := (genType.ItemIndex =0) and (rPdfPrintOut.Checked);
    rpdfo.visible      := (genType.ItemIndex =0) and (rPdfPrintOut.Checked);
    rpdfs.visible      := (genType.ItemIndex =0) and (rPdfPrintOut.Checked);

    LS1.Visible     := genType.ItemIndex =0;
    LS2.Visible     := genType.ItemIndex =0;
    LS3.Visible     := genType.ItemIndex =0;
    LS4.Visible     := genType.ItemIndex =0;
    LS5.Visible     := genType.ItemIndex =0;
    GS1.Visible     := genType.ItemIndex =0;
    GS2.Visible     := genType.ItemIndex =0;
    GS3.Visible     := genType.ItemIndex =0;
    GS4.Visible     := genType.ItemIndex =0;
    GS5.Visible     := genType.ItemIndex =0;
    RS1.Visible     := genType.ItemIndex =0;
    RS2.Visible     := genType.ItemIndex =0;
    RS3.Visible     := genType.ItemIndex =0;
    RS4.Visible     := genType.ItemIndex =0;
    RS5.Visible     := genType.ItemIndex =0;
    LB1.Visible     := genType.ItemIndex =0;
    LB2.Visible     := genType.ItemIndex =0;
    LB3.Visible     := genType.ItemIndex =0;
    LB4.Visible     := genType.ItemIndex =0;
    LB5.Visible     := genType.ItemIndex =0;
    GB1.Visible     := genType.ItemIndex =0;
    GB2.Visible     := genType.ItemIndex =0;
    GB3.Visible     := genType.ItemIndex =0;
    GB4.Visible     := genType.ItemIndex =0;
    GB5.Visible     := genType.ItemIndex =0;
    RB1.Visible     := genType.ItemIndex =0;
    RB2.Visible     := genType.ItemIndex =0;
    RB3.Visible     := genType.ItemIndex =0;
    RB4.Visible     := genType.ItemIndex =0;
    RB5.Visible     := genType.ItemIndex =0;
    LLink1.Visible  := genType.ItemIndex =0;
    LLink2.Visible  := genType.ItemIndex =0;
    LLink3.Visible  := genType.ItemIndex =0;
    LLink4.Visible  := genType.ItemIndex =0;
    LLink5.Visible  := genType.ItemIndex =0;
    GLink1.Visible  := genType.ItemIndex =0;
    GLink2.Visible  := genType.ItemIndex =0;
    GLink3.Visible  := genType.ItemIndex =0;
    GLink4.Visible  := genType.ItemIndex =0;
    GLink5.Visible  := genType.ItemIndex =0;
    RLink1.Visible  := genType.ItemIndex =0;
    RLink2.Visible  := genType.ItemIndex =0;
    RLink3.Visible  := genType.ItemIndex =0;
    RLink4.Visible  := genType.ItemIndex =0;
    RLink5.Visible  := genType.ItemIndex =0;
    LLinkLabel.Visible := genType.ItemIndex =0;
    GLinkLabel.Visible := genType.ItemIndex =0;
    RLinkLabel.Visible := genType.ItemIndex =0;
    LWeekPlans.Visible := genType.ItemIndex =0;
    LCurrentWeek.Visible := genType.ItemIndex =0;
    GWeekPlans.Visible := genType.ItemIndex =0;
    GCurrentWeek.Visible := genType.ItemIndex =0;
    RWeekPlans.Visible := genType.ItemIndex =0;
    RCurrentWeek.Visible := genType.ItemIndex =0;

    //LViewTypeGroup.Visible     := genType.ItemIndex =0;
    //GViewTypeGroup.Visible     := genType.ItemIndex =0;
    //RViewTypeGroup.Visible     := genType.ItemIndex =0;

    label12.Caption := iif(genType.ItemIndex =0, 'Zawartoœæ             Wielk.  Pogr.','Zawartoœæ');
    label13.Caption := iif(genType.ItemIndex =0, 'Zawartoœæ             Wielk.  Pogr.','Zawartoœæ');
    label14.Caption := iif(genType.ItemIndex =0, 'Zawartoœæ             Wielk.  Pogr.','Zawartoœæ');

    LDescGroup.Left := iif(genType.ItemIndex =0, 1, 290);
    GDescGroup.Left := iif(genType.ItemIndex =0, 1, 290);
    RDescGroup.Left := iif(genType.ItemIndex =0, 1, 290);

    LViewTypeGroup.Left := iif(genType.ItemIndex =0, 1, 290);
    GViewTypeGroup.Left := iif(genType.ItemIndex =0, 1, 290);
    RViewTypeGroup.Left := iif(genType.ItemIndex =0, 1, 290);

    ShowModal;

    BWord.Visible := True;
    BHtml.Visible := True;
    caption       := revertCaption;
    tsAdvanced.TabVisible := true;
    LCellSizes.Visible    := true;
    GCellSizes.Visible    := true;
    RCellSizes.Visible    := true;
    lheadergroup.Visible  := true;
    gheadergroup.Visible  := true;
    rheadergroup.Visible  := true;
    lfootergroup.Visible  := true;
    gfootergroup.Visible  := true;
    rfootergroup.Visible  := true;
    LLShowLegend.Visible  := true;
    LAddCreationDate.Visible   := true;
    LRepeatMonthNames.Visible  := true;
    LHideEmptyRows.Visible     := true;
    Ltransposition.Visible       := true;
    lVerticalLines.Visible     := true;
    lspanEmptyCells.Visible     := true;
    LcomboSpan.Visible         := true;
    ggShowLegend.Visible       := true;
    gAddCreationDate.Visible   := true;
    gRepeatMonthNames.Visible  := true;
    gHideEmptyRows.Visible     := true;
    gtransposition.Visible     := true;
    gVerticalLines.Visible     := true;
    gspanEmptyCells.Visible     := true;
    gcomboSpan.Visible         := true;
    rrShowLegend.Visible       := true;
    rAddCreationDate.Visible   := true;
    rRepeatMonthNames.Visible  := true;
    rHideEmptyRows.Visible     := true;
    rtransposition.Visible     := true;
    rVerticalLines.Visible     := true;
    rspanEmptyCells.Visible     := true;
    rcomboSpan.Visible         := true;
    lhelp.Visible              := true;
    Lnotes_before.Visible      := true;
    Lnotes_after.Visible       := true;
    gnotes_before.Visible      := true;
    gnotes_after.Visible       := true;
    rnotes_before.Visible      := true;
    rnotes_after.Visible       := true;

    ghelp.Visible              := true;
    rhelp.Visible              := true;
    LWeekPlans.Visible         := true;
    LCurrentWeek.Visible       := true;
    GWeekPlans.Visible         := true;
    GCurrentWeek.Visible       := true;
    RWeekPlans.Visible         := true;
    RCurrentWeek.Visible       := true;
  end;
  settingsLoaded := true;
end;

procedure TFWWWGenerator.ROMFilterClickClick(Sender: TObject);
begin
  If UFModuleFilter.ShowModal( ROMSettings.Strings, FBrowseROOMS.AvailColumnsWhereClause.Strings, 'DEFAULT') = mrOK Then Begin
    ROMfilerSettings_dsp.Text := ROMSettings.Strings.Values['Notes.Category:DEFAULT'];
    currentPeriodChange(self);
  End;
end;

procedure TFWWWGenerator.LECFilterClickClick(Sender: TObject);
begin
  If UFModuleFilter.ShowModal( LECSettings.Strings, FBrowseLECTURERS.AvailColumnsWhereClause.Strings, 'DEFAULT') = mrOK Then Begin
    LECfilerSettings_dsp.Text := LECSettings.Strings.Values['Notes.Category:DEFAULT'];
    currentPeriodChange(self);
  End;
end;

procedure TFWWWGenerator.GselectorClick(Sender: TObject);
begin
 if (sender as tcheckbox).checked then setAll(GList, true) else setAll(GList, false);
end;

procedure TFWWWGenerator.rselectorclick(Sender: TObject);
begin
 if (sender as tcheckbox).checked then setAll(RList, true) else setAll(RList, false);
end;

procedure TFWWWGenerator.lselectorClick(Sender: TObject);
begin
 if (sender as tcheckbox).checked then setAll(LList, true) else setAll(LList, false);
end;

procedure TFWWWGenerator.BOtherClick(Sender: TObject);
begin
  If OpenDialog.Execute then
   xslt.Lines.LoadFromFile(openDialog.FileName);
end;

procedure TFWWWGenerator.BShowAllClick(Sender: TObject);
begin
  xslt.Lines.Assign(mdefault.Lines);
end;

procedure TFWWWGenerator.SpeedButton1Click(Sender: TObject);
begin
  SError('Je¿eli w witrynie chcesz umieœciæ dodatkow¹ informacjê nt. okresu (np. wersja robocza), umieœæ j¹ w tym polu');

end;

procedure TFWWWGenerator.PageNameHelpClick(Sender: TObject);
begin
  SError('Mo¿esz zostawiæ to pole puste, wówczas nazwa okresu bêdzie nazw¹ strony');
end;

// nazwa strony w index.html; puste pole = nazwa okresu
procedure TFWWWGenerator.GenQRCodesClick(Sender: TObject);
begin
  QRDomain.Visible := GenQRCodes.Checked;
  if QRDomain.Visible and Visible then QRDomain.SetFocus;
end;

//2026-11: "Generuj kody QR dla sal do pliku KodyQR.docx": KodyQR.docx in the folder of the website - for every room
//of the website a label with its QR code (4 per A4 page, a frame, the name of the room), to be printed and put on
//the door. The QR code holds the address of the timetable of the room on the website (QRDomain + the file name,
//like the link in index.html, with ?CurrentWeek=Y when "Wyœwietl bie¿¹cy tydzieñ" is on) - the phone opens the plan
//of the current week. The codes are drawn by UQRCode (Word 2010 has no QR field), the document is made by Word.
procedure TFWWWGenerator.generateRoomQRCodes;
const PLACEHOLDER = 'https://Tu_wpisz_domene_swojej_uczelni';
var domain, fileExt, url, tmpDir, bmpFile, fileName : string;
    rooms, bmps : TStringList;
    t, n, p : integer;
    wd, doc, tbl, cell, rng, shp : OleVariant;
    bmp : TBitmap;
    currentWeek : boolean;
    buf : array[0..MAX_PATH] of Char;
  // cm -> points (Word: CentimetersToPoints called with an integer fails - "Unspecified error")
  function cmToPt(cm : double) : double;
  begin
    result := cm * 72 / 2.54;
  end;
  // the file name in the address: UTF-8, percent-encoded (like a browser does with the link of index.html)
  function urlEncode(const s : string) : string;
  var u : string;
      i : integer;
  begin
    u := UTF8Encode(s);
    result := '';
    for i := 1 to Length(u) do
      if u[i] in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.', '~'] then result := result + u[i]
      else result := result + '%' + IntToHex(Ord(u[i]), 2);
  end;
  procedure msg(const s : string);
  begin
    fmain.wlog('QR: ' + s);
    if not fmain.silentMode then SError(s);
  end;
begin
  domain := Trim(QRDomain.Text);
  while (domain <> '') and (domain[Length(domain)] = '/') do Delete(domain, Length(domain), 1);
  if (domain = '') or (AnsiCompareText(domain, PLACEHOLDER) = 0) then begin
    msg('Plik KodyQR.docx nie zosta³ utworzony: wpisz adres witryny uczelni (pole obok "Generuj kody QR dla sal do pliku KodyQR.docx").');
    exit;
  end;
  if not Resources.Checked then begin
    msg('Plik KodyQR.docx nie zosta³ utworzony: zaznacz zasoby (sale), dla których tworzona jest witryna.');
    exit;
  end;
  fileExt := iif(FSettings.RPdfPrintOut.Checked, '.pdf', '.htm');
  currentWeek := (fileExt = '.htm') and FSettings.RWeekPlans.Checked and FSettings.RCurrentWeek.Checked and not FSettings.weeklyView.Checked;
  GetTempPath(MAX_PATH, buf);
  tmpDir := IncludeTrailingPathDelimiter(StrPas(buf));
  rooms := TStringList.Create;
  bmps  := TStringList.Create;
  try
    for t := 0 to RList.Count - 1 do
      if RList.Checked[t] then rooms.Add(RList.Items[t]);
    if rooms.Count = 0 then begin
      msg('Plik KodyQR.docx nie zosta³ utworzony: brak zaznaczonych sal.');
      exit;
    end;
    setStatus('Tworzenie kodów QR dla sal (KodyQR.docx)...');
    try
      wd := CreateOleObject('Word.Application');
      try
        wd.Visible := false;
        wd.DisplayAlerts := 0;
        doc := wd.Documents.Add;
        doc.PageSetup.TopMargin    := cmToPt(1);
        doc.PageSetup.BottomMargin := cmToPt(1);
        doc.PageSetup.LeftMargin   := cmToPt(1);
        doc.PageSetup.RightMargin  := cmToPt(1);
        // 2 x 2 labels on an A4 page: a frame around every label, a label is not split between pages
        tbl := doc.Tables.Add(doc.Range, (rooms.Count + 1) div 2, 2);
        tbl.Borders.Enable := true;
        tbl.Borders.OutsideLineWidth := 12;
        tbl.Borders.InsideLineWidth  := 12;
        tbl.Rows.AllowBreakAcrossPages := false;
        tbl.Rows.HeightRule := 2;   // wdRowHeightExactly
        tbl.Rows.Height := cmToPt(13.7);
        tbl.Range.ParagraphFormat.Alignment  := 1;   // centre
        tbl.Range.ParagraphFormat.SpaceAfter := 0;
        for n := 0 to rooms.Count - 1 do begin
          setStatus('Kod QR: ' + rooms[n]);
          progressStep;
          url := domain + '/' + urlEncode(StringToValidFileName(rooms[n]) + fileExt) + iif(currentWeek, '?CurrentWeek=Y', '');
          bmpFile := tmpDir + 'plansoft_qr_' + IntToStr(n) + '.bmp';
          bmp := QRCodeToBitmap(url, QR_ECC_MEDIUM, 10, 4);   // url: ASCII only (encoded)
          try
            bmp.SaveToFile(bmpFile);
          finally
            bmp.Free;
          end;
          bmps.Add(bmpFile);
          cell := tbl.Cell(n div 2 + 1, n mod 2 + 1);
          cell.VerticalAlignment := 1;   // centre
          cell.Range.Text := 'Sala'#13 + rooms[n] + #13 + iif(currentWeek, 'Plan zajêæ – bie¿¹cy tydzieñ', 'Plan zajêæ') + #13;
          cell.Range.Paragraphs.Item(1).Range.Font.Size  := 14;
          cell.Range.Paragraphs.Item(1).Range.Font.Color := 8421504;   // grey
          cell.Range.Paragraphs.Item(2).Range.Font.Size  := 30;
          cell.Range.Paragraphs.Item(2).Range.Font.Bold  := true;
          cell.Range.Paragraphs.Item(3).Range.Font.Size  := 12;
          cell.Range.Paragraphs.Item(3).SpaceAfter := 10;
          rng := cell.Range;
          rng.MoveEnd(1, -1);
          rng.Collapse(0);
          shp := doc.InlineShapes.AddPicture(bmpFile, false, true, rng);
          shp.Width  := cmToPt(6.5);
          shp.Height := cmToPt(6.5);
          rng := cell.Range;
          rng.MoveEnd(1, -1);
          rng.Collapse(0);
          rng.InsertAfter(#13'Zeskanuj telefonem'#13 + url);
          p := cell.Range.Paragraphs.Count;
          cell.Range.Paragraphs.Item(p - 1).Range.Font.Size := 11;
          cell.Range.Paragraphs.Item(p - 1).SpaceBefore := 8;
          cell.Range.Paragraphs.Item(p).Range.Font.Size  := 7;
          cell.Range.Paragraphs.Item(p).Range.Font.Color := 8421504;
        end;
        fileName := Folder.Text + '\KodyQR.docx';
        if FileExists(fileName) then DeleteFile(fileName);
        doc.SaveAs(fileName, 16);   // wdFormatDocumentDefault (docx)
        doc.Close(0);
      finally
        wd.Quit;
        wd := Unassigned;
      end;
    except
      on E : Exception do msg('Nie uda³o siê utworzyæ pliku KodyQR.docx (potrzebny jest program Microsoft Word): ' + E.Message);
    end;
    for t := 0 to bmps.Count - 1 do DeleteFile(bmps[t]);
  finally
    rooms.Free;
    bmps.Free;
  end;
end;

//2026-11: FProgress while the website is created: the next timetable (or room of KodyQR.docx) is ready
procedure TFWWWGenerator.progressStep;
begin
  inc(progressDone);
  if progressTotal <= 0 then exit;
  progressSet(round(progressDone * 100 / progressTotal));
end;

//2026-11: "Przyrostek do tytu³u" - added at the end of TITLE of every timetable (' ' + suffix; empty - nothing)
function TFWWWGenerator.titleSuffixText : string;
begin
  result := Trim(TitleSuffix.Text);
  if result <> '' then result := ' ' + XMLescapeChars(result);
end;

//2026-11: TITLE of a timetable: "Plan zajêæ - <name> - <dates of the period>" + "Przyrostek do tytu³u"
function wwwTimetableTitle(name, periodId : string) : string;
begin
  result := 'Plan zajêæ - ' + XMLescapeChars(name) + ' - ' +
            DModule.SingleValue('select to_char(date_from, ''dd.mm.yyyy'')||'' - ''||to_char(date_to, ''dd.mm.yyyy'') from periods where id = '+periodId);
  if Assigned(FWWWGenerator) then result := result + FWWWGenerator.titleSuffixText;
end;

function TFWWWGenerator.getPageTitle : string;
begin
  if trim(PageName.Text) <> '' then result := trim(PageName.Text)
                               else result := currentPeriod_VALUE.Text;
end;

procedure TFWWWGenerator.FormClose(Sender: TObject;
  var Action: TCloseAction);
begin
  inherited;
  //ini file does not support chars longer than 2024 chars
  //UutilityParent.SaveToIni (UUtilityParent.StringsPATH + extractFileName(Application.ExeName) + '.FWWWGenerator.ini','main',[xslt, css]);
  xslt.Lines.SaveToFile(UUtilityParent.StringsPATH + extractFileName(Application.ExeName) + '.FWWWGenerator.xslt.ini');
  css.Lines.SaveToFile(UUtilityParent.StringsPATH + extractFileName(Application.ExeName) + '.FWWWGenerator.menucss.ini');

end;

// "..." - otwiera katalog witryny; katalogu, którego jeszcze nie ma, najpierw tworzy
procedure TFWWWGenerator.SpeedButton2Click(Sender: TObject);
var dir : string;
begin
  dir := Trim(Folder.Text);
  if dir = '' then begin
    SError('Wpisz katalog w polu "Utwórz witrynê w katalogu".');
    exit;
  end;
  if not DirectoryExists(dir) then
    if not ForceDirectories(dir) then begin
      SError('Nie mo¿na utworzyæ katalogu "' + dir + '".' + cr + 'SprawdŸ, czy œcie¿ka jest poprawna i czy masz uprawnienia do zapisu.');
      exit;
    end;
  ShowFolder(dir);
end;


procedure TFWWWGenerator.currentPeriod_VALUEClick(Sender: TObject);
begin
  BitBtnPERClick(nil);

end;



end.
