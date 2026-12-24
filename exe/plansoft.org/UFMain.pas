unit UFMain;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  UFormConfig, ExtCtrls, StdCtrls, Buttons, ComCtrls, StrHlder,
  UCommon, DM, UFReadString, Menus, UFInfo, Tabs, Mask, DBCtrls, Grids,
  ToolEdit, db, UFDatabaseLogin,
  WSDLBind, XMLSchema, ImgList, UrlMon, adodb, UFKPI, ShellAPI,
  DBGrids, UUtilityParent, DateUtils, XPMan, UFLegendNavigation, UWeekSync;

var dGeneralDebug : string;

const
  clMove        =  1;
  clCopy        =  2;
  clDeleteLec   =  3;
  clDeleteGro   =  4;
  clDeleteRes   =  5;
  clDeleteOwner = 23;
  clAttachLec   =  6;
  clAttachGro   =  7;
  clAttachRes   =  8;
  clAttachOwner = 22;
  clChangeSub   =  9;
  clChangeFor   = 10;
  clChangeOwner = 11;
  clChangeCColor= 12;
  clDeleteSub   = 13;
  clChangeDesc1 = 14;
  clChangeDesc2 = 15;
  clChangeDesc3 = 16;
  clChangeDesc4 = 17;
  clDeleteDesc1 = 18;
  clDeleteDesc2 = 19;
  clDeleteDesc3 = 20;
  clDeleteDesc4 = 21;

  C_RIGHT       = 1;
  C_LEFT        = 2;
  C_FLOATING    = 3;

  calReserved = -9999;

Type TClassBy = procedure     (DAY1, DAY2 : String; Zajecia: Integer; childId : String; Var Status : Integer; Var Class_ : TClass_);

type TClassByChildCache = Class
                     Count    : Integer;
                     FirstDay : Integer;
                     MaxHours : integer;
                     // Data[0] - 1 dzieñ okresu, Data[1]- drugi itd.
                     Classes : Array Of  //day
                             Array Of //hour
                               Record
                                Class_        : TClass_;
                                Status        : Integer;
                                Valid         : Boolean;
                                // 2026-12: classes of excluded groups (EXCLUSIONS, print_exclusion='+') at this term,
                                // not classes of the group itself; nil (4 bytes) for almost every cell
                                Others        : TClassArray;
                               End;
                     dPER_ID : Integer;
                     // 2026-12: ids of the excluded resources shown in the grid of this resource ('id1,id2'), '' = none
                     dExclIds : String;
                     // 2026-12: the type of the resource of the cache ('L', 'G', 'R' - ccLoadPeriod pres_type)
                     dResType : String;
                     dchildId : String;
                     d_SQL : String;
                     dHighData : integer;
                     dinitDone : String;
                     dResetByCLA_IDDone : String;
                     dResetByDayDone : String;
                     d_GetClassByDone : String;
                     dLastError : string;
                     private
                      //Procedure Add(TS : TTimeStamp; Zajecia: Integer; Var Status : Integer; Var Class_ : TClass_);
                      Procedure ccLoadPeriod(PER_ID : Integer; childId : String; _SQL : String; pres_type: string);
                      Procedure ccGetClass(TS : TTimeStamp; Zajecia: Integer; childId : String; Var Status : Integer; Var Class_ : TClass_; ClassBy : TClassBy);
                      Procedure ccLoadExcluded(aDateFrom, aDateTo : String; aHour : Integer);
                      Procedure ccCellResult(t, h : Integer; Var Status : Integer; Var Class_ : TClass_);
                     public
                      Procedure ResetByCLA_ID(CLA_ID : Integer; pday : ttimestamp; phour : integer);
                      Procedure ResetByDay(TS : TTimeStamp; Zajecia: Integer);
                   End;

// 2026-12 (exclusions of groups): set by every TClassByChildCache.ccGetClass - read them right after GetClass
//   gCellExcluded - the returned class (ClassFound) is a class of an excluded group, not of the group itself
//   gCellClasses  - Status = ClassMulti: the classes of the excluded groups at the term
var gCellExcluded : Boolean = false;
    gCellClasses  : TClassArray;

type TClassByLecturerCaches
                           = class
                               maxLength : integer;
                               position  : integer;
                               PER_ID: Integer;
                               data : Array of record
                                 Cache : TClassByChildCache;
                                 childId : string;
                               end;

                               procedure init;
                               Procedure LgetClass(TS : TTimeStamp; Zajecia: Integer; childId : String; Var Status : Integer; Var Class_ : TClass_);
                               Procedure reset(aPER_ID: Integer; reloadFromDatabase : boolean);
                               Procedure resetByCLA_ID(CLA_ID : Integer; pday : ttimestamp; phour : integer);
                               Procedure resetByDay(TS : TTimeStamp; Zajecia: Integer);
                             end;

type TClassByGroupCaches = class
                               maxLength : integer;
                               position  : integer;
                               PER_ID: Integer;
                               data : Array of record
                                 GCache : TClassByChildCache;
                                 childId : string;
                               end;
                               procedure init;
                               Procedure getClass(TS : TTimeStamp; Zajecia: Integer; childId : String; Var Status : Integer; Var Class_ : TClass_);
                               Procedure reset(aPER_ID: Integer; reloadFromDatabase : boolean);
                               Procedure resetByCLA_ID(CLA_ID : Integer; pday : ttimestamp; phour : integer);
                               Procedure resetByDay(TS : TTimeStamp; Zajecia: Integer);
                             end;

type TClassByResCaches = class
                               maxLength : integer;
                               position  : integer;
                               PER_ID: Integer;
                               data : Array of record
                                 Cache : TClassByChildCache;
                                 childId : string;
                               end;
                               procedure init;
                               Procedure getClass(TS : TTimeStamp; Zajecia: Integer; childId : String; Var Status : Integer; Var Class_ : TClass_);
                               Procedure reset(aPER_ID: Integer; reloadFromDatabase : boolean);
                               Procedure resetByCLA_ID(CLA_ID : Integer; pday : ttimestamp; phour : integer);
                               Procedure resetByDay(TS : TTimeStamp; Zajecia: Integer);
                             end;
     // Przedmiot (subject) view: several classes can run in parallel in the same day/hour slot
     // for one subject, so each cell holds a LIST of TClass_, not a single one like the caches above.
     // Deliberately kept separate from TClassByChildCache/TClassByXCaches: no dependency-classes
     // stored proc, no link table (direct CLASSES.SUB_ID filter), single-selection only (no cross-table).
     TClassBySubjectCache = class
                               PER_ID   : Integer;
                               SubId    : String;
                               FirstDay : Integer;
                               Count    : Integer;
                               MaxHours : Integer;
                               Loaded   : Boolean;
                               Classes  : Array Of Array Of TClassArray; //[day][hour] -> parallel classes in that slot
                               Procedure init;
                               Procedure ccLoadPeriod(aPER_ID : Integer; aSubId : String);
                               Function  GetClasses(TS : TTimeStamp; Zajecia: Integer; aPER_ID : Integer; aSubId : String) : TClassArray;
                               Procedure reset(aPER_ID: Integer; reloadFromDatabase : boolean);
                               Procedure resetByCLA_ID(CLA_ID : Integer; pday : ttimestamp; phour : integer);
                             end;
     TReservationsCache = Class
                     Count    : Integer;
                     FirstDay : Integer;
                     maxHours : integer;
                     PER_ID: ShortString;
                     // Data[0] - 1 dzieñ okresu, Data[1]- drugi itd.
                     Storage : Array Of Array Of String;

                     public
                      Procedure ReservationsCacheLoadPeriod(PPER_ID : String);
                      Function IsReserved(TS: TTimeStamp; Zajecia : Integer) : String;
                      Procedure Invert(TS: TTimeStamp; Zajecia: Integer);
                      Procedure QueueCloneHolidaysToChilds;

                     private
                      Procedure Init(aFirstDay, aCount, aMaxHours : Integer);
                   End;
Type
     tBusyClassesCache = Class
                     Count    : Integer;
                     FirstDay : Integer;
                     Valid    : Boolean;
                     maxHours : integer;
                     // 2026-12: week + objects in columns ("poka¿ wolne terminy" of the objects of the tab): every column
                     // shows the busy terms of its own object (and of the objects excluded with it) - not of the other columns
                     perObj      : boolean;
                     perObjCol   : string;       // calc_lec_ids / calc_gro_ids / calc_rom_ids
                     perObjOther : string;       // SQL: count of the reasons common for all columns (cntL+cntR...)
                     objSets     : TStringList;  // object id = ';id;excluded ids;'
                     loadedMode  : string;       // tab and layout of the grid of the loaded data (see modeKey)
                     // Data[0] - 1 dzieñ okresu, Data[1]- drugi itd.
                     global : Array Of
                             Array Of
                               Record
                                isBusy  : Boolean;
                                busyCnt : integer;
                                claIds  : string;
                                bgroups : string;
                                // 2026-12: perObj - classes of the cell, one per line: <ids of the objects of the tab>#1<C = busy
                                // for all columns (lecturer / room)>#1<groups>#1<text as in claIds>; IsBusy selects per column
                                lines   : string;
                               End;
                     ratio : Array Of
                             Array Of
                               Record
                                ratio        : integer;
                                // wpisy preferowanych terminów: id #1 wartoœæ #1 nazwa zasobu, wpisy oddzielone #2
                                hints        : string;
                               End;
                     public
                      Procedure _LoadPeriod(PER_ID : Integer);
                      function modeKey : string;
                      Procedure Init(aFirstDay, aCount, aMaxHours : Integer);
                      Procedure ClearCache;
                      procedure IsBusy(TS : TTimeStamp; Zajecia: Integer; var out_isbusy : boolean; var out_busycnt : integer; var out_ratio : integer; var out_claIds : string; var out_bgroups : string; const objId : integer = -1);
                      procedure SetRatio(TS: TTimeStamp; Zajecia: Integer; pratio : integer; pres_id : integer);
                      procedure GetHints(TS : TTimeStamp; Zajecia : Integer; objId : integer; var out_ratio : integer; var out_text : string);
                      //Procedure ResetByCLA_ID(CLA_ID : Integer);
                      //Procedure ResetByDay(TS : TTimeStamp; Zajecia: Integer);
                   End;


Type TPointers = Array[1..maxInClass] of Integer;
// Not used positions should be set to value 0 !

//2026-12: fills P with the ids of the list (separator ';'), the rest of P is set to 0. More than maxInClass ids:
//  what <> '' -> exception with a readable message (instead of Range check error); what = '' -> the first maxInClass ids
procedure IdsToPointers(const ids : string; var P : TPointers; const what : string = '');

Type
TNodeInfo = class
  public
    Id: string;
  end;

//2026-11: Plan2 - study plan item (SPL_ITEMS) in the "Plan studiów" list (TreeRecentlyused)
TSplNodeInfo = class(TNodeInfo)
  public
    LecId, GroId, SubId, ForId : string;
    Caption : string;
    //row of the list: names, hours, position in the default order (sort order of the plan)
    PerName, SubName, ForName, GroName, LecName : string;
    Planned, Scheduled : double;
    Pos : integer;
  end;

type tgridCustomLabels = Array[1..dm.maxHours] Of String[20];



type
  TFMain = class(TFormConfig)
    Holder: TStrHolder;
    BottomPanel: TPanel;
    MainPanel: TPanel;
    Temp: TStrHolder;
    MM: TMainMenu;
    Pomoc1: TMenuItem;
    Tkaninyinformacje1: TMenuItem;
    Plik1: TMenuItem;
    Zamknij1: TMenuItem;
    TopPanel: TPanel;
    LeftPanel: TPanel;
    TabViewType: TTabSet;
    StatusBar: TStatusBar;
    ConGroup: TEdit;
    CONGROUP_value: TEdit;
    conResCat0: TEdit;
    conResCat0_value: TEdit;
    ConSubject: TEdit;
    CONSUBJECT_value: TEdit;
    Sowniki1: TMenuItem;
    mmprofileObjectNameR1s: TMenuItem;
    mmprofileObjectNameR2s: TMenuItem;
    RESOURCES: TMenuItem;
    mmprofileObjectNameC1s: TMenuItem;
    mmprofileObjectNameC2s: TMenuItem;
    mmprofileObjectNamePeriods: TMenuItem;
    Legend: TSpeedButton;
    Normal: TSpeedButton;
    bReports: TSpeedButton;
    BAddClass: TSpeedButton;
    DeepRefreshButton: TSpeedButton;
    Zapisz1: TMenuItem;
    N1: TMenuItem;
    BDeleteClass: TSpeedButton;
    BEditClass: TSpeedButton;
    N2: TMenuItem;
    Ustawieniaprogramu1: TMenuItem;
    mmprofileObjectNamePlanners: TMenuItem;
    Narzdzia1: TMenuItem;
    Uprawnieniadoobiektw1: TMenuItem;
    BLogin: TSpeedButton;
    Edycja1: TMenuItem;
    bwww: TSpeedButton;
    ConLecturer: TEdit;
    CONLECTURER_value: TEdit;
    ShowFreeTermsL: TCheckBox;
    ShowAllAnyL: TComboBox;
    LprofileObjectNamePeriod: TLabel;
    conPeriod: TEdit;
    conPeriod_VALUE: TEdit;
    ShowFreeTermsG: TCheckBox;
    ShowAllAnyG: TComboBox;
    ShowFreeTermsR: TCheckBox;
    ShowAllAnyResCat0: TComboBox;
    ValidL: TBitBtn;
    ValidG: TBitBtn;
    ValidR: TBitBtn;
    rorL: TBitBtn;
    rorG: TBitBtn;
    rorR: TBitBtn;
    LprofileObjectNameC2: TLabel;
    CONFORM: TEdit;
    CONFORM_VALUE: TEdit;
    RespectCompletions: TCheckBox;
    Widok1: TMenuItem;
    mmplanL: TMenuItem;
    mmplanG: TMenuItem;
    mmplanR: TMenuItem;
    N7: TMenuItem;
    Kategoriezasobw1: TMenuItem;
    Pobierzdanezpliku1: TMenuItem;
    Zapiszdanedopliku1: TMenuItem;
    N9: TMenuItem;
    Legenda1: TMenuItem;
    Narzdzia2: TMenuItem;
    N4: TMenuItem;
    Statystyki1: TMenuItem;
    Penyprzegld1: TMenuItem;
    UtwrzwitrynWWW1: TMenuItem;
    Zalogujponownie1: TMenuItem;
    N11: TMenuItem;
    Odwie1: TMenuItem;
    N13: TMenuItem;
    LCONROLE_VALUE: TLabel;
    conRole: TEdit;
    conRole_VALUE: TEdit;
    MORG_UNITS: TMenuItem;
    Ustawieniakonfiguracyjne1: TMenuItem;
    mmconsolidation: TMenuItem;
    N14: TMenuItem;
    MMDiagram: TMenuItem;
    AutoSaver: TTimer;
    Shape10a: TShape;
    bSeeAvailable: TSpeedButton;
    bfavpopup: TSpeedButton;
    Zestawywarto1: TMenuItem;
    Listywarto1: TMenuItem;
    N18: TMenuItem;
    Zmiehas1: TMenuItem;
    Shape7a: TShape;
    Shape1a: TShape;
    BFullScreen: TSpeedButton;
    Timer1: TTimer;
    DelPopup: TPopupMenu;
    ppDelete: TMenuItem;
    ppminusL: TMenuItem;
    ppminusG: TMenuItem;
    ppminusR: TMenuItem;
    EditPopup: TPopupMenu;
    MenuItem1: TMenuItem;
    ppaddL: TMenuItem;
    ppAddG: TMenuItem;
    ppAddR: TMenuItem;
    beditpopup: TSpeedButton;
    ppchangeS: TMenuItem;
    ppchangeF: TMenuItem;
    cmdattachLec: TMenuItem;
    N21: TMenuItem;
    N19: TMenuItem;
    N22: TMenuItem;
    N110: TMenuItem;
    N23: TMenuItem;
    Wszystkich1: TMenuItem;
    Wybranego1: TMenuItem;
    Wszystkie1: TMenuItem;
    Wybran1: TMenuItem;
    Wszystkir1: TMenuItem;
    Wybrany1: TMenuItem;
    ppChangeO: TMenuItem;
    ppminusS: TMenuItem;
    Kopiowaniegrupowe1: TMenuItem;
    NCopyTimetable: TMenuItem;
    mmpurge: TMenuItem;
    Atrybuty1: TMenuItem;
    N16: TMenuItem;
    ImageList: TImageList;
    FavouritePopup: TPopupMenu;
    N100Zdecydowanienieplanujwtymterminie1: TMenuItem;
    N100Zdecydowanieplanujwtymterminie1: TMenuItem;
    N000Terminneutrealny1: TMenuItem;
    N050Raczejnieplanujwtymterminie1: TMenuItem;
    N050Planujwtymterminie1: TMenuItem;
    FavIL: TImageList;
    Zdecydowanienieplanuj1: TMenuItem;
    Zdecydowanieplanuj1: TMenuItem;
    Nieplanuj1: TMenuItem;
    Lepiejplanuj1: TMenuItem;
    FavOff: TMenuItem;
    FavSelected: TMenuItem;
    FavAll: TMenuItem;
    Przej1: TMenuItem;
    lecpopup: TPopupMenu;
    Wybierz1: TMenuItem;
    Dodaj1: TMenuItem;
    gropopup: TPopupMenu;
    MenuItem5: TMenuItem;
    MenuItem6: TMenuItem;
    respopup: TPopupMenu;
    MenuItem7: TMenuItem;
    MenuItem8: TMenuItem;
    ppchangeClass: TMenuItem;
    ColorDialog: TColorDialog;
    conResCat1: TEdit;
    conResCat1_value: TEdit;
    rorResCat1: TBitBtn;
    ShowFreeTermsResCat1: TCheckBox;
    ShowAllAnyResCat1: TComboBox;
    ValidResCat1: TBitBtn;
    ResCat1popup: TPopupMenu;
    MenuItem9: TMenuItem;
    MenuItem10: TMenuItem;
    BRescat1: TSpeedButton;
    BRescat0: TSpeedButton;
    LprofileObjectNameL: TSpeedButton;
    LprofileObjectNameG: TSpeedButton;
    gridFont: TFontDialog;
    pRightDockPanel: TPanel;
    VSplitter: TSplitter;
    Splitter1: TSplitter;
    pLeftDockPanel: TPanel;
    Kombinacjezasobw1: TMenuItem;
    Dozwolonekombinacjetypwzasobw1: TMenuItem;
    massImport: TMenuItem;
    exportTimetable: TMenuItem;
    Rejestracaus1: TMenuItem;
    XPManifest1: TXPManifest;
    BCopy: TSpeedButton;
    BPaste: TSpeedButton;
    Finanse1: TMenuItem;
    Osobyfizyczneiprawne1: TMenuItem;
    Partiedokumentw1: TMenuItem;
    Fakturyrachunkip1: TMenuItem;
    Liniedokumentw1: TMenuItem;
    Konfiguracja1: TMenuItem;
    EksportujdoGoogleKalendarz1: TMenuItem;
    Siatkagodzinowa1: TMenuItem;
    bdelpopup: TSpeedButton;
    BitBtnPER: TSpeedButton;
    selectl: TBitBtn;
    selectg: TBitBtn;
    selectr: TBitBtn;
    selectResCat1: TBitBtn;
    BitBtnROLE: TSpeedButton;
    BitBtnSUB: TSpeedButton;
    BitBtnFORM: TSpeedButton;
    BClearSx: TBitBtn;
    BClearF: TBitBtn;
    BitBtnCLEARROLE: TBitBtn;
    BSelectComb: TSpeedButton;
    Listazajchistoriazmian1: TMenuItem;
    Wydrukiwukadzietygodnia1: TMenuItem;
    Zajciawgprzedmiotwukadtygodniowy1: TMenuItem;
    Zajciawgwykadowcwukadtygodniowy1: TMenuItem;
    Zajciawggrupukadtygodniowy1: TMenuItem;
    Zajciawgzasobwukadtygodniowy1: TMenuItem;
    Zajciawgformukadtygodniowy1: TMenuItem;
    Przedmiotyvswykladowcy1: TMenuItem;
    Przedmiotyvsgrupy1: TMenuItem;
    Przedmiotyvssale1: TMenuItem;
    Wykladowcyvsgrupy1: TMenuItem;
    Wykladowcyvssale1: TMenuItem;
    Grupyvssale1: TMenuItem;
    Innatabelaprzestawna1: TMenuItem;
    Kadyprzedmiotwoddzielnejtabeli1: TMenuItem;
    Jednatabeladlawszystkich1: TMenuItem;
    Kadywykadowcawoddzielnejtabeli1: TMenuItem;
    Kadagrupawoddzielnejtabeli1: TMenuItem;
    Kadyzasbwoddzielnejtabeli1: TMenuItem;
    Kadaformawoddzielnejtabeli1: TMenuItem;
    Jednatabeladlawszystkich2: TMenuItem;
    v1: TMenuItem;
    Jednatabeladlawszystkich3: TMenuItem;
    Jednatabeladlawszystkich4: TMenuItem;
    DBUpdates: TMemo;
    Wskanikiefektywnoci1: TMenuItem;
    Label2: TLabel;
    SearchPanel: TPanel;
    TreeView1: TTreeView;
    Panel1: TPanel;
    SearchMenu1: TEdit;
    SwitchMenu: TSpeedButton;
    FastQuery: TADOQuery;
    FastQueryString: TMemo;
    Splitter2: TSplitter;
    Penyekran1: TMenuItem;
    BFastSearchNew: TSpeedButton;
    pSearchMenuadd: TPopupMenu;
    Nowywykadowca1: TMenuItem;
    Nowagrupa1: TMenuItem;
    Nowyzasb1: TMenuItem;
    Nowyprzedmiot1: TMenuItem;
    Nowysemestr1: TMenuItem;
    SpeedButton1: TSpeedButton;
    SpeedButton2: TSpeedButton;
    SpeedButton3: TSpeedButton;
    SpeedButton4: TSpeedButton;
    Label3: TLabel;
    Label4: TLabel;
    BCloseApp: TSpeedButton;
    RefreshAfterOnShow: TTimer;
    Cdesc1: TMenuItem;
    Cdesc2: TMenuItem;
    Cdesc3: TMenuItem;
    Cdesc4: TMenuItem;
    Ddesc1: TMenuItem;
    Ddesc2: TMenuItem;
    Ddesc3: TMenuItem;
    Ddesc4: TMenuItem;
    FillPopup: TPopupMenu;
    FillAddIfEmpty: TMenuItem;
    FillAdd: TMenuItem;
    FillDelete: TMenuItem;
    reportsPopup: TPopupMenu;
    Raportowaniezaawansowane1: TMenuItem;
    abelaprzestawna1: TMenuItem;
    wwwPopup: TPopupMenu;
    Utwrzwitrynwww2: TMenuItem;
    EksportujdoGoogleKalendarz2: TMenuItem;
    WskanikiefektywnociwykresyGoogle1: TMenuItem;
    N12: TMenuItem;
    fastQueryGenericString: TMemo;
    gridPanel: TPanel;
    Grid: TDrawGrid;
    refreshFilter: TTimer;
    Preferowaneterminy1: TMenuItem;
    N20: TMenuItem;
    Lista1: TMenuItem;
    DrawSuppressionS: TCheckBox;
    DrawSuppressionF: TCheckBox;
    CalViewPanel: TPanel;
    L4: TLabel;
    tt_notes: TMemo;
    BShowCellLayout: TSpeedButton;
    PanelRecentlyUsed: TPanel;
    Splitter3: TSplitter;
    Panel2: TPanel;
    TreeRecentlyused: TTreeView;
    recentlyUsedQuery: TMemo;
    TreeMode: TComboBox;
    mostlyUsedQuery: TMemo;
    TopCntQuery: TMemo;
    TopCntPeriodQuery: TMemo;
    TreeModeCleanup: TSpeedButton;
    ppAddO: TMenuItem;
    ppminusO: TMenuItem;
    Przywr1: TMenuItem;
    Odczwybranego1: TMenuItem;
    Przywrckomunikaty1: TMenuItem;
    mmAllowGridDrag: TMenuItem;
    recreateDependencies: TMenuItem;
    ReservationType: TEdit;
    LabelReservationType: TLabel;
    Preview: TSpeedButton;
    sqlCheckConflicts: TMemo;
    N3: TMenuItem;
    Zarzdzeniedanymi1: TMenuItem;
    N6: TMenuItem;
    N8: TMenuItem;
    N15: TMenuItem;
    USOSIntegracja1: TMenuItem;
    Listaobecno1: TMenuItem;
    attendanceList: TADOQuery;
    N24: TMenuItem;
    Pulpit1: TMenuItem;
    SearchMenu2: TEdit;
    SearchMenu3: TEdit;
    SpeedButton5: TSpeedButton;
    BUndo: TSpeedButton;
    Integration: TMenuItem;
    Listaobecno2: TMenuItem;
    Zmianywrozkadziezaj1: TMenuItem;
    Zmianywrozkadziezaj2: TMenuItem;
    gridRefresh: TTimer;
    RaportZdrowieSystemu1: TMenuItem;
    N25: TMenuItem;
    N26: TMenuItem;
    Znajjdwolnsal1: TMenuItem;
    Zajto1: TMenuItem;
    Zajtoscwyk1: TMenuItem;
    N27: TMenuItem;
    WeeksPopup: TPopupMenu;
    GoToDate: TSpeedButton;
    SQLCreateWeeks: TMemo;
    EditPeriod: TSpeedButton;
    WeekDown: TSpeedButton;
    PrevWeek: TSpeedButton;
    NextWeek: TSpeedButton;
    WeekUp: TSpeedButton;
    WeekSync: TSpeedButton;
    PPreview: TPopupMenu;
    MenuItem4: TMenuItem;
    MenuItem11: TMenuItem;
    WeeklySchoolPlan1: TMenuItem;
    WeeklyTimetable1: TMenuItem;
    CLASSES_ALLOWED: TCheckBox;
    Wzbogacaniedanych1: TMenuItem;
    CopyDays: TBitBtn;
    PPCopyDays: TPopupMenu;
    Przedskopiowanieskasujistniajcedniwolne1: TMenuItem;
    Nieusuwajistniajcedniwolne1: TMenuItem;
    sql_COM_SEARCH: TMemo;
    TTNavigator: TTimer;
    HolidaysQueueTimer: TTimer;
    N10: TMenuItem;
    Wersjonowanie1: TMenuItem;
    showbgroups: TCheckBox;
    LprofileObjectNameC1: TSpeedButton;
    HeaderGrid: TDrawGrid;
    Ustawieniauytkowniika1: TMenuItem;
    procedure Tkaninyinformacje1Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure BDICTLECClick(Sender: TObject);
    procedure BDICTGROClick(Sender: TObject);
    procedure BDICTSUBClick(Sender: TObject);
    procedure BDICTFORClick(Sender: TObject);
    procedure BDICTPERClick(Sender: TObject);
    procedure ConLecturerChange(Sender: TObject);
    procedure ConGroupChange(Sender: TObject);
    procedure conResCat0Change(Sender: TObject);
    procedure ConSubjectChange(Sender: TObject);
    procedure conPeriodChange(Sender: TObject);
    procedure GridDrawCell(Sender: TObject; ACol, ARow: Integer;
      Rect: TRect; State: TGridDrawState);
    procedure BAddClassClick(Sender: TObject);
    procedure DeepRefreshButtonClick(Sender: TObject);
    procedure Cofnij1Click(Sender: TObject);
    procedure Zapisz1Click(Sender: TObject);
    procedure GridMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure TabViewTypeClick(Sender: TObject);
    procedure BDeleteClassClick(Sender: TObject);
    procedure Rodzajerezerwacji1Click(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure LegendClick(Sender: TObject);
    procedure GridKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure BEditClassClick(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure GridSelectCell(Sender: TObject; ACol, ARow: Integer;
      var CanSelect: Boolean);
    procedure Ustawieniaprogramu1Click(Sender: TObject);
    procedure mmprofileObjectNamePlannersClick(Sender: TObject);
    procedure Uprawnieniadoobiektw1Click(Sender: TObject);
    procedure BLoginClick(Sender: TObject);
    procedure Zamknij1Click(Sender: TObject);
    procedure ValidLClick(Sender: TObject);
    procedure ValidGClick(Sender: TObject);
    procedure ValidRClick(Sender: TObject);
    procedure CONLECTURER_valueExit(Sender: TObject);
    procedure CONGROUP_valueExit(Sender: TObject);
    procedure conResCat0_valueExit(Sender: TObject);
    procedure ShowFreeTermsLClick(Sender: TObject);
    procedure CONLECTURER_valueEnter(Sender: TObject);
    procedure CONGROUP_valueEnter(Sender: TObject);
    procedure conResCat0_valueEnter(Sender: TObject);
    procedure rorLClick(Sender: TObject);
    procedure rorGClick(Sender: TObject);
    procedure rorRClick(Sender: TObject);
    procedure ConFormChange(Sender: TObject);
    procedure CONLECTURER_valueKeyUp(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure CONGROUP_valueKeyUp(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure conResCat0_valueKeyUp(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure mmplanLClick(Sender: TObject);
    procedure mmplanGClick(Sender: TObject);
    procedure mmplanRClick(Sender: TObject);
    procedure Czysty1Click(Sender: TObject);
    procedure BViewByWeekClick(Sender: TObject);
    procedure Ustawieniaprogramu2Click(Sender: TObject);
    procedure Kategoriezasobw1Click(Sender: TObject);
    procedure RESOURCESClick(Sender: TObject);
    procedure Pobierzdanezpliku1Click(Sender: TObject);
    procedure Zapiszdanedopliku1Click(Sender: TObject);
    procedure Legenda1Click(Sender: TObject);
    procedure Statystyki1Click(Sender: TObject);
    procedure Penyprzegld1Click(Sender: TObject);
    procedure UtwrzwitrynWWW1Click(Sender: TObject);
    procedure Zalogujponownie1Click(Sender: TObject);
    procedure Dodaj2Click(Sender: TObject);
    procedure Zmie1Click(Sender: TObject);
    procedure Usu2Click(Sender: TObject);
    procedure CONLECTURER_valueDblClick(Sender: TObject);
    procedure CONGROUP_valueDblClick(Sender: TObject);
    procedure conResCat0_valueDblClick(Sender: TObject);
    procedure CONSUBJECT_valueDblClick(Sender: TObject);
    procedure ConForm_VALUEDblClick(Sender: TObject);
    procedure conRoleChange(Sender: TObject);
    procedure conPeriod_VALUEDblClick(Sender: TObject);
    procedure conRole_VALUEDblClick(Sender: TObject);
    procedure MORG_UNITSClick(Sender: TObject);
    procedure FormFormulasClick(Sender: TObject);
    procedure Ustawieniakonfiguracyjne1Click(Sender: TObject);
    procedure mmconsolidationClick(Sender: TObject);
    procedure MMDiagramClick(Sender: TObject);
    procedure DostepneMiejsce1Click(Sender: TObject);
    procedure mmEventLogClick(Sender: TObject);
    procedure OczekujaceZadania1Click(Sender: TObject);
    procedure AutoSaverTimer(Sender: TObject);
    procedure bmoveUpClick(Sender: TObject);
    procedure bmoveDownClick(Sender: TObject);
    procedure bmoveLeftClick(Sender: TObject);
    procedure bSeeAvailableClick(Sender: TObject);
    procedure bmoverightClick(Sender: TObject);
    procedure Zestawywarto1Click(Sender: TObject);
    procedure Listywarto1Click(Sender: TObject);
    procedure Zmiehas1Click(Sender: TObject);
    procedure BAddClassMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure TimerShapesEngineTimer(Sender: TObject);
    procedure bconflictspopupMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure BIMPMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure GridMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure FormShow(Sender: TObject);
    procedure BFullScreenClick(Sender: TObject);
    procedure GridMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure Timer1Timer(Sender: TObject);
    procedure ppDeleteClick(Sender: TObject);
    procedure bdelpopupClick(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure ppchangeSClick(Sender: TObject);
    procedure ppchangeFClick(Sender: TObject);
    procedure N21Click(Sender: TObject);
    procedure N22Click(Sender: TObject);
    procedure N23Click(Sender: TObject);
    procedure cmdattachLecClick(Sender: TObject);
    procedure N19Click(Sender: TObject);
    procedure N110Click(Sender: TObject);
    procedure Wszystkich1Click(Sender: TObject);
    procedure Wybranego1Click(Sender: TObject);
    procedure Wszystkie1Click(Sender: TObject);
    procedure Wybran1Click(Sender: TObject);
    procedure Wszystkir1Click(Sender: TObject);
    procedure Wybrany1Click(Sender: TObject);
    procedure ppChangeOClick(Sender: TObject);
    procedure ppminusSClick(Sender: TObject);
    procedure Kopiowaniegrupowe1Click(Sender: TObject);
    procedure mmpurgeClick(Sender: TObject);
    procedure Atrybuty1Click(Sender: TObject);
    procedure LegendMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure GridKeyUp(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure N100Zdecydowanienieplanujwtymterminie1Click(Sender: TObject);
    procedure N100Zdecydowanieplanujwtymterminie1Click(Sender: TObject);
    procedure N000Terminneutrealny1Click(Sender: TObject);
    procedure N050Raczejnieplanujwtymterminie1Click(Sender: TObject);
    procedure N050Planujwtymterminie1Click(Sender: TObject);
    procedure Zdecydowanienieplanuj1Click(Sender: TObject);
    procedure Nieplanuj1Click(Sender: TObject);
    procedure Lepiejplanuj1Click(Sender: TObject);
    procedure Zdecydowanieplanuj1Click(Sender: TObject);
    procedure FavSelectedClick(Sender: TObject);
    procedure FavOffClick(Sender: TObject);
    procedure FavAllClick(Sender: TObject);
    procedure Przej1Click(Sender: TObject);
    procedure Sprawddostpneaktualizacje1Click(Sender: TObject);
    procedure Wybierz1Click(Sender: TObject);
    procedure Dodaj1Click(Sender: TObject);
    procedure MenuItem5Click(Sender: TObject);
    procedure MenuItem6Click(Sender: TObject);
    procedure MenuItem7Click(Sender: TObject);
    procedure MenuItem8Click(Sender: TObject);
    procedure ppchangeClassClick(Sender: TObject);
    procedure conResCat1Change(Sender: TObject);
    procedure conResCat1_valueDblClick(Sender: TObject);
    procedure conResCat1_valueEnter(Sender: TObject);
    procedure conResCat1_valueExit(Sender: TObject);
    procedure ValidResCat1Click(Sender: TObject);
    procedure conResCat1_valueKeyUp(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure MenuItem9Click(Sender: TObject);
    procedure MenuItem10Click(Sender: TObject);
    procedure rorResCat1Click(Sender: TObject);
    procedure BRescat1Click(Sender: TObject);
    procedure BRescat0Click(Sender: TObject);
    procedure gridFontApply(Sender: TObject; Wnd: HWND);
    procedure Image1Click(Sender: TObject);
    procedure GridMouseWheelDown(Sender: TObject; Shift: TShiftState;
      MousePos: TPoint; var Handled: Boolean);
    procedure GridMouseWheelUp(Sender: TObject; Shift: TShiftState;
      MousePos: TPoint; var Handled: Boolean);
    procedure pRightDockPanelUnDock(Sender: TObject; Client: TControl;
      NewTarget: TWinControl; var Allow: Boolean);
    procedure pRightDockPanelDockDrop(Sender: TObject; Source: TDragDockObject;
      X, Y: Integer);
    procedure pRightDockPanelResize(Sender: TObject);
    procedure Kombinacjezasobw1Click(Sender: TObject);
    procedure Dozwolonekombinacjetypwzasobw1Click(Sender: TObject);
    procedure ColoringChange(Sender: TObject);
    procedure massImportClick(Sender: TObject);
    procedure exportTimetableClick(Sender: TObject);
    procedure mmCopyTimetableClick(Sender: TObject);
    procedure Rejestracaus1Click(Sender: TObject);
    procedure BCopyClick(Sender: TObject);
    procedure BPasteClick(Sender: TObject);
    procedure BCellResetClick(Sender: TObject);
    procedure BCellFontClick(Sender: TObject);
    procedure Osobyfizyczneiprawne1Click(Sender: TObject);
    procedure Partiedokumentw1Click(Sender: TObject);
    procedure Fakturyrachunkip1Click(Sender: TObject);
    procedure Liniedokumentw1Click(Sender: TObject);
    procedure Konfiguracja1Click(Sender: TObject);
    procedure EksportujdoGoogleKalendarz1Click(Sender: TObject);
    procedure Siatkagodzinowa1Click(Sender: TObject);
    procedure BitBtnPERClick(Sender: TObject);
    procedure BitBtnROLEClick(Sender: TObject);
    procedure BitBtnSUBClick(Sender: TObject);
    procedure BitBtnFORMClick(Sender: TObject);
    procedure BClearSxClick(Sender: TObject);
    procedure BClearFClick(Sender: TObject);
    procedure BitBtnCLEARROLEClick(Sender: TObject);
    procedure BSelectCombClick(Sender: TObject);
    procedure Listazajchistoriazmian1Click(Sender: TObject);
    procedure Przedmiotyvswykladowcy1Click(Sender: TObject);
    procedure Przedmiotyvsgrupy1Click(Sender: TObject);
    procedure Przedmiotyvssale1Click(Sender: TObject);
    procedure Wykladowcyvsgrupy1Click(Sender: TObject);
    procedure Wykladowcyvssale1Click(Sender: TObject);
    procedure Grupyvssale1Click(Sender: TObject);
    procedure Kadyprzedmiotwoddzielnejtabeli1Click(Sender: TObject);
    procedure Jednatabeladlawszystkich1Click(Sender: TObject);
    procedure Kadywykadowcawoddzielnejtabeli1Click(Sender: TObject);
    procedure Jednatabeladlawszystkich2Click(Sender: TObject);
    procedure Kadagrupawoddzielnejtabeli1Click(Sender: TObject);
    procedure v1Click(Sender: TObject);
    procedure Kadyzasbwoddzielnejtabeli1Click(Sender: TObject);
    procedure Jednatabeladlawszystkich3Click(Sender: TObject);
    procedure Kadaformawoddzielnejtabeli1Click(Sender: TObject);
    procedure Jednatabeladlawszystkich4Click(Sender: TObject);
    procedure Innatabelaprzestawna1Click(Sender: TObject);
    procedure Wskanikiefektywnoci1Click(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure CONLECTURER_valueClick(Sender: TObject);
    procedure CONGROUP_valueClick(Sender: TObject);
    procedure conResCat0_valueClick(Sender: TObject);
    procedure conResCat1_valueClick(Sender: TObject);
    procedure CONSUBJECT_valueClick(Sender: TObject);
    procedure CONFORM_VALUEClick(Sender: TObject);
    procedure selectlClick(Sender: TObject);
    procedure selectgClick(Sender: TObject);
    procedure selectrClick(Sender: TObject);
    procedure selectResCat1Click(Sender: TObject);
    procedure CONPERIOD_VALUEClick(Sender: TObject);
    procedure CONROLE_VALUEClick(Sender: TObject);
    procedure SearchMenu1Change(Sender: TObject);
    procedure TreeView1Click(Sender: TObject);
    procedure SwitchMenuClick(Sender: TObject);
    procedure Penyekran1Click(Sender: TObject);
    procedure BFastSearchNewClick(Sender: TObject);
    procedure Nowywykadowca1Click(Sender: TObject);
    procedure Nowagrupa1Click(Sender: TObject);
    procedure Nowyprzedmiot1Click(Sender: TObject);
    procedure Nowysemestr1Click(Sender: TObject);
    procedure Nowyzasb1Click(Sender: TObject);
    procedure SpeedButton1Click(Sender: TObject);
    procedure SpeedButton2Click(Sender: TObject);
    procedure SpeedButton3Click(Sender: TObject);
    procedure SpeedButton4Click(Sender: TObject);
    procedure BCloseAppClick(Sender: TObject);
    procedure RefreshAfterOnShowTimer(Sender: TObject);
    procedure Cdesc1Click(Sender: TObject);
    procedure Cdesc2Click(Sender: TObject);
    procedure Cdesc3Click(Sender: TObject);
    procedure Cdesc4Click(Sender: TObject);
    procedure Ddesc1Click(Sender: TObject);
    procedure Ddesc2Click(Sender: TObject);
    procedure Ddesc3Click(Sender: TObject);
    procedure Ddesc4Click(Sender: TObject);
    procedure abelaprzestawna1Click(Sender: TObject);
    procedure Raportowaniezaawansowane1Click(Sender: TObject);
    procedure Utwrzwitrynwww2Click(Sender: TObject);
    procedure EksportujdoGoogleKalendarz2Click(Sender: TObject);
    procedure WskanikiefektywnociwykresyGoogle1Click(Sender: TObject);
    procedure refreshFilterTimer(Sender: TObject);
    procedure Preferowaneterminy1Click(Sender: TObject);
    procedure Lista1Click(Sender: TObject);
    procedure DrawSuppressionSClick(Sender: TObject);
    procedure TabViewTypeChange(Sender: TObject; NewTab: Integer;
      var AllowChange: Boolean);
    procedure LeftPanelMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure LeftPanelClick(Sender: TObject);
    procedure GridClick(Sender: TObject);
    procedure TreeModeChange(Sender: TObject);
    procedure SearchMenu1Click(Sender: TObject);
    procedure SearchMenu1Exit(Sender: TObject);
    procedure TreeModeCleanupClick(Sender: TObject);
    procedure BShowCellLayoutClick(Sender: TObject);
    procedure BShowCellLayoutMouseMove(Sender: TObject; Shift: TShiftState;
      X, Y: Integer);
    procedure BAddClassDblClick(Sender: TObject);
    procedure ppAddOClick(Sender: TObject);
    procedure Przywr1Click(Sender: TObject);
    procedure Odczwybranego1Click(Sender: TObject);
    procedure Przywrckomunikaty1Click(Sender: TObject);
    procedure mmAllowGridDragClick(Sender: TObject);
    procedure recreateDependenciesClick(Sender: TObject);
    procedure USOSIntegracja1Click(Sender: TObject);
    procedure Listaobecno1Click(Sender: TObject);
    procedure Pulpit1Click(Sender: TObject);
    procedure SpeedButton5Click(Sender: TObject);
    procedure BUndoClick(Sender: TObject);
    procedure IntegrationClick(Sender: TObject);
    procedure Listaobecno2Click(Sender: TObject);
    procedure Zmianywrozkadziezaj1Click(Sender: TObject);
    procedure Zmianywrozkadziezaj2Click(Sender: TObject);
    procedure gridRefreshTimer(Sender: TObject);
    procedure RaportZdrowieSystemu1Click(Sender: TObject);
    procedure Znajjdwolnsal1Click(Sender: TObject);
    procedure Zajto1Click(Sender: TObject);
    procedure Zajtoscwyk1Click(Sender: TObject);
    procedure GoToDateClick(Sender: TObject);
    procedure EditPeriodClick(Sender: TObject);
    procedure PrevWeekClick(Sender: TObject);
    procedure NextWeekClick(Sender: TObject);
    procedure WeekUpClick(Sender: TObject);
    procedure WeekDownClick(Sender: TObject);
    procedure WeeksPopupItemClick(Sender: TObject);
    procedure WeekSyncClick(Sender: TObject);
    procedure MenuItem4Click(Sender: TObject);
    procedure MenuItem11Click(Sender: TObject);
    procedure WeeklySchoolPlan1Click(Sender: TObject);
    procedure PPreviewPopup(Sender: TObject);
    procedure CLASSES_ALLOWEDClick(Sender: TObject);
    procedure Wzbogacaniedanych1Click(Sender: TObject);
    procedure Przedskopiowanieskasujistniajcedniwolne1Click(
      Sender: TObject);
    procedure Nieusuwajistniajcedniwolne1Click(Sender: TObject);
    procedure TTNavigatorTimer(Sender: TObject);
    procedure HolidaysQueueTimerTimer(Sender: TObject);
    procedure Wersjonowanie1Click(Sender: TObject);
    procedure showbgroupsClick(Sender: TObject);
    procedure LprofileObjectNameLClick(Sender: TObject);
    procedure LprofileObjectNameGClick(Sender: TObject);
    procedure LprofileObjectNameC1Click(Sender: TObject);
    procedure HeaderGridDrawCell(Sender: TObject; ACol, ARow: Integer;
      Rect: TRect; State: TGridDrawState);
    procedure HeaderGridMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure GridTopLeftChanged(Sender: TObject);
  private
    resizeMode: boolean;
    timerShapes : integer;
    //2026-11: przeci¹ganie zajêæ myszk¹ - ponowne klikniêcie ju¿ zaznaczonej komórki i przeci¹gniêcie
    //przenosi zajêcia zaznaczonego obszaru, na tych samych zasadach co Wytnij/Wklej (modifyClasses clMove).
    //Komunikaty myszy siatki przechwytuje GridWndProc (zwyk³e klikniêcie jest odtwarzane bez zmian)
    OldGridWndProc  : TWndMethod;
    gridDragPending : boolean;     // wciœniêto przycisk na zaznaczonej komórce, czekamy na ruch myszy
    gridDragActive  : boolean;     // przeci¹ganie w toku (przekroczono próg ruchu)
    gridDragDownMsg : Messages.TMessage;    // oryginalny WM_LBUTTONDOWN - odtwarzany, gdy nie by³o przeci¹gania
    gridDragStartPt : TPoint;
    gridDragCol, gridDragRow : integer;  // chwycona komórka
    gridDragRect    : TGridRect;         // przeci¹gany obszar (zaznaczenie w chwili chwycenia)
    //2026-11: "Gdzie mogê przenieœæ zajêcia?" - bSeeAvailable wciœniêty: zasoby i identyfikatory zaznaczonych zajêæ
    //(listy rozdzielone ';'), z których liczona jest zajêtoœæ terminów (tBusyClassesCache._LoadPeriod)
    seeAvailLec, seeAvailGro, seeAvailRom, seeAvailCla : string;
    seeAvailOn    : boolean;             // tryb w³¹czony (przycisk bSeeAvailable "wciœniêty")
    seeAvailBlink : TTimer;              // subtelne mruganie t³a (czerwony / jasnoczerwony)
    seeAvailBlinkRed : boolean;          // mruganie: teraz t³o czerwone (false - jasnoczerwone)
    // glify przycisku bSeeAvailable: oryginalny, z czerwonym i z jasnoczerwonym t³em (tryb w³¹czony)
    seeAvailGlyphNormal, seeAvailGlyphRed, seeAvailGlyphLight : TBitmap;
    //2026-11: Plan2 - item selected in the "Plan studiów" list (Id = '' - none) and drop of an item onto the grid
    plan2Sel  : TSplNodeInfo;
    plan2Drop : boolean;
    //more items selected (Ctrl - add / remove, Shift - a range): their ids; plan2Sel - merged: the groups and the
    //lecturers of all of them (one class for all, e.g. a lecture of more groups), the subject and the form - the same
    plan2SelIds    : TStringList;
    plan2SelAnchor : integer;   // the row of the last click (Shift - the range from it)
    plan2DownMulti : boolean;   // pressed on a row of the selection of more items: kept for a drag, one item - a click
    //"Plan studiów" list (instead of TreeRecentlyused, created in code): filters, list, rows read from the database
    plan2Filter   : TPanel;
    plan2Search   : TEdit;
    plan2Scope    : TComboBox;
    plan2Status   : TComboBox;
    plan2Edit     : TButton;
    plan2Export   : TButton;
    plan2Import   : TButton;
    plan2Run      : TButton;       //2026-11: "Rozplanuj" of the checked items
    plan2Report   : TButton;       //2026-11: quality report of the groups of the list (spl_pkg.quality_report)
    plan2Checked  : TStringList;   //2026-11: ids of the items checked in the column "Rozplanuj"
    plan2PrevW, plan2PrevH : integer;   //2026-11: sizes of the left panel / the list before "Plan studiów" (0 - not changed)
    plan2Sort     : TComboBox;
    plan2List     : TDrawGrid;   // the list (a grid - only visible cells are drawn, scrolls fast)
    plan2View     : TList;       // rows of the list: plan2Rows after the search / status, sorted
    plan2DownRow, plan2DownCol : integer;   // mouse down on the list (drag starts after a move of a few pixels)
    plan2DownPt   : TPoint;
    plan2DragInfo : TSplNodeInfo;           // item dragged onto the grid
    plan2Rows     : TList;
    plan2SortCol  : integer;   // -1: order of the plan (Kolejnoœæ)
    plan2SortDesc : boolean;
    plan2Filling  : boolean;
    plan2SelTimer : TTimer;
    plan2Dirty    : boolean;   // classes (or the plan) may have changed - the list is read again on the next refresh
    plan2LastKey  : string;    // period, view and scope of the list read last
    //used by Copy-Cut-Paste
    GridSelectionLeft : integer;
    GridSelectionRight : integer;
    GridSelectionTop : integer;
    GridSelectionBottom : integer;
    //Used by HighlightSelection
    GridLastSelection : shortString;
    GridLastSelRect   : TGridRect; //2026-11: previous selection - its labels are repainted when the selection changes
    GridSelectionMode   : integer;
    StartUp : boolean;
    dockingPanel  : integer;
    SearchCounter   : Integer;
    NavigatorCnt   : Integer;
    HolidaysQueueCnt   : Integer;
    PeriodHolidaysReadOnly : Boolean;
    gridRefreshCounter   : Integer;
    userLogged : boolean;
    gridPaintFrozen : boolean;
    searchMenuLayout : boolean;  // layoutSearchMenu w trakcie (zmiana tekstu pola wywo³uje OnChange)   // pierwsze uruchomienie: siatka nie jest rysowana, dopóki uk³ad okna nie jest gotowy
    ignoreEvents : boolean;
    activePulpit : integer;
    suppressCounterRefresh : boolean; //2026-07: guards refreshPanels' Podsumowanie godzin (Counter tab) requery during pure navigation, see BuildCalendar
    procedure GridWndProc(var Message: Messages.TMessage);
    procedure freezeGridPaint;
    procedure embedRorButtons;
    procedure roleClearSync;
    procedure layoutSearchMenu;
    procedure compactSearchMenu;
    procedure rotateClick(Sender: TObject);
    procedure unfreezeGridPaint;
    function  seeAvailableCollect(var changed : boolean) : boolean;
    procedure seeAvailableLook;
    procedure seeAvailableHint;
    procedure seeAvailableReload;
    procedure seeAvailableBlinkTick(Sender: TObject);
    function  seeAvailableGlyph(aColor : TColor) : TBitmap;
    //2026-11: Plan2
    procedure plan2TreeModeSync;
    procedure plan2FitPanel;
    function  plan2Active : boolean;
    function  plan2Selected : boolean;
    procedure plan2SelectIds;
    procedure plan2ToggleRows(fromRow, toRow : integer; aAdd : boolean);
    procedure plan2FillTree;
    procedure plan2ShowList;
    function  plan2Key : string;
    procedure plan2CreateControls;
    procedure plan2SelectInfo(info : TSplNodeInfo);
    procedure plan2ListDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect; State: TGridDrawState);
    procedure plan2ListSelectCell(Sender: TObject; ACol, ARow: Integer; var CanSelect: Boolean);
    procedure plan2ListMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure plan2ListMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure plan2ListMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    function  plan2RowInfo(ARow : integer) : TSplNodeInfo;
    procedure plan2Schedule(info : TSplNodeInfo);
    procedure plan2SelTimerTimer(Sender: TObject);
    procedure plan2FilterChange(Sender: TObject);
    procedure plan2ScopeChange(Sender: TObject);
    procedure plan2FilterResize(Sender: TObject);
    procedure plan2EditClick(Sender: TObject);
    procedure plan2ExportClick(Sender: TObject);
    procedure plan2ImportClick(Sender: TObject);
    procedure plan2RunClick(Sender: TObject);
    procedure plan2ListDblClick(Sender: TObject);
    procedure plan2ReportClick(Sender: TObject);
    procedure mmGapSuggestionsClick(Sender: TObject);
    procedure mmTopicsFillClick(Sender: TObject);
    procedure gapSugButtonSync(aTab : integer);
    procedure plan2SortChange(Sender: TObject);
    procedure plan2ApplySort;
    procedure GridPlan2DragOver(Sender, Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean);
    procedure GridPlan2DragDrop(Sender, Source: TObject; X, Y: Integer);
    procedure plan2SelectComb;
    function  gridDragCanStart(X, Y : integer; keys : integer) : boolean;
    procedure gridDragPreview(X, Y : integer);
    procedure gridDragFinish(X, Y : integer);
    procedure gridDragCancel;
    Procedure stop;
    procedure setPeriod;
    Procedure fillPanel(Col, Row: Integer);
    Procedure setVisibles;
    Function  getClassByRowCol(Col, Row: Integer; Var Class_ : TClass_ ) : Integer;
    Function  logon : Boolean;
    procedure refreshPanels;
    procedure setActiveShape( no : integer);
    //procedure UpdateSoftware;
    procedure _selectl (clearList : boolean);
    procedure _selectg (clearList : boolean);
    procedure _selectr (clearList : boolean);
    procedure _selectResCat1 (clearList : boolean);
    procedure onpResCatId1Change;
    procedure onpResCatId0Change;
    procedure GenerateWWW(pgentype : integer);
    procedure commandLineWwwGenerator (inifilename : string);
    procedure commandLineGrouping     (inifilename : string);
    procedure commandLineMatrix     (inifilename : string);
    Procedure addDBItemsItemsToTreeView(aTreeview: TTreeview; aFilter1, aFilter2, aFilter3 : string);
    procedure updateLeftPanel;
    procedure HighLightGrid;
    procedure InvalidateSelectionLabels(const S : TGridRect);
    procedure InvalidateGridArea(ALeft, ARight, ATop, ABottom : integer);
    procedure refreshLegendDelayed;
    procedure refreshLegendTimerTimer(Sender: TObject);
    procedure setCellText(ACol, ARow : integer; const AText : string);
    function  getCellText(ACol, ARow : integer) : string;
    procedure CopyPeriodDays(deleteExisting : boolean);
    procedure setUserOrRoleId;
    Procedure HighLight(Var grid : TDrawGrid; Rect : TRect);
    Procedure DrawCross(Var grid : TDrawGrid; Rect : TRect);
  public
    CanShow            : boolean;
    CanBuildCalendar   : boolean;

    MapLecNames : TMap;
    MapLecColors : TMap;
    MapGroColors : TMap;
    MapRomColors : TMap;
    MapPlanners  : TMap;
    MapPlannerSupervisors : TMap;
    silentMode : boolean;
    AObjectId : integer;
    weekObjectFromColumn : boolean; // AddClassToGrid -> insertClasses: wyk³adowca/grupa/sala nowych zajêæ z kolumny siatki (convertGrid w trybie ConvWeekObjects)
    classForEdition : integer;

    disableFurtherActivities : boolean;
    currSelectedArea : string[50]; //user by procedure set_tmp_selected_dates
    //
    ClassByLecturerCaches : tClassByLecturerCaches;
    ClassByGroupCaches    : tClassByGroupCaches;
    ClassByRoomCaches     : tClassByResCaches;
    ClassByResCat1Caches  : tClassByResCaches;
    ClassBySubjectCaches  : TClassBySubjectCache;
    ReservationsCache     : tReservationsCache;
    BusyClassesCache      : tBusyClassesCache;
    syncWeeks             : TWeekSync; // synchronizacja tygodni: pozosta³e widoczne tygodnie okresu
    periodValueWidth      : integer;   // szerokoœæ CONPERIOD_VALUE z formularza (w uk³adzie tygodnia pole jest wê¿sze)
    //
    trackHistoryInstalled : boolean;
    MouseOverLeftPanel : boolean;
    FAutoSaveCounterDown : integer; // zob. property AutoSaveCounterDown

    PriorText : String;
    PriorCol : Integer;
    PriorRow : Integer;
    CellTextCache : array of array of string; //2026-11: text drawn in each class cell [col][row], used by "Ukryj takie same opisy"
    refreshLegendTimer : TTimer; //2026-11: keyboard selection - refreshLegend after 1 s without keystrokes (created on first use)
    //
    emergencyExit : boolean;
    //
    selectedDateTime : tdatetime;
    //
    gridHiddenRows : array[1..dm.maxHours] of Boolean;
    gridCustomLabels  : tgridCustomLabels;

    PLecturersWithChilds, PGroupsWithChilds, PRoomsWithChilds : TPointers;
    calculateWithChilds : boolean;
    batchConflictCheckDayList, batchConflictCheckHourList : string; //2026-07: whole-batch (day,hour) universe, built once before the insert loop
    batchConfirmedNoConflicts : boolean; //2026-07: true once the batch-wide pre-check proves zero conflicts, letting every class in the batch skip its own conflict lookup

    procedure setHistoryEnabled;
    function  getCurrentObjectId : integer;
    function  getCurrentObjectType : string;
    function gerThisPeriod : string;

    procedure refreshLegend;
    Procedure buildCalendar(triggeredObject : String);
    procedure buildMenu;
    function  getUserOrRoleID : string;
    function  createWeeks(periodId : string) : string;
    procedure switchSemesterWeek(aCol : integer; firstWeekIfNoDate : boolean);
    function  weekParentPeriodId : string;
    function  visibleWeekId(parentId, numCondition : string; descending : boolean) : string;
    function  weekVisibilityPattern(periodId : string) : string;
    procedure selectPeriod(periodId : string);
    procedure applyPeriodRole;
    procedure layoutPeriodButtons;
    function  weekSyncActive : boolean;
    function  weekSyncDays(day, hour : integer) : TDayList;
    function  weekSyncSiblings(const aClass : TClass_) : TClassArray;
    function  weekSyncCounterparts(const aClass : TClass_) : TClassArray;
    function  weekSyncBatchBegin : boolean;
    procedure weekSyncBatchEnd(autoSaverWasEnabled : boolean);
    procedure askWeekSyncOnceADay;
    procedure goToNeighbourWeek(forward : boolean);

    procedure insertClasses;
    procedure invertReservations;
    procedure SetRatio ( pratio : integer);
    procedure set_tmp_selected_dates(const withSyncWeeks : boolean = false);
    procedure RunMassImport(whatObject : Integer; const closeAfterImport : boolean = false);


    //Operacje grupowe
      //funkcje generyczne
    function  modifyClass   (classId : string; //provide either classId OR col, row.
                             col, row, deltaX, deltaY : integer;
                             operation : integer;
                             keyValues : string;                     // applies to clAttach* only (2026-12: was shortString - long lists cut)
                             keyValueDsp : shortString;
                             var succesFlag : boolean;              // succesFlag = false means modification was not allowed, but go on
                             const exitIfAnyExists : boolean = true // applies to clAttach* only
                             ) : boolean;                           // result = false means error
    procedure modifyClasses ( deltaX, deltaY : integer;  // applies to clMove, clCopy, clPaste
                              operation : integer;
                              keyValue : string;  // 2026-12: was shortString - a list of many ids was cut at 255 characters
                              keyValueDsp : shortString;
                              const exitIfAnyExists : boolean = true  );
      //funkcje szczegolowe ( korzystaja z funkcji generycznych )
    procedure copyArea;
    procedure cutArea;
    procedure pasteArea;
    procedure clearSelection;
    procedure deleteLecFromSelection (unplugAll : boolean);
    procedure deleteGroFromSelection (unplugAll : boolean);
    procedure deleteResFromSelection (unplugAll : boolean);
    procedure deleteOwnerFromSelection (unplugAll : boolean);
    procedure attachLec (exitIfAnyExists : boolean);
    procedure attachGro (exitIfAnyExists : boolean);
    procedure attachRes (exitIfAnyExists : boolean);
    procedure attachOwner;
    procedure changeSub;
    procedure changeFor;
    procedure changeOwner;
    procedure changeCColor;
    procedure changeDesc(i : integer);
    procedure deleteSubFromSelection;
    procedure deleteDescFromSelection(i : integer);
    procedure showAvailableTerms;
    procedure ShowSubjectCellNavigation;
    procedure setupFillButton;
    procedure showClasses(ignoreLgr, selectedDatesOnly, hideEdit : boolean);
    function getWhereFastFilter(filter, tableName : string) : string;
    Procedure refreshRecentlyUsed(aFilter : string);
    procedure UpsertRecentlyUsed(presId : String; presType : String);
    procedure AddClassToGrid(firstResourceFlag : boolean);
    procedure OpenFGrouping(resourceType : String; resourceId : String);
    procedure propagateDependencyChanges(parentId : String; res_type : String );
    Procedure refreshGrid;
    Procedure refreshGridAndLegend;
    function LecToNames (lec_ids : string) : string;
    //--
    procedure LoadPulpit;
    procedure SavePulpit;
    procedure ResetPulpit;
    procedure SetActivePulpit(pulpitIndex : integer; resetPulpitFlag : boolean);
    procedure deepRefreshDelayed;
    procedure deepRefreshImmediate( reason : String);
    procedure changePassword(WindowLabel : String );
    procedure wlog(messageText : string);
    procedure setSessionAppVersion;
    procedure logSession(operation : string);
    procedure autoExpandSelection;
    procedure RefreshNavigatorImmediate;
    function callExternalURL( objType: String ) : boolean;
    procedure SetAutoSaveCounterDown(Value : integer);
    // licznik do automatycznego zapisu (AutoSaverTimer); > 0 = s¹ niezapisane zmiany - wtedy widoczny przycisk Cofnij
    property AutoSaveCounterDown : integer read FAutoSaveCounterDown write SetAutoSaveCounterDown;
  end;

var
  FMain: TFMain;
  // passing parameters via procedure worked sometimes badly !
  dummyTS : TTimeStamp;
  dummyHour : Integer;
  // '+' = show week, '-' = hide week; loaded from PERIODS.ATTRIBS_13 in conPeriodChange (see OmitWeeks in UUtilities.pas)
  week_visibility : String;

var
    TS : TTimeStamp;
    Zajecia : Integer;
    HOURS_PER_DAY         : integer;

implementation

{$R *.DFM}

Uses AutoCreate, UFDetails, UFWarning,
  UFShowConflicts, UFLegend, UFGrouping, UFSettings, UFPlannerPermissions,
  UFWWWGenerator, UFWeeklySchoolPlan, UFExp, UFImp, UFLookupWindow,
  UFProgramSettings, UFChangePassword, UFToolWindow,
  UFCopyClasses, UFPurgeData, UFprogressBar, UFTTCheckResults,
  UFTTCombinations, UFMassImport, UFExportTimetable, UFCopyMethod, UFAbolitionTime, inifiles, UFMatrix,
  UFDatesSelector, UFActionTree,
  UFCellLayout, UFListOrganizer, UFSUSOS, UFPulpitSelector, UFIntegration, UWebServices,
  UProgress, UFSelectDate, UUtilities, UFFloatingMessage, USubTopics, UFDataEnrichment,
  FVersions, StrUtils, UFCustomConnectionString, UFDBSpace, UFWaitingTasks, UFBrowseEVENTLOG,
  UFBrowseSPL_ITEMS, CommCtrl;

procedure IdsToPointers(const ids : string; var P : TPointers; const what : string = '');
var t, n : integer;
begin
  For t := 1 To maxInClass Do P[t] := 0;
  n := WordCount(ids, [';']);
  If n > maxInClass Then Begin
    If what <> '' Then
      raise Exception.Create('Zbyt wiele obiektów w jednym zajêciu: '+what+' - '+IntToStr(n)+'. Maksymalnie '+IntToStr(maxInClass)+'.');
    n := maxInClass;
  End;
  For t := 1 To n Do P[t] := StrToInt(Trim(ExtractWord(t, ids, [';'])));
end;

var dummy : string;
const LastValidatedPeriodId : string = '###invalid###'; // typed constant = writable global, cache for the PERIODS existence check in BuildCalendar


{ -------------------------------------------------------------------------------------------------------------------------------------------- }


Procedure tBusyClassesCache.Init;
Var t: Integer;
Begin
  MaxHours := aMaxHours;
  SetLength(global, aCount);       // inicjuje dlugosc tabeli dynamicznej ...
  SetLength(ratio, aCount);       // inicjuje dlugosc tabeli dynamicznej ...
  for t := 0 to aCount -1 do begin  // ... i to samo dla kazdej tabeli zagniezdzonej
    setLength(global[t], MaxHours+1);
    setLength(ratio[t], MaxHours+1);
  end;

  FirstDay := aFirstDay;
  Count    := aCount;

 {For t := 0 To Count-1 Do
  For t2 := 1 To MaxHours Do
    Data[t][t2].Valid := False;  }
 Valid := False;
End;

// 2026-12: the tab and the layout of the grid - in the week with objects in columns the data are kept per column
function tBusyClassesCache.modeKey : string;
begin
  result := IntToStr(FMain.TabViewType.TabIndex) + ':' + IntToStr(convertGrid.convertMode);
end;

// objId - the object of the column (week + objects in columns), -1 = the whole grid
procedure tBusyClassesCache.IsBusy(TS : TTimeStamp; Zajecia: Integer; var out_isbusy : boolean; var out_busyCnt : integer; var out_ratio : integer; var out_claIds : string; var out_bgroups : string; const objId : integer = -1);
Var t1 : Integer;
    lns, line, ids, objSet, id : string;
    p, q, k : integer;
    match : boolean;
Begin
 If (Not Valid) or (loadedMode <> modeKey) then
   _LoadPeriod( StrToInt(NVL(FMain.conPeriod.text,'-1')));

try
 t1 := TS.Date - FirstDay;
 out_ratio   := ratio[t1][Zajecia].ratio;
 if not perObj then begin
   out_isbusy  := global[t1][Zajecia].isBusy;
   out_busyCnt := global[t1][Zajecia].busyCnt;
   out_claIds  := global[t1][Zajecia].claids;
   out_bgroups := global[t1][Zajecia].bgroups;
   exit;
 end;
 // perObj: the classes of this column - the object itself, the objects excluded with it, or busy for all columns
 out_isbusy := false; out_busyCnt := 0; out_claIds := ''; out_bgroups := '';
 lns := global[t1][Zajecia].lines;
 if lns = '' then exit;
 objSet := '';
 if objId <> -1 then begin
   k := objSets.IndexOfName(IntToStr(objId));
   if k >= 0 then objSet := objSets.ValueFromIndex[k] else objSet := ';' + IntToStr(objId) + ';';
 end;
 while lns <> '' do begin
   p := Pos(#13#10, lns);
   if p = 0 then begin line := lns; lns := ''; end
            else begin line := Copy(lns, 1, p - 1); Delete(lns, 1, p + 1); end;
   // <ids>#1<flag>#1<groups>#1<text>
   p := Pos(#1, line); if p = 0 then continue;
   ids := Copy(line, 1, p - 1); Delete(line, 1, p);
   p := Pos(#1, line); if p = 0 then continue;
   match := (objId = -1) or (Copy(line, 1, p - 1) = 'C');
   Delete(line, 1, p);
   if not match then begin
     ids := ids + ';';
     q := Pos(';', ids);
     while (q > 0) and (not match) do begin
       id := Trim(Copy(ids, 1, q - 1));
       Delete(ids, 1, q);
       if (id <> '') and (Pos(';' + id + ';', objSet) > 0) then match := true;
       q := Pos(';', ids);
     end;
   end;
   if not match then continue;
   p := Pos(#1, line); if p = 0 then continue;
   inc(out_busyCnt);
   out_bgroups := merge(out_bgroups, Copy(line, 1, p - 1), ', ');
   out_claIds  := merge(out_claIds, Copy(line, p + 1, MaxInt), cr);
 end;
 out_isbusy := out_busyCnt > 0;
except end;
End;


procedure tBusyClassesCache._LoadPeriod(PER_ID: Integer);
Var t : Integer;
    DateFrom, DateTo : String;
    X, Y : Integer;
    LecCond, GroCond, RomCond, ResCat1Cond : String;
    NotLec, NotGro, NotRom : String;
    comment1, comment2 : String;
    ids : string;
    SQLstmt : string;
    firstDay : integer;
    periodClause : string;
    lcnt, gcnt, rcnt, r2cnt : integer;
    havingLec  : string;
    havingGro  : string;
    havingRom  : string;
    havingRom2 : string;

    rid, excludedResources : String;
    // 2026-11: "Gdzie mogê przenieœæ zajêcia?" - zasoby zaznaczonych zajêæ (zajêty, gdy zajêty którykolwiek)
    AvLecCond, AvGroCond, AvRomCond, AvNotCla : String;
    // 2026-11: Plan2 - lecturer and group of the study plan item selected in the list "Plan studiów" (source "Plan")
    SplLecCond, SplGroCond : String;
    weekSyncOn : boolean; // synchronizacja tygodni: zajêtoœæ tak¿e w pozosta³ych widocznych tygodniach
    busyClause : string;  // dni, w których szukamy zajêtoœci (periodClause albo wszystkie synchronizowane tygodnie)
    // 2026-11: pola wyniku i nazwy z ustawieñ odczytane raz przed pêtl¹ (zamiast FieldByName / TEdit.Text w ka¿dym wierszu)
    fDay, fHour, fCnt, fCntL, fCntG, fCntR, fCntR2, fCntP, fSubName, fForName, fLecturers, fGroups, fRooms : TField;
    nameLs, nameGs : string;
    // 2026-11: opisy zajêtoœci sklejane w bazie (jeden wiersz na komórkê); aggregated=false - dotychczasowe zapytanie
    aggregated : boolean;
    aggSQL     : string;
    fTxt, fBgroups : TField;
    // 2026-12: busy per column (perObj)
    objList, lineTxt : string;
    otherCnt : integer;
    anyL, anyG, anyR, anyR2 : boolean;

  // zapytanie SQLstmt zgrupowane po komórce (dzieñ, godzina): teksty jak w pêtli poni¿ej (claIds), sklejone CR
  // w tej samej kolejnoœci, w jakiej dotychczasowe zapytanie zwraca wiersze (rownum rn) - od pierwszego opisu zale¿y
  // kolor kropki zajêtoœci (GetColor w GridDrawCell),
  // grupy sklejone ', ' (bgroups), suma cnt. Komórki, których teksty nie zmieszcz¹ siê w 4000 bajtach LISTAGG,
  // przychodz¹ jak dot¹d - po jednym wierszu na zajêcie (pêtla i tak dokleja kolejne wiersze do komórki).
  function busyAggregatedSQL : string;
  var qLs, qGs : string;
  begin
    qLs := StringReplace(nameLs, '''', '''''', [rfReplaceAll]);
    qGs := StringReplace(nameGs, '''', '''''', [rfReplaceAll]);
    result :=
      'with b as (select q.*, rownum rn from ('+cr+SQLstmt+cr+') q),'+cr+
      'r as (select b.*, '+
           // 2026-12 perObj: <ids>#1<C>#1<groups>#1 before the text (see global.lines)
           iif(perObj, perObjCol+'||chr(1)||case when '+perObjOther+'>0 then ''C'' end||chr(1)||calc_groups||chr(1)||', '')+
           '''[''||case when cntL>0 then ''W'' end||case when cntG>0 then ''G'' end||case when cntR>0 then ''S'' end||case when cntR2>0 then ''Z'' end||case when cntP>0 then ''P'' end||''] ''||case when cntP>0 then ''Plan: '' end||'+
           iif(weekSyncOn, 'to_char(day,''yyyy-mm-dd'')||'' ''||', '')+ // synchronizacja tygodni: w którym dniu
           'sub_name||'' ''||'' (''||for_name||'' ''||'')    ''||'''+qLs+':''||calc_lecturers||'' ''||''    ''||'''+qGs+':''||calc_groups||'' ''||''    Zasoby:''||calc_rooms txt'+cr+
      '        from b),'+cr+
      's as (select r.*, sum(lengthb(txt)+2) over (partition by day, hour) tl, sum(nvl(lengthb(calc_groups),0)+2) over (partition by day, hour) gl from r)'+cr+
      'select day, hour, min(rn) rn, sum(cnt) cnt, listagg(txt, chr(13)||chr(10)) within group (order by rn) txt, listagg(calc_groups, '', '') within group (order by rn) bgroups'+cr+
      '  from s where tl <= 3900 and gl <= 3900 group by day, hour'+cr+
      'union all'+cr+
      'select day, hour, rn, cnt, txt, calc_groups bgroups from s where tl > 3900 or gl > 3900'+cr+
      'order by rn';
  end;

Var L1, L2 : Integer;
begin
  If (PER_ID = 0) Or (PER_ID = -1) Then SError('(PER_ID = 0) Or (PER_ID = -1)');

  With DModule Do Begin
   Dmodule.SingleValue(CustomdateRange('SELECT TO_CHAR(DATE_FROM,''YYYY/MM/DD''),TO_CHAR(DATE_TO,''YYYY/MM/DD''), date_to-date_from, DATE_FROM, HOURS_PER_DAY FROM PERIODS WHERE ID='+IntToStr(PER_ID)));
   DateFrom := 'TO_DATE('''+QWork.Fields[0].AsString+''',''YYYY/MM/DD'')';
   DateTo   := 'TO_DATE('''+QWork.Fields[1].AsString+''',''YYYY/MM/DD'')';
   Count    :=  QWork.Fields[2].AsInteger+1;
   //SError(  IntToStr(PER_ID) +'#'+ QWork.Fields[2].AsString ) ;
   firstDay := DateTimeToTimeStamp(QWork.Fields[3].AsDateTime).Date;
   periodClause := format('DAY BETWEEN %s AND %s', [DateFrom, DateTo]);

   Init(firstDay, Count, QWork.FieldByName('HOURS_PER_DAY').AsInteger);

   FirstDay := DateTimeToTimeStamp(QWork.Fields[3].AsDateTime).Date;

   // synchronizacja tygodni: zajêtoœæ z pozosta³ych tygodni pokazywana w tym samym dniu tygodnia bie¿¹cego tygodnia
   weekSyncOn := FMain.weekSyncActive;
   if weekSyncOn then busyClause := FMain.syncWeeks.allWeeksClause(FMain.conPeriod.Text, 'DAY')
                 else busyClause := periodClause;

   For L1 := 0 To Count -1 Do Begin
     For L2 := 1 To MaxHours Do Begin
       global[L1][L2].isBusy := False;
       global[L1][L2].busyCnt:= 0;
       ratio[L1][L2].ratio   := 0;
       ratio[L1][L2].hints   := '';
       global[L1][L2].claIds := '';
       global[L1][L2].bgroups := '';
       global[L1][L2].lines := '';
      End;
   End;
  //0 wolny termin dla wszystkich     => dopelnienie:  zajety dla ktoregokolwiek = zajety w1 or zajety w2 or ...
  //1 wolny termin dla któregokolwiek => dopelnienie: zajety termin dla wszystkich= zajety w1 and  zajety w2 and ...
  with FMain Do Begin

    lcnt := WordCount(FMain.ConLecturer.Text,[';']);
    gcnt := WordCount(FMain.ConGroup.Text,[';']);
    rcnt := WordCount(FMain.conResCat0.Text,[';']);
    r2cnt:= WordCount(FMain.CONResCat1.Text,[';']);

           //todo:
          // gui for table: check conflickts on insert
          // checl conflict on class insert
          // checl conflict on class insert - mass update
          // pokaz dostepne dla pierwszego
          // doc


    LecCond := '';
    If (not ShowFreeTermsL.Checked) or (lcnt = 0) Then {}
    else begin
      for t := 1 To lcnt Do begin
        rid := ExtractWord(t,FMain.ConLecturer.Text,[';']);
        LecCond:= Merge(LecCond, 'lec_id='+ExtractWord(t,FMain.ConLecturer.Text,[';']), ' OR ');
      end;
      excludedResources := getExcludedResources(FMain.ConLecturer.Text,'lec_id');
      if (excludedResources<>'') then LecCond:= Merge(LecCond, excludedResources, ' OR ');
    end;

    GroCond := '';
    If (not ShowFreeTermsG.Checked) or (gcnt = 0) Then {}
    else begin
      for t := 1 To gcnt Do begin
          rid := ExtractWord(t,FMain.ConGroup.Text,[';']);
          GroCond:= Merge(GroCond, 'gro_id='+rid, ' OR ');
        end;
      excludedResources := getExcludedResources(FMain.ConGroup.Text,'gro_id');
      if (excludedResources<>'') then GroCond:= Merge(GroCond, excludedResources, ' OR ');
    end;


    RomCond := '';
    If (not ShowFreeTermsR.Checked) or (rcnt = 0) Then {}
    else begin
      for t := 1 To rcnt Do begin
        rid := ExtractWord(t,FMain.conResCat0.Text,[';']);
        RomCond:= Merge(RomCond, 'rom_id='+ExtractWord(t,FMain.conResCat0.Text,[';']), ' OR ');
      end;
      excludedResources := getExcludedResources(FMain.conResCat0.Text,'rom_id');
      if (excludedResources<>'') then RomCond:= Merge(RomCond, excludedResources, ' OR ');
    end;

    ResCat1Cond := '';
    If (not ShowFreeTermsResCat1.Checked) or (r2cnt = 0) Then {}
    else begin
      for t := 1 To r2cnt Do begin
        rid := ExtractWord(t,FMain.ConResCat1.Text,[';']);
        ResCat1Cond:= Merge(ResCat1Cond, 'rom_id='+ExtractWord(t,FMain.ConResCat1.Text,[';']), ' OR ');
      end;
      excludedResources := getExcludedResources(FMain.ConResCat1.Text,'rom_id');
      if (excludedResources<>'') then ResCat1Cond:= Merge(ResCat1Cond, excludedResources, ' OR ');
    end;

  End;

  // 2026-12: week + objects in columns, "poka¿ wolne terminy" of the objects of the tab (2+ objects): every column
  // shows only its own busy terms. The query below stays one for the whole period (the same cost) - every class gets
  // the ids of the objects of the tab and a flag "busy for all columns" (lecturer / room of the other check boxes);
  // IsBusy selects per column. Not with "Gdzie mogê przenieœæ" / Plan studiów (their busy terms are common).
  perObj := false; perObjCol := ''; perObjOther := ''; objList := '';
  if (convertGrid.convertMode = ConvWeekObjects) and (not FMain.seeAvailOn) and (not FMain.plan2Selected) then
    case FMain.TabViewType.TabIndex of
      0: if (LecCond <> '') and (lcnt > 1) then begin perObjCol := 'calc_lec_ids'; perObjOther := '(cntG+cntR+cntR2)'; objList := FMain.ConLecturer.Text; end;
      1: if (GroCond <> '') and (gcnt > 1) then begin perObjCol := 'calc_gro_ids'; perObjOther := '(cntL+cntR+cntR2)'; objList := FMain.ConGroup.Text;    end;
      2: if (RomCond <> '') and (rcnt > 1) then begin perObjCol := 'calc_rom_ids'; perObjOther := '(cntL+cntG+cntR2)'; objList := FMain.conResCat0.Text;  end;
      3: if (ResCat1Cond <> '') and (r2cnt > 1) then begin perObjCol := 'calc_rom_ids'; perObjOther := '(cntL+cntG+cntR)'; objList := FMain.ConResCat1.Text; end;
    end;
  perObj := perObjCol <> '';
  if objSets = nil then objSets := TStringList.Create;
  objSets.Clear;
  if perObj then begin
    for t := 1 to WordCount(objList, [';']) do begin
      rid := Trim(ExtractWord(t, objList, [';']));
      if rid <> '' then objSets.Add(rid + '=;' + rid + ';');
    end;
    // the excluded objects of every column (as planner_utils.get_excluded_res_ids) - one query for all columns
    try
      openSQL('select res_id, res_id_excluded from exclusions'+
              ' where trunc(sysdate) between nvl(date_from, trunc(sysdate)) and nvl(date_to, trunc(sysdate))'+
              '   and res_id in ('+replace(objList, ';', ',')+')');
      while not QWork.Eof do begin
        t := objSets.IndexOfName(QWork.Fields[0].AsString);
        if t >= 0 then objSets.ValueFromIndex[t] := objSets.ValueFromIndex[t] + QWork.Fields[1].AsString + ';';
        QWork.Next;
      end;
      QWork.Close;
    except
      // no exclusions installed - only the objects themselves
    end;
  end;
  // "wolny dla któregokolwiek / N z" makes no sense for one object of a column - not for the objects of the tab
  anyL  := (FMain.ShowAllAnyL.ItemIndex > 0)       and not (perObj and (FMain.TabViewType.TabIndex = 0));
  anyG  := (FMain.ShowAllAnyG.ItemIndex > 0)       and not (perObj and (FMain.TabViewType.TabIndex = 1));
  anyR  := (FMain.ShowAllAnyResCat0.ItemIndex > 0) and not (perObj and (FMain.TabViewType.TabIndex = 2));
  anyR2 := (FMain.ShowAllAnyResCat1.ItemIndex > 0) and not (perObj and (FMain.TabViewType.TabIndex = 3));

  // "Gdzie mogê przenieœæ zajêcia?" (bSeeAvailable wciœniêty): wyk³adowcy, grupy i zasoby wszystkich zaznaczonych
  // zajêæ (z zale¿noœciami, jak przy "poka¿ wolne terminy"); same przenoszone zajêcia nie s¹ zajêtoœci¹
  AvLecCond := ''; AvGroCond := ''; AvRomCond := ''; AvNotCla := '';
  if FMain.seeAvailOn then begin
    if FMain.seeAvailLec <> '' then begin
      AvLecCond := 'lec_id in ('+replace(FMain.seeAvailLec,';',',')+')';
      excludedResources := getExcludedResources(FMain.seeAvailLec,'lec_id');
      if (excludedResources<>'') then AvLecCond := Merge(AvLecCond, excludedResources, ' OR ');
    end;
    if FMain.seeAvailGro <> '' then begin
      AvGroCond := 'gro_id in ('+replace(FMain.seeAvailGro,';',',')+')';
      excludedResources := getExcludedResources(FMain.seeAvailGro,'gro_id');
      if (excludedResources<>'') then AvGroCond := Merge(AvGroCond, excludedResources, ' OR ');
    end;
    if FMain.seeAvailRom <> '' then begin
      AvRomCond := 'rom_id in ('+replace(FMain.seeAvailRom,';',',')+')';
      excludedResources := getExcludedResources(FMain.seeAvailRom,'rom_id');
      if (excludedResources<>'') then AvRomCond := Merge(AvRomCond, excludedResources, ' OR ');
    end;
    // po 900 identyfikatorów w jednym "not in" (ORA-01795: najwy¿ej 1000 wyra¿eñ na liœcie)
    rid := '';
    for t := 1 to WordCount(FMain.seeAvailCla, [';']) do begin
      rid := Merge(rid, ExtractWord(t, FMain.seeAvailCla, [';']), ',');
      if (t mod 900 = 0) or (t = WordCount(FMain.seeAvailCla, [';'])) then begin
        AvNotCla := AvNotCla + ' and classes.id not in ('+rid+')';
        rid := '';
      end;
    end;
  end;

  SplLecCond := ''; SplGroCond := '';
  if FMain.plan2Selected then begin
    //more items selected - all their lecturers / groups
    for t := 1 to WordCount(FMain.plan2Sel.LecId, [';']) do begin
      rid := ExtractWord(t, FMain.plan2Sel.LecId, [';']);
      SplLecCond := Merge(SplLecCond, 'lec_id = '+rid, ' OR ');
      excludedResources := getExcludedResources(rid,'lec_id');
      if (excludedResources<>'') then SplLecCond := Merge(SplLecCond, excludedResources, ' OR ');
    end;
    for t := 1 to WordCount(FMain.plan2Sel.GroId, [';']) do begin
      rid := ExtractWord(t, FMain.plan2Sel.GroId, [';']);
      SplGroCond := Merge(SplGroCond, 'gro_id = '+rid, ' OR ');
      excludedResources := getExcludedResources(rid,'gro_id');
      if (excludedResources<>'') then SplGroCond := Merge(SplGroCond, excludedResources, ' OR ');
    end;
  end;

   NotLec    := '';
   NotGro    := '';
   NotRom    := '';
  if FMain.RespectCompletions.Checked then begin
   comment1 := '--';
   comment2 := '--';
   for t := 1 To lcnt Do
     NotLec:= Merge(NotLec, 'lec_id<>'+ExtractWord(t,FMain.ConLecturer.Text,[';']), ' and ');
   for t := 1 To gcnt Do
     NotGro:= Merge(NotGro, 'gro_id<>'+ExtractWord(t,FMain.ConGroup.Text,[';']), ' and ');
   for t := 1 To rcnt Do
     NotRom:= Merge(NotRom, 'rom_id<>'+ExtractWord(t,FMain.conResCat0.Text,[';']), ' and ');
   for t := 1 To r2cnt Do
     NotRom:= Merge(NotRom, 'rom_id<>'+ExtractWord(t,FMain.CONResCat1.Text,[';']) , ' and ');
  end else begin
   comment1  := '/*';
   comment2  := '*/';
   //variables have no meaning, statement will be commented
  end;

  havingLec  := '='+intToStr(lcnt);
  havingGro  := '='+intToStr(gcnt);
  havingRom  := '='+intToStr(rcnt);
  havingRom2 := '='+intToStr(r2cnt);

  if FMain.ShowAllAnyL.ItemIndex=2 then  havingLec := ' in ('+Copy(FMain.ShowAllAnyL.Items[2],10,20)+')';
  if FMain.ShowAllAnyG.ItemIndex=2 then  havingGro := ' in ('+Copy(FMain.ShowAllAnyG.Items[2],10,20)+')';
  if FMain.ShowAllAnyResCat0.ItemIndex=2 then  havingRom := ' in ('+Copy(FMain.ShowAllAnyResCat0.Items[2],10,20)+')';
  if FMain.ShowAllAnyResCat1.ItemIndex=2 then  havingRom2 := ' in ('+Copy(FMain.ShowAllAnyResCat1.Items[2],10,20)+')';

  SQLstmt :=
   'select classes.id, calc_lecturers, calc_groups, calc_rooms, sub.name sub_name, form.name for_name, day, hour, count(1) cnt'+cr+
   iif(perObj, ', classes.'+perObjCol, '')+cr+ // 2026-12: the objects of the class (perObj - busy per column)
   iif(Merge(LecCond,AvLecCond,' OR ')='',',0 cntL'    ,',(select count(1) from lec_cla where cla_id=classes.id and no_conflict_flag is null and '+busyClause+' and ('+Merge(LecCond,AvLecCond,' OR ')+')) cntL')+cr+
   iif(Merge(GroCond,AvGroCond,' OR ')='',',0 cntG'    ,',(select count(1) from gro_cla where cla_id=classes.id and no_conflict_flag is null and '+busyClause+' and ('+Merge(GroCond,AvGroCond,' OR ')+')) cntG')+cr+
   iif(Merge(RomCond,AvRomCond,' OR ')='',',0 cntR'    ,',(select count(1) from rom_cla where cla_id=classes.id and no_conflict_flag is null and '+busyClause+' and ('+Merge(RomCond,AvRomCond,' OR ')+'))  cntR')+cr+
   iif(ResCat1Cond='',',0 cntR2',',(select count(1) from rom_cla where cla_id=classes.id and no_conflict_flag is null and '+busyClause+' and ('+ResCat1Cond+')) cntR2')+cr+
   iif(SplLecCond+SplGroCond='',',0 cntP',
       ',(select count(1) from lec_cla where cla_id=classes.id and no_conflict_flag is null and '+busyClause+' and ('+NVL(SplLecCond,'1=0')+'))'+
       '+(select count(1) from gro_cla where cla_id=classes.id and no_conflict_flag is null and '+busyClause+' and ('+NVL(SplGroCond,'1=0')+')) cntP')+cr+
   'from   classes, subjects sub, forms form'+cr+
   'where sub_id=sub.id(+) and for_id=form.id(+)'+AvNotCla+' and classes.id in'+cr+
   '('+cr+
   'select -1 from dual'+cr+
   iif(LecCond='',''    ,'union select cla_id from lec_cla where no_conflict_flag is null and '+busyClause+' and ('+LecCond+')'+cr)+
      iif((LecCond<>'') and anyL,'and (day, hour) in (select day, hour from lec_cla where no_conflict_flag is null and '+busyClause+' and ('+LecCond+') group by day, hour having count(1)'+ havingLec  +')'+cr,'')+
   iif(GroCond='',''    ,'union select cla_id from gro_cla where no_conflict_flag is null and '+busyClause+' and ('+GroCond+')'+cr)+
      iif((GroCond<>'') and anyG,'and (day, hour) in (select day, hour from gro_cla where no_conflict_flag is null and '+busyClause+' and ('+GroCond+') group by day, hour having count(1)'+ havingGro  +')'+cr,'')+
   iif(RomCond='',''    ,'union select cla_id from rom_cla where no_conflict_flag is null and '+busyClause+' and ('+RomCond+')'+cr)+
      iif((RomCond<>'') and anyR,'and (day, hour) in (select day, hour from rom_cla where no_conflict_flag is null and '+busyClause+' and ('+RomCond+') group by day, hour having count(1)'+ havingRom  +')'+cr,'')+
   iif(ResCat1Cond='','','union select cla_id from rom_cla where no_conflict_flag is null and '+busyClause+' and ('+ResCat1Cond+')'+cr)+
      iif((ResCat1Cond<>'') and anyR2,'and (day, hour) in (select day, hour from rom_cla where no_conflict_flag is null and '+busyClause+' and ('+ResCat1Cond+') group by day, hour having count(1)'+ HavingRom2  +')'+cr,'')+
   // "Gdzie mogê przenieœæ zajêcia?": termin zajêty, gdy zajêty jest którykolwiek zasób zaznaczonych zajêæ
   iif(AvLecCond='','','union select cla_id from lec_cla where no_conflict_flag is null and '+busyClause+' and ('+AvLecCond+')'+cr)+
   iif(AvGroCond='','','union select cla_id from gro_cla where no_conflict_flag is null and '+busyClause+' and ('+AvGroCond+')'+cr)+
   iif(AvRomCond='','','union select cla_id from rom_cla where no_conflict_flag is null and '+busyClause+' and ('+AvRomCond+')'+cr)+
   // Plan studiów: termin zajêty przez wyk³adowcê lub grupê wybranej pozycji planu
   iif(SplLecCond='','','union select cla_id from lec_cla where no_conflict_flag is null and '+busyClause+' and ('+SplLecCond+')'+cr)+
   iif(SplGroCond='','','union select cla_id from gro_cla where no_conflict_flag is null and '+busyClause+' and ('+SplGroCond+')'+cr)+
   ')'+cr+
   // i nie jest uzupe³nieniem
   comment1+cr+
   'and classes.id in'+cr+
   '('+cr+
   'select id from classes where '+busyClause+' and (sub_id<>'+NVL(FMain.ConSubject.Text,'-1')+' or for_id<>'+NVL(FMain.ConForm.Text,'-1')+' or owner<>'''+dm.UserName+''')'+cr+
   iif(NotLec='','','union select cla_id from lec_cla where no_conflict_flag is null and '+busyClause+' and '+NotLec+cr)+
   iif(NotGro='','','union select cla_id from gro_cla where no_conflict_flag is null and '+busyClause+' and '+NotGro+cr)+
   iif(NotRom='','','union select cla_id from rom_cla where no_conflict_flag is null and '+busyClause+' and '+NotRom+cr)+
   ')'+cr+
   comment2+cr
   +' group by classes.id, calc_lecturers, calc_groups, calc_rooms, sub.name, form.name, day, hour'+iif(perObj, ', classes.'+perObjCol, '');

   //copyToClipboard(SQLstmt);
   // 2026-11: kursor klienta - wszystkie wiersze (czêsto kilka tysiêcy) pobierane jednym transferem,
   // zamiast osobnego pobrania ka¿dego wiersza przy kursorze serwera (pierwsze rysowanie siatki czeka³o na to ok. 1 s)
   nameLs     := fprogramsettings.profileObjectNameLs.text;
   nameGs     := fprogramsettings.profileObjectNameGs.text;
   QWork.Close;
   QWork.CursorLocation := clUseClient;
   try
   // 2026-11: najpierw zapytanie zgrupowane po komórce (kilka razy mniej wierszy i kolumn do przes³ania);
   // b³¹d (np. Oracle starszy ni¿ 11.2 - brak LISTAGG) - bez komunikatu, zapytanie jak dot¹d
   aggregated := true;
   aggSQL := busyAggregatedSQL;
   try
     dmodule.resetConnection ( Dmodule.QWork );
     QWork.ParamCheck := false;
     QWork.SQL.Text := aggSQL;
     dm.logSQLStart('openSQL', aggSQL);
     QWork.Open;
     dm.logSQLStop;
   except
     on E:exception do begin
       fmain.wlog('tBusyClassesCache._LoadPeriod: zapytanie zgrupowane niedostêpne, zapytanie jak dot¹d: ' + E.Message);
       aggregated := false;
     end;
   end;
   if not aggregated then begin
     QWork.Close;
     openSQL ( SQLstmt );
   end;
   fDay       := QWork.FieldByName('DAY');
   fHour      := QWork.FieldByName('HOUR');
   fCnt       := QWork.FieldByName('cnt');
   fTxt := nil; fBgroups := nil; fCntL := nil; fCntG := nil; fCntR := nil; fCntR2 := nil; fCntP := nil;
   fSubName := nil; fForName := nil; fLecturers := nil; fGroups := nil; fRooms := nil;
   if aggregated then begin
     fTxt     := QWork.FieldByName('txt');
     fBgroups := QWork.FieldByName('bgroups');
   end else begin
     fCntL      := QWork.FieldByName('cntL');
     fCntG      := QWork.FieldByName('cntG');
     fCntR      := QWork.FieldByName('cntR');
     fCntR2     := QWork.FieldByName('cntr2');
     fCntP      := QWork.FieldByName('cntP');
     fSubName   := QWork.FieldByName('sub_name');
     fForName   := QWork.FieldByName('for_name');
     fLecturers := QWork.FieldByName('calc_lecturers');
     fGroups    := QWork.FieldByName('calc_groups');
     fRooms     := QWork.FieldByName('calc_rooms');
   end;

    While Not QWork.EOF Do Begin
     X := DateTimeToTimeStamp(fDay.AsDateTime).Date;
     Y := fHour.AsInteger;

     if weekSyncOn then X := FMain.syncWeeks.toCurrentWeek(FMain.conPeriod.Text, X);
     t := X-FirstDay;

     if weekSyncOn and ((t < 0) or (t > high(global))) then
       // dzieñ innego tygodnia, którego nie ma w bie¿¹cym (niepe³nym) tygodniu
     else
     if  (t < 0) or (t >high(global)) then
         SError('Wyst¹pi³o zdarzenie "1 Liczba dni poza zakresem". Zg³oœ problem serwisowi, lub usuñ b³êdne rekordy za pomoc¹ formularza Lista zajêæ '+
         't='+inttostr(t)+
         ' high(global)='+inttostr(high(global))+
         ' X='+inttostr(x)+
         ' FirstDay='+inttostr(FirstDay)
         ) else
     if  (y < 1) or (y >MaxHours) then //Warning('Zaplanowana liczba godzin ( wartoœæ '+inttostr(y)+') jest wiêksza, ni¿ liczba godzin zdefiniowana dla okresu. Powoduje to, ¿e czêœæ zaplanowanych rekordow nie pojawia siê na ekranie. Mo¿liwe rozwi¹zania problemu: ' + '1. Zwiêksz liczbê godzin w definicji dla okresu lub 2. Usuñ b³êdne rekordy za pomoc¹ formularza Lista Zajêæ lub 3. Przeka¿ opis problemu serwisowi')
     else begin
       global[t][y].isBusy := True;
       global[t][y].busyCnt := global[t][y].busyCnt + fCnt.AsInteger;
       if aggregated then begin
         // opisy sklejone w bazie (te same teksty co poni¿ej)
         if perObj then global[t][y].lines := merge(global[t][y].lines, fTxt.AsString, cr) // 2026-12: per column (IsBusy)
         else begin
         global[t][y].claIds  := merge(global[t][y].claIds,  fTxt.AsString,     cr);
         global[t][y].bgroups := merge(global[t][y].bgroups, fBgroups.AsString, ', ');
         end;
       end else begin
       lineTxt :=
           '['+iif(fCntL.AsInteger>0,'W','')+
           iif(fCntG.AsInteger>0,'G','')+
           iif(fCntR.AsInteger>0,'S','')+
           iif(fCntR2.AsInteger>0,'Z','')+
           iif(fCntP.AsInteger>0,'P','')+'] '+
           iif(fCntP.AsInteger>0,'Plan: ','')+
           iif(weekSyncOn, FormatDateTime('yyyy-mm-dd', fDay.AsDateTime)+' ', '')+ // synchronizacja tygodni: w którym dniu
           fSubName.AsString+' '+
           ' ('+fForName.AsString+' '+
           ')    '+nameLs+':'+fLecturers.AsString+' '+
           '    '+nameGs+':'+fGroups.AsString+' '+
           '    Zasoby:'+fRooms.AsString;
       if perObj then begin // 2026-12: per column (IsBusy) - the same line as in the aggregated query
         case FMain.TabViewType.TabIndex of
           0: otherCnt := fCntG.AsInteger + fCntR.AsInteger + fCntR2.AsInteger;
           1: otherCnt := fCntL.AsInteger + fCntR.AsInteger + fCntR2.AsInteger;
           2: otherCnt := fCntL.AsInteger + fCntG.AsInteger + fCntR2.AsInteger;
           else otherCnt := fCntL.AsInteger + fCntG.AsInteger + fCntR.AsInteger;
         end;
         global[t][y].lines := merge(global[t][y].lines,
           QWork.FieldByName(perObjCol).AsString + #1 + iif(otherCnt > 0, 'C', '') + #1 + fGroups.AsString + #1 + lineTxt, cr);
       end else begin
       global[t][y].claIds  := merge(global[t][y].claIds, lineTxt, cr);
       global[t][y].bgroups  := merge(global[t][y].bgroups,
           fGroups.AsString,', ');
       end;
       end;
     end;

     QWork.Next;
    End;
   finally
     QWork.Close;
     QWork.CursorLocation := clUseServer;
     QWork.ParamCheck := true;
   end;

    if not fmain.FavOff.Checked then
    begin
    ids :=  merge(
              merge( replace(FMain.ConLecturer.Text,';',',') , replace(FMain.ConGroup.Text,';',','), ',')
             ,replace(FMain.conResCat0.Text,';',',')
             ,','
            );
    if ids <> '' then begin
      // ka¿dy wpis osobno (zasób i jego nazwa) - w uk³adzie tygodniowym kolumna pokazuje tylko wpisy swojego zasobu
      openSQL (
       // ratio + 0: kolumnê NUMBER(4) sterownik OraOLEDB odczytuje bez znaku (-999 -> 999), wyra¿enie - poprawnie
       'select day, hour, ratio + 0 ratio, res_id, (select name from resources where resources.id = res_hints.res_id) res_name '+
         'from res_hints '+
         'where '+periodClause + ' '+
           'and res_id in ('+ids+') '+
           iif( (fmain.FavSelected.Checked )and (fmain.getCurrentObjectId <>-1), ' and res_id='+ intToStr(fmain.getCurrentObjectId) + ' ','')+
       'order by day, hour, ratio ');
      While Not QWork.EOF Do Begin
       X := DateTimeToTimeStamp(QWork.FieldByName('DAY').AsDateTime).Date;
       Y := QWork.FieldByName('HOUR').AsInteger;
       t := X-FirstDay;
       if  (t < 0) or (t >high(ratio)) then SError('Wyst¹pi³o zdarzenie "2 Liczba dni poza zakresem". Zg³oœ problem serwisowi, lub usuñ b³êdne rekordy za pomoc¹ formularza Lista Zajêæ') else
       if  (y < 1) or (y >MaxHours) then //Warning('Zaplanowana liczba godzin ( wartoœæ '+inttostr(y)+') jest wiêksza, ni¿ liczba godzin zdefiniowana dla okresu. Powoduje to, ¿e czêœæ zaplanowanych rekordów nie pojawia siê na ekranie. Mo¿liwe rozwi¹zania problemu: ' + '1. Zwiêksz liczbê godzin w definicji dla okresu lub 2. Usuñ b³êdne rekordy za pomoc¹ formularza Lista Zajêæ lub 3. Przeka¿ opis problemu serwisowi')
       else begin
         // najgorsza wartoœæ (jak dot¹d min(ratio)) - wpisy s¹ uporz¹dkowane rosn¹co
         if ratio[t][y].hints = '' then ratio[t][y].ratio := QWork.FieldByName('ratio').AsInteger;
         ratio[t][y].hints := merge(ratio[t][y].hints, QWork.FieldByName('res_id').AsString + #1 +
                              QWork.FieldByName('ratio').AsString + #1 + QWork.FieldByName('res_name').AsString, #2);
       end;
       QWork.Next;
      End;
    end;
    end;


  End;
  Valid := True;
  loadedMode := modeKey; // 2026-12
end;

procedure TBusyClassesCache.setRatio(TS: TTimeStamp; Zajecia: Integer; pratio : integer; pres_id : integer);
Var t1 : Integer;
begin
 t1 := TS.Date - FirstDay;
 DModule.SQL('delete from res_hints where day= '+TSDateToOracle(TS)+' and hour='+IntToStr(Zajecia)+' and res_id = ' + inttostr(pres_id) );
 if pratio <> 0 then
   DModule.SQL('insert into res_hints (id, day, hour, ratio, res_id, res_type) values (hint_seq.nextval,'+TSDateToOracle(TS)+','+IntToStr(Zajecia)+','+inttostr(pratio)+','+inttostr(pres_id)+', ''X'')');

 // termin poza bie¿¹cym okresem (synchronizacja tygodni - pozosta³e tygodnie): tylko zapis w bazie
 if (t1 < 0) or (t1 > High(ratio)) or (Zajecia < 1) or (Zajecia > High(ratio[t1])) then exit;
 ratio[t1][Zajecia].ratio := pratio; //this is not correct value, it does not include other objects. cache rehresh is required
 ratio[t1][Zajecia].hints := ''; // nazwa zasobu i wpisy pozosta³ych zasobów - po odœwie¿eniu cache
 if pratio <> 0 then
   ratio[t1][Zajecia].hints := IntToStr(pres_id) + #1 + IntToStr(pratio);
end;

// wpisy oddzielone #2 bez znaku na koñcu (WordCount z UUtilityParent liczy znak na koñcu jako dodatkowy, pusty wpis)
// preferowane terminy w komórce: objId = -1 - wszystkie wybrane zasoby; objId = zasób kolumny (uk³ad tygodniowy) -
// wpisy tego zasobu oraz zasobów, które nie s¹ w kolumnach (np. wyk³adowcy z pola wyboru w planie grup).
// out_ratio - najgorsza wartoœæ (0 = brak), out_text - lista "nazwa - termin preferowany / niepreferowany (wartoœæ)"
procedure TBusyClassesCache.GetHints(TS : TTimeStamp; Zajecia : Integer; objId : integer; var out_ratio : integer; var out_text : string);
var t1, n, r : integer;
    entries, entry, id, colIds : string;
    first : boolean;
begin
  out_ratio := 0;
  out_text  := '';
  If Not Valid then
    _LoadPeriod( StrToInt(NVL(FMain.conPeriod.text,'-1')));
  t1 := TS.Date - FirstDay;
  if (t1 < 0) or (t1 > High(ratio)) or (Zajecia < 1) or (Zajecia > High(ratio[t1])) then exit;
  entries := ratio[t1][Zajecia].hints;
  if entries = '' then begin
    out_ratio := ratio[t1][Zajecia].ratio;
    exit;
  end;
  colIds := '';
  if objId <> -1 then colIds := ';' + convertGrid.weekObjectIdList + ';';
  first := true;
  for n := 1 to WordCount(entries, [#2]) do begin
    entry := ExtractWord(n, entries, [#2]);
    id    := ExtractWord(1, entry, [#1]);
    if id = '' then continue;
    if (objId <> -1) and (id <> IntToStr(objId)) and (Pos(';' + id + ';', colIds) > 0) then continue;
    r := StrToIntDef(ExtractWord(2, entry, [#1]), 0);
    if first or (r < out_ratio) then out_ratio := r;
    first := false;
    out_text := merge(out_text, NVL(ExtractWord(3, entry, [#1]), 'id ' + id) + ' - ' +
                      iif(r < 0, 'termin niepreferowany', 'termin preferowany') + ' (' + IntToStr(r) + ')', cr);
  end;
end;

Procedure tBusyClassesCache.ClearCache;
Begin
 Valid := False;
End;


Procedure TClassByChildCache.ResetByCLA_ID(CLA_ID : Integer; pday : ttimestamp; phour : integer);
Var t, t2, k : Integer;
Begin
 For t := 0 To Count-1 Do
   For t2 := 1 To MaxHours Do Begin
    If (Classes[t][t2].Class_.ID = CLA_ID) and (Classes[t][t2].Class_.hour =phour) and (Classes[t][t2].Class_.day.Date=pday.Date) Then
      Begin
       Classes[t][t2].Valid := False; Exit;
      End;
    // 2026-12: a class of an excluded group
    For k := 0 To High(Classes[t][t2].Others) Do
      If (Classes[t][t2].Others[k].ID = CLA_ID) and (Classes[t][t2].Others[k].hour =phour) and (Classes[t][t2].Others[k].day.Date=pday.Date) Then
        Begin
         Classes[t][t2].Valid := False; Exit;
        End;
   End;

 dResetByCLA_IDDone:='Y';
End;

procedure TClassByChildCache.ResetByDay(TS: TTimeStamp; Zajecia: Integer);
Var t : Integer;
Begin
 dResetByDayDone := 'Y';

 //you cannot clear something beyound the setting of current period (this period has less hours (maxhours) than Zajecia
 if Zajecia > Maxhours then exit;

 t := TS.Date - FirstDay;
 //synchronizacja tygodni zapisuje tak¿e dni spoza bie¿¹cego okresu
 If (t >= 0) and (t <= Count-1) Then begin
    Classes[t][Zajecia].Valid := False;
    Exit;
 end;


end;

// // // // // //

Function SuccStatus(Status : Integer) : Integer;
Begin
 Case Status Of
  ClassNotFound: Result := ClassFound;
  ClassFound   : Result := ClassError;
  ClassError   : Result := ClassError;
 Else Result := ClassError;
 End
End;

// 2026-12 (exclusions of lecturers / groups / rooms): the classes of the excluded resources (dExclIds) in the period (aHour = -1) or at one
// hour of the days aDateFrom..aDateTo (SQL date expressions) into Others of the cells. A separate query after the
// classes of the group itself: the classes of the group are read exactly as before. Without the AUTO rows of the old
// parent/child mechanism (NO_CONFLICT_FLAG = '+') and without classes which belong to the group itself too.
Procedure TClassByChildCache.ccLoadExcluded(aDateFrom, aDateTo : String; aHour : Integer);
Var fields : TClassFields;
    X, Y, t, n : Integer;
    ownId, claTable, claCol : String;
Begin
 If dExclIds = '' Then Exit;
 ownId := ExtractWord(1, dchildId, [';']);
 If StrToIntDef(ownId, -1) = -1 Then Exit;
 If dResType = 'L' Then Begin claTable := 'LEC_CLA'; claCol := 'LEC_ID'; End
 Else If dResType = 'R' Then Begin claTable := 'ROM_CLA'; claCol := 'ROM_ID'; End
 Else Begin claTable := 'GRO_CLA'; claCol := 'GRO_ID'; End;
 With DModule Do Begin
  QWork.Close;
  QWork.CursorLocation := clUseClient;
  try
   OPENSQL(
    'SELECT CLA.*, '+
    '       SUB.abbreviation SUB_abbreviation,SUB.NAME SUB_NAME,SUB.COLOUR SUB_COLOUR,FRM.COLOUR FOR_COLOUR, OWNER.COLOUR OWNER_COLOUR, CREATOR.COLOUR CREATOR_COLOUR, CLA.COLOUR CLASS_COLOUR, CLA.DESC1, CLA.DESC2, CLA.DESC3, CLA.DESC4,'+
    '       FRM.abbreviation FOR_abbreviation,FRM.NAME FOR_NAME,FRM.KIND FOR_KIND '+
    'FROM CLASSES CLA, '+
    '     subjects SUB, '+
    '     FORMS FRM, '+
    '     PLANNERS OWNER, '+
    '     PLANNERS CREATOR '+
    'WHERE SUB.ID (+)= CLA.SUB_ID AND OWNER.NAME (+)= CLA.OWNER AND CREATOR.NAME (+)= CLA.CREATED_BY AND CLA.FOR_ID = FRM.ID AND '+
    '      CLA.DAY BETWEEN '+aDateFrom+' AND '+aDateTo+' AND '+
    iif(aHour > 0, 'CLA.HOUR = '+IntToStr(aHour)+' AND ', '')+
    '      CLA.ID IN (SELECT CLA_ID FROM '+claTable+' WHERE '+claCol+' IN ('+dExclIds+') AND NO_CONFLICT_FLAG IS NULL) AND '+
    '      CLA.ID NOT IN (SELECT CLA_ID FROM '+claTable+' WHERE '+claCol+' = '+ownId+') '+
    'ORDER BY CLA.DAY, CLA.HOUR, CLA.CALC_GROUPS');
   fields := QWorkClassFields(Dmodule.QWork);
   While Not QWork.EOF Do Begin
    X := DateTimeToTimeStamp(fields.DAY.AsDateTime).Date;
    Y := fields.HOUR.AsInteger;
    t := X - FirstDay;
    If (t >= 0) and (t <= High(Classes)) and (Y >= 1) and (Y <= MaxHours) Then Begin
      n := Length(Classes[t][Y].Others);
      SetLength(Classes[t][Y].Others, n + 1);
      Classes[t][Y].Others[n] := FieldsToClass(fields);
    End;
    QWork.Next;
   End;
  finally
   QWork.Close;
   QWork.CursorLocation := clUseServer;
  end;
 End;
End;

// 2026-12 (exclusions of groups): the result for a cell - a class of the group itself always wins (as before);
// otherwise one class of an excluded group = ClassFound (a normal, editable class), more = ClassMulti
Procedure TClassByChildCache.ccCellResult(t, h : Integer; Var Status : Integer; Var Class_ : TClass_);
Begin
 Status := Classes[t][h].Status;
 Class_ := Classes[t][h].Class_;
 gCellExcluded := false;
 gCellClasses  := nil;
 If (Status = ClassNotFound) and (Length(Classes[t][h].Others) > 0) Then Begin
   Class_ := Classes[t][h].Others[0];
   gCellExcluded := true;
   If Length(Classes[t][h].Others) = 1 Then Status := ClassFound
   Else Begin
     Status := ClassMulti;
     gCellClasses := Classes[t][h].Others;
   End;
 End;
End;

Procedure TClassByChildCache.ccGetClass(ts : TTimeStamp; Zajecia: Integer; childId : String; Var Status : Integer; Var Class_ : TClass_; ClassBy : TClassBy);
Var t1, t2, X, Y, L1 : Integer;
    DAY1, DAY2 : String;
    Day  : TTimeStamp;

Begin
 if (dinitDone<>'Y') then begin
   SError('Internal error. You must call TClassByChildCache.init before you call TClassByChildCache._GetClassBy.'+cr+
   ' ts.date='+intToStr(ts.date)+cr+
   ' firstDay='+intToStr(firstDay)+cr+
   ' t1='+intToStr(t1)+cr+
   ' high(Classes)='+ inttostr(high(Classes))+cr+
   ' Zajecia=' + intToStr(zajecia)+cr+
   ' MaxHours=' + intToStr(MaxHours)+cr+
   ' ChildId=' + childId+cr+
   ' dPER_ID=' + inttostr(dPER_ID)+cr+
   ' dchildId=' + dchildId+cr+
   ' d_SQL=' + d_SQL+cr+
   ' dHighData=' + inttostr(dHighData)+cr+
   ' dinitDone=' + dinitDone+cr+
   ' dResetByCLA_IDDone=' + dResetByCLA_IDDone+cr+
   ' dResetByDayDone=' + dResetByDayDone+cr+
   ' d_GetClassByDone=' + d_GetClassByDone);
   Exit; //fatal error
 end;

 t1 := TS.Date - FirstDay;

 dLastError := '';
 if (t1 > high(Classes)) or (Zajecia > MaxHours) then begin
   dLastError := 'Przepraszamy! Przytrzymaj naciœniêty przycisk Esc, ¿eby pozbyæ siê tego komunikatu, a nastêpnie naciœnij przycisk odœwie¿. Zg³oœ ten problem serwisowi technicznemu.'+cr+
   ' ts.date='+intToStr(ts.date)+cr+
   ' firstDay='+intToStr(firstDay)+cr+
   ' t1='+intToStr(t1)+cr+
   ' high(Classes)='+ inttostr(high(Classes))+cr+
   ' Zajecia=' + intToStr(zajecia)+cr+
   ' MaxHours=' + intToStr(MaxHours)+cr+
   ' ChildId=' + childId+cr+
   ' dPER_ID=' + inttostr(dPER_ID)+cr+
   ' dchildId=' + dchildId+cr+
   ' d_SQL=' + d_SQL+cr+
   ' dHighData=' + inttostr(dHighData)+cr+
   ' dinitDone=' + dinitDone+cr+
   ' dResetByCLA_IDDone=' + dResetByCLA_IDDone+cr+
   ' dResetByDayDone=' + dResetByDayDone+cr+
   ' d_GetClassByDone=' + d_GetClassByDone;
   Exit; //fatal error
 end;

 d_GetClassByDone := 'Y';

 If Classes[t1][Zajecia].Valid Then Begin
   ccCellResult(t1, Zajecia, Status, Class_);
   Exit;
 End;

 Day := TS;
 DAY1 := TSDateToOracle(Day);
 Day.Date := Day.Date + 7*10;
 DAY2 := TSDateToOracle(Day);

 t2 := Day.Date - FirstDay;

  With DModule Do Begin
   For L1 := t1 To t2 Do Begin
     if (L1 <= high(Classes)) and (Zajecia <= maxHours) then begin // do not perform operation out of the cache buffer
       Classes[L1][Zajecia].Valid  := True;
       Classes[L1][Zajecia].Status := ClassNotFound;
       Classes[L1][Zajecia].Others := nil;
     end;
   End;

  ClassBy(DAY1, DAY2 ,Zajecia,childId,Status,Class_);

  While Not QWork.EOF Do Begin
   X := DateTimeToTimeStamp(QWork.FieldByName('DAY').AsDateTime).Date;
   Y := QWork.FieldByName('HOUR').AsInteger;

   t1 := X-FirstDay;

   if (t1 <= high(Classes)) and (y <= maxHours) then begin // do not perform operation out of the cache buffer
     Classes[t1][y].Status := SuccStatus(Classes[t1][y].Status);
     Classes[t1][y].Class_ := dm.QWorkToClass(Dmodule.QWork);
   end;

   QWork.Next;
  End;
  End;

 ccLoadExcluded(DAY1, DAY2, Zajecia); // 2026-12: the classes of the excluded groups at this hour (nothing without exclusions)

 t1 := TS.Date - FirstDay;
 If Classes[t1][Zajecia].Valid Then Begin
     ccCellResult(t1, Zajecia, Status, Class_);
     Exit;
 End;
 SError('Sytuacja niemo¿liwa! Zajecia='+IntToStr(Zajecia)+' TS.Date='+DateTimeToStr(TimeStampToDateTime(TS)));
End;

{****************************************************************************}
{********* MAIN PART  ******************* ********** ************************}
{****************************************************************************}


// 2026-12: the resources (lecturers / groups / rooms) excluded with the resource and shown in its grid (EXCLUSIONS, print_exclusion='+') as 'id1,id2';
// '' when none or when the table EXCLUSIONS is not installed
function printedExclusions(groId : String) : String;
begin
  result := '';
  if StrToIntDef(groId, -1) = -1 then exit;
  try
    DModule.OpenSQL('select res_id_excluded from exclusions where res_id = '+groId+' and print_exclusion = ''+'' order by 1');
    while not DModule.QWork.Eof do begin
      result := merge(result, DModule.QWork.Fields[0].AsString, ',');
      DModule.QWork.Next;
    end;
  except
    result := '';
  end;
end;

procedure TClassByLecturerCaches.init;
begin
  maxLength :=  0;
  position  :=  0;
  PER_ID    := -1;
end;

procedure TClassByLecturerCaches.LGetClass(TS : TTimeStamp; Zajecia: Integer; childId : String; Var Status : Integer; Var Class_ : TClass_);
var t : integer;
begin
 childId := ExtractWord(1,childId,[';']); // get first from the list

 // 2026-12: bufor nale¿y do okresu. Gdy siatka jest budowana, zanim bufor dosta³ bie¿¹cy okres (zmiana okresu czeka na
 // DeepRefreshDelayed, a w miêdzyczasie BuildCalendar z innego pola), najpierw bie¿¹cy okres - inaczej b³¹d
 // "You must call TClassByChildCache.init" (bufor za³adowany dla okresu 0)
 if PER_ID <> StringToInt(fmain.conPeriod.Text) then reset(StringToInt(fmain.conPeriod.Text), bool_NOTreloadFromDatbase);

 //2018.02.22
 if childId='' then begin
     Status := ClassNotFound;
     Exit;
 end;

 {
 //Turn off the cache - tests only
 setLength(Data, 1);
 Data[1 - 1].Cache := TClassByLecturerCache.create;
 Data[1 - 1].Cache.LoadPeriod(PER_ID, childId);
 Data[1 - 1].childId := childId;
 Data[1 - 1].Cache.GetClass(TS,Zajecia,childId,Status,Class_);
 Data[1 - 1].Cache.free;
 Data[1 - 1].childId := '-1';
 exit;
 }

 for t := 0 to maxLength - 1 do begin
   if Data[t].childId = childId then begin
     Data[t].Cache.ccGetClass(TS,Zajecia,childId,Status,Class_,dm.DBGetClassByLecturer);
     exit;
   end;
 end;

 if maxLength <= strToInt ( GetSystemParam('MaxNumberOfSheets','50') ) then begin
   inc (maxLength);
   setLength(Data, maxLength);
   position := maxLength;
 end else begin
   position := position + 1;
   if position > strToInt ( GetSystemParam('MaxNumberOfSheets','50') ) then position := 1;
   Data[position - 1].Cache.Free;
 end;

 Data[position - 1].Cache := TClassByChildCache.create;
 Data[position - 1].Cache.dExclIds := printedExclusions(childId); // 2026-12
 Data[position - 1].Cache.ccLoadPeriod(PER_ID,  childId, 'SELECT CLA_ID FROM LEC_CLA WHERE LEC_ID in ','L');
 Data[position - 1].childId := childId;
 Data[position - 1].Cache.ccGetClass(TS,Zajecia,childId,Status,Class_,DBGetClassByLecturer);
end;

procedure TClassByLecturerCaches.reset(aPER_ID: Integer; reloadFromDatabase : boolean);
var t : integer;
begin
 //free used memory
 if (reloadFromDatabase) or (PER_ID <> aPER_ID) then
  for t := 0 to maxLength -1 do
    if assigned(Data[t].Cache) then
      if Data[t].Cache is TObject then
        try Data[t].Cache.free; except end;

 if reloadFromDatabase then maxLength := 0;
 if PER_ID <> aPER_ID then maxLength :=  0; // czysc cache gdy zmienil sie okres
 PER_ID := aPER_ID;
end;

procedure TClassByLecturerCaches.ResetByCLA_ID(CLA_ID : Integer; pday : ttimestamp; phour : integer);
var t : integer;
begin
 for t := 0 to maxLength - 1 do begin
   Data[t].Cache.ResetByCLA_ID(CLA_ID,pday,phour);
 end;
end;

procedure TClassByLecturerCaches.ResetByDay(TS : TTimeStamp; Zajecia: Integer);
var t : integer;
begin
 for t := 0 to maxLength - 1 do begin
   Data[t].Cache.ResetByDay(TS,Zajecia);
 end;
end;

procedure TClassByGroupCaches.init;
begin
  maxLength :=  0;
  position  :=  0;
  PER_ID    := -1;
end;

procedure TClassByGroupCaches.GetClass(TS : TTimeStamp; Zajecia: Integer; childId : String; Var Status : Integer; Var Class_ : TClass_);
var t : integer;
begin
 dGeneralDebug := '';
 childId := ExtractWord(1,childId,[';']); // get first from the list

 // 2026-12: bufor nale¿y do okresu. Gdy siatka jest budowana, zanim bufor dosta³ bie¿¹cy okres (zmiana okresu czeka na
 // DeepRefreshDelayed, a w miêdzyczasie BuildCalendar z innego pola), najpierw bie¿¹cy okres - inaczej b³¹d
 // "You must call TClassByChildCache.init" (bufor za³adowany dla okresu 0)
 if PER_ID <> StringToInt(fmain.conPeriod.Text) then reset(StringToInt(fmain.conPeriod.Text), bool_NOTreloadFromDatbase);

 //2018.02.22
 if childId='' then begin
     Status := ClassNotFound;
     Exit;
 end;

 for t := 0 to maxLength - 1 do begin
   if Data[t].childId = childId then begin
     Data[t].GCache.ccGetClass(TS,Zajecia,childId,Status,Class_,DBGetClassByGroup);
     exit;
   end;
 end;

 //object not found, get data from database
 
 if maxLength <= strToInt ( GetSystemParam('MaxNumberOfSheets','50') ) then begin
   inc (maxLength);
   setLength(Data, maxLength);
   position := maxLength;
 end else begin
   position := position + 1;
   if position > strToInt ( GetSystemParam('MaxNumberOfSheets','50') ) then position := 1;
   Data[position - 1].GCache.Free;
 end;

   dGeneralDebug := 'TClassByGroupCaches.GetClass '+inttostr(position)+' PER_ID='+inttostr(PER_ID)+' conPeriod.Text='+fmain.conPeriod.Text;
   Data[position - 1].GCache := TClassByChildCache.create;
   Data[position - 1].GCache.dExclIds := printedExclusions(childId);
   Data[position - 1].GCache.ccLoadPeriod(PER_ID,  childId, 'SELECT CLA_ID FROM GRO_CLA WHERE GRO_ID in ','G');
   Data[position - 1].childId := childId;
   Data[position - 1].GCache.ccGetClass(TS,Zajecia,childId,Status,Class_,DBGetClassByGroup);
end;

procedure TClassByGroupCaches.reset(aPER_ID: Integer; reloadFromDatabase : boolean);
var t : integer;
begin
 if (reloadFromDatabase) or (PER_ID <> aPER_ID) then begin
  for t := 0 to maxLength -1 do
    if assigned(Data[t].GCache) then
      if Data[t].GCache is TObject then
        try Data[t].GCache.free; except end;
  maxLength := 0;
  PER_ID := aPER_ID;
 end;
end;

procedure TClassByGroupCaches.ResetByCLA_ID(CLA_ID : Integer; pday : ttimestamp; phour : integer);
var t : integer;
begin
 for t := 0 to maxLength - 1 do begin
   Data[t].GCache.ResetByCLA_ID(CLA_ID,pday,phour);
 end;
end;

procedure TClassByGroupCaches.ResetByDay(TS : TTimeStamp; Zajecia: Integer);
var t : integer;
begin
 for t := 0 to maxLength - 1 do begin
   Data[t].GCache.ResetByDay(TS,Zajecia);
 end;
end;


//////////////////////////////////////////////////
procedure TClassByResCaches.init;
begin
  maxLength :=  0;
  position  :=  0;
  PER_ID    := -1;
end;

procedure TClassByResCaches.GetClass(TS : TTimeStamp; Zajecia: Integer; childId : String; Var Status : Integer; Var Class_ : TClass_);
var t : integer;
begin
 childId := ExtractWord(1,childId,[';']); // get first from the list

 // 2026-12: bufor nale¿y do okresu. Gdy siatka jest budowana, zanim bufor dosta³ bie¿¹cy okres (zmiana okresu czeka na
 // DeepRefreshDelayed, a w miêdzyczasie BuildCalendar z innego pola), najpierw bie¿¹cy okres - inaczej b³¹d
 // "You must call TClassByChildCache.init" (bufor za³adowany dla okresu 0)
 if PER_ID <> StringToInt(fmain.conPeriod.Text) then reset(StringToInt(fmain.conPeriod.Text), bool_NOTreloadFromDatbase);

 if childId='' then begin
     Status := ClassNotFound;
     Exit;
 end;

 for t := 0 to maxLength - 1 do begin
   if Data[t].childId = childId then begin
     Data[t].Cache.ccGetClass(TS,Zajecia,childId,Status,Class_,DBGetClassByRoom);
     exit;
   end;
 end;

 if maxLength <= strToInt ( GetSystemParam('MaxNumberOfSheets','50') ) then begin
   inc (maxLength);
   setLength(Data, maxLength);
   position := maxLength;
 end else begin
   position := position + 1;
   if position > strToInt ( GetSystemParam('MaxNumberOfSheets','50') ) then position := 1;
   Data[position - 1].Cache.Free;
 end;

   Data[position - 1].Cache := TClassByChildCache.create;
   Data[position - 1].Cache.dExclIds := printedExclusions(childId); // 2026-12
   Data[position - 1].Cache.ccLoadPeriod(PER_ID,  childId, 'SELECT CLA_ID FROM ROM_CLA WHERE ROM_ID in ','R');
   Data[position - 1].childId := childId;
   Data[position - 1].Cache.ccGetClass(TS,Zajecia,childId,Status,Class_,DBGetClassByRoom);
end;

procedure TClassByResCaches.reset(aPER_ID: Integer; reloadFromDatabase : boolean);
var t : integer;
begin
 //free used memory
 if (reloadFromDatabase) or (PER_ID <> aPER_ID) then
  for t := 0 to maxLength -1 do
    if assigned(Data[t].Cache) then
      if Data[t].Cache is TObject then
        try Data[t].Cache.free; except end;

 if reloadFromDatabase then maxLength := 0;
 if PER_ID <> aPER_ID then maxLength :=  0; // czysc cache gdy zmienil sie okres
 PER_ID := aPER_ID;
end;

procedure TClassByResCaches.ResetByCLA_ID(CLA_ID : Integer; pday : ttimestamp; phour : integer);
var t : integer;
begin
 for t := 0 to maxLength - 1 do begin
   Data[t].Cache.ResetByCLA_ID(CLA_ID,pday,phour);
 end;
end;

procedure TClassByResCaches.ResetByDay(TS : TTimeStamp; Zajecia: Integer);
var t : integer;
begin
 for t := 0 to maxLength - 1 do begin
   Data[t].Cache.ResetByDay(TS,Zajecia);
 end;
end;

{****************************************************************************}
{***** Przedmiot (subject) view cache - list of classes per day/hour cell ***}
{****************************************************************************}

procedure TClassBySubjectCache.init;
begin
  PER_ID := -1;
  SubId  := '';
  Loaded := False;
end;

procedure TClassBySubjectCache.ccLoadPeriod(aPER_ID : Integer; aSubId : String);
var DateFrom, DateTo : String;
    X, Y, t, t2 : Integer;
begin
  PER_ID := aPER_ID;
  SubId  := aSubId;
  Loaded := False;
  Classes := nil;
  Count := 0; FirstDay := 0; MaxHours := 0;

  If (aPER_ID = 0) or (aPER_ID = -1) then Exit;
  If isBlank(aSubId) then Exit;

  With DModule Do Begin
    Dmodule.SingleValue(CustomdateRange('SELECT TO_CHAR(DATE_FROM,''YYYY/MM/DD''),TO_CHAR(DATE_TO,''YYYY/MM/DD''), date_to-date_from, DATE_FROM, HOURS_PER_DAY FROM PERIODS WHERE ID='+IntToStr(aPER_ID)));
    DateFrom := 'TO_DATE('''+QWork.Fields[0].AsString+''',''YYYY/MM/DD'')';
    DateTo   := 'TO_DATE('''+QWork.Fields[1].AsString+''',''YYYY/MM/DD'')';
    Count    := QWork.Fields[2].AsInteger+1;
    FirstDay := DateTimeToTimeStamp(QWork.Fields[3].AsDateTime).Date;
    MaxHours := QWork.Fields[4].AsInteger;

    SetLength(Classes, Count);
    For t := 0 To Count-1 Do SetLength(Classes[t], MaxHours+1);

    OPENSQL(
     'SELECT CLA.*, '+
     '       SUB.abbreviation SUB_abbreviation,SUB.NAME SUB_NAME,SUB.COLOUR SUB_COLOUR,FRM.COLOUR FOR_COLOUR, OWNER.COLOUR OWNER_COLOUR, CREATOR.COLOUR CREATOR_COLOUR, CLA.COLOUR CLASS_COLOUR, CLA.DESC1, CLA.DESC2, CLA.DESC3, CLA.DESC4,'+
     '       FRM.abbreviation FOR_abbreviation,FRM.NAME FOR_NAME,FRM.KIND FOR_KIND '+
     'FROM CLASSES CLA, '+
     '     subjects SUB, '+
     '     FORMS FRM, '+
     '     PLANNERS OWNER, '+
     '     PLANNERS CREATOR '+
     'WHERE SUB.ID (+)= CLA.SUB_ID AND OWNER.NAME (+)= CLA.OWNER AND CREATOR.NAME (+)= CLA.CREATED_BY AND CLA.FOR_ID = FRM.ID AND '+
     '      CLA.DAY BETWEEN '+DateFrom+' AND '+DateTo+' AND '+
     '      CLA.SUB_ID = '+aSubId);

    While Not QWork.EOF Do Begin
      X := DateTimeToTimeStamp(QWork.FieldByName('DAY').AsDateTime).Date;
      Y := QWork.FieldByName('HOUR').AsInteger;
      t := X - FirstDay;
      if (t>=0) and (t<=high(Classes)) and (Y>=1) and (Y<=MaxHours) then begin
        t2 := Length(Classes[t][Y]);
        SetLength(Classes[t][Y], t2+1);
        Classes[t][Y][t2] := QWorkToClass(Dmodule.QWork);
      end;
      QWork.Next;
    End;
  End;

  Loaded := True;
end;

function TClassBySubjectCache.GetClasses(TS : TTimeStamp; Zajecia: Integer; aPER_ID : Integer; aSubId : String) : TClassArray;
var t : Integer;
begin
  Result := nil;
  if (not Loaded) or (PER_ID<>aPER_ID) or (SubId<>aSubId) then ccLoadPeriod(aPER_ID, aSubId);
  if not Loaded then Exit;
  t := TS.Date - FirstDay;
  if (t<0) or (t>high(Classes)) then Exit;
  if (Zajecia<1) or (Zajecia>MaxHours) then Exit;
  Result := Classes[t][Zajecia];
end;

procedure TClassBySubjectCache.reset(aPER_ID: Integer; reloadFromDatabase : boolean);
begin
  if reloadFromDatabase then Loaded := False;
  if aPER_ID <> PER_ID then Loaded := False;
end;

procedure TClassBySubjectCache.resetByCLA_ID(CLA_ID : Integer; pday : ttimestamp; phour : integer);
begin
  // simplest safe invalidation: a full reload is one cheap query and this path is not hot
  Loaded := False;
end;

Procedure TFMain.Stop;
Begin
  AutoCreate.LECTURERSFree;
End;

procedure TFMain.Tkaninyinformacje1Click(Sender: TObject);
begin
  inherited;
  UFInfo.ShowModal;
end;

// stan przycisku "Synchronizacja tygodni" zapamiêtany miêdzy uruchomieniami programu ('+' = wciœniêty)
const weekSyncParam = 'WEEK_SYNC';
      allowGridDragParam = 'ALLOW_GRID_DRAG';

procedure TFMain.FormCreate(Sender: TObject);
  procedure init;
  begin
   ClassByLecturerCaches := TClassByLecturerCaches.create;
   ClassByGroupCaches    := TClassByGroupCaches.create;
   ClassByRoomCaches     := TClassByResCaches.create;
   ClassByResCat1Caches  := TClassByResCaches.create;
   ClassBySubjectCaches  := TClassBySubjectCache.create;
   ReservationsCache     := tReservationsCache.Create;
   BusyClassesCache      := tBusyClassesCache.create;
   syncWeeks             := TWeekSync.Create;
   WeekSync.Down         := GetSystemParam(weekSyncParam) = '+';
   mmAllowGridDrag.Checked := GetSystemParam(allowGridDragParam) <> '-';
   periodValueWidth      := CONPERIOD_VALUE.Width;

   ClassByLecturerCaches.init;
   ClassByGroupCaches.init;
   ClassByRoomCaches.init;
   ClassByResCat1Caches.init;
   ClassBySubjectCaches.init;

  end;
begin
  silentMode := false;
  MapLecNames := Tmap.Create;
  MapLecColors:= Tmap.Create;
  MapGroColors:= Tmap.Create;
  MapRomColors:= Tmap.Create;
  MapPlanners := Tmap.Create;
  MapPlannerSupervisors := Tmap.Create;

  ignoreEvents := false;
  userLogged := false;
  disableFurtherActivities := false;
  StartUp := true;

  GridSelectionLeft   := -1;
  GridSelectionRight  := -1;
  GridSelectionTop    := -1;
  GridSelectionBottom := -1;
  gridSelectionMode   := clNone;

  GridLastSelection := '';
  GridLastSelRect.Left   := -1; //no previous selection yet
  GridLastSelRect.Right  := -1;
  GridLastSelRect.Top    := -1;
  GridLastSelRect.Bottom := -1;

  timerShapes := 2;
  init;

 CanShow := False;
 CanBuildCalendar := true;
 resizeMode := false;

 selectedDateTime := now();

 inherited;

end;

procedure TFMain.BDICTLECClick(Sender: TObject);
begin
  _selectL (true);
  //LECTURERSShowModalAsBrowser('');
  deepRefreshDelayed;
end;

procedure TFMain.BDICTGROClick(Sender: TObject);
begin
  _selectG (true);
  //GROUPSShowModalAsBrowser('');
  deepRefreshDelayed;
end;

procedure TFMain.BDICTSUBClick(Sender: TObject);
begin
  SUBJECTSShowModalAsBrowser('');
  BuildCalendar('S');
end;

procedure TFMain.BDICTFORClick(Sender: TObject);
begin
  FORMSShowModalAsBrowser('');
  BuildCalendar('F');
end;

procedure TFMain.BDICTPERClick(Sender: TObject);
begin
  PERIODSShowModalAsBrowser;
  setPeriod;
end;

function min ( i1, i2 : integer ) : integer;
begin
 if i1 < i2 then result := i1 else result := i2;
end;

procedure TFMain.RefreshGrid;
 Procedure SetButtons(V : Boolean);
 Begin
  GridPanel.Visible := V;
  Legend.Visible := (TabViewType.TabIndex <4) or (TabViewType.TabIndex=5);
  Shape7a.Visible := (TabViewType.TabIndex <4) or (TabViewType.TabIndex=5);
  if V then gapSugButtonSync(TabViewType.TabIndex) else gapSugButtonSync(-1);
  bAddClass.Visible := V;
  bAddClass.Enabled := canInsert;

  bEditClass.Visible := V;
  bDeleteClass.Visible := V;
  bDeleteClass.Enabled := canDelete;
  bdelpopup.Visible := V;
  beditpopup.Visible := V;
  DeepRefreshButton.Visible := V;
  GoToDate.Visible := (TabViewType.TabIndex <4) or (TabViewType.TabIndex=5);
  //zoomIn.Visible := V;
  //zoomOut.Visible := V;
  bwww.Visible := V;
  CONROLE_VALUE.Visible  := (TabViewType.TabIndex <4) or (TabViewType.TabIndex=5);
  LCONROLE_VALUE.Visible  := (TabViewType.TabIndex <4) or (TabViewType.TabIndex=5);
  GoToDate.Visible  := (TabViewType.TabIndex <4) or (TabViewType.TabIndex=5);
  roleClearSync;
  // "Gdzie mogê przenieœæ zajêcie?" i preferowane terminy - jak w menu podrêcznym (FToolWindow)
  Shape10a.Visible := v;
  bSeeAvailable.Visible := v;
  seeAvailableLook;
  bfavpopup.Visible := v;
  Shape1a.Visible := v;
  //Shape4a.Visible := v;
  Shape7a.Visible := v;
 End;

 var fontHeightInPixels : integer;
     i : integer;

begin
   if CanBuildCalendar = false then exit;
   LockWindowUpdate(Self.Handle); //2026-07: suspend repaint while grid dims/header/legend refresh sequentially below - avoids the double-flicker from separate grid.Refresh + HeaderGrid.Refresh calls in refreshGridAndLegend
   try
   Grid.Canvas.Font.Assign( gridFont.Font );
   //HeaderGrid.Canvas.Font.Assign( gridFont.Font );
   if FcellLayout.ForceCellWidth.Checked then begin
     Grid.DefaultColWidth := FcellLayout.ForcedCellWidth.Position;
     HeaderGrid.DefaultColWidth := FcellLayout.ForcedCellWidth.Position;
   end else begin
     Grid.DefaultColWidth := Grid.Canvas.TextWidth('11-12')+2;
     HeaderGrid.DefaultColWidth := HeaderGrid.Canvas.TextWidth('11-12')+2;
     FcellLayout.ForcedCellWidth.Position := Grid.DefaultColWidth;
   end;

   if FSettings.WeeklyView.Checked then begin
     Grid.ColWidths[0] := 60;
     Grid.ColWidths[1] := 60;
     Grid.ColWidths[2] := 600;
     HeaderGrid.ColWidths[0] := 60;
     HeaderGrid.ColWidths[1] := 60;
     HeaderGrid.ColWidths[2] := 600;
   end;

   if convertGrid.convertMode = ConvWeekObjects then
     for i := 2 to Grid.ColCount - 1 do begin
       Grid.ColWidths[i] := (Grid.ClientWidth - Grid.ColWidths[0] - Grid.ColWidths[1]) div (Grid.ColCount - 2);
       if Grid.ColWidths[i] < 120 then Grid.ColWidths[i] := 120;
       HeaderGrid.ColWidths[i] := Grid.ColWidths[i];
     end;

   // uk³ad tygodniowy: szerokoœæ ustawiona w oknie wygl¹du komórki (BShowCellLayout, "Chcê ustaliæ szerokoœæ") ma pierwszeñstwo
   if FSettings.WeeklyView.Checked and FcellLayout.ForceCellWidth.Checked then
     for i := 2 to Grid.ColCount - 1 do begin
       Grid.ColWidths[i] := FcellLayout.ForcedCellWidth.Position;
       HeaderGrid.ColWidths[i] := Grid.ColWidths[i];
     end;


   if FcellLayout.ForceCellHeight.Checked then begin
     Grid.DefaultRowHeight := FcellLayout.ForcedCellHeight.Position;
     //HeaderGrid.DefaultRowHeight := FcellLayout.ForcedCellHeight.Position;
   end else
   begin
     fontHeightInPixels := Grid.Canvas.TextHeight('X');
     Grid.DefaultRowHeight := fontHeightInPixels * 1;
     //HeaderGrid.DefaultRowHeight := fontHeightInPixels * 1;
     If not FcellLayout.OneLineDesc.Checked Then Begin
     If getCode(FcellLayout.D2) <> 'NONE' Then Grid.DefaultRowHeight := fontHeightInPixels * 2;
     If getCode(FcellLayout.D3) <> 'NONE' Then Grid.DefaultRowHeight := fontHeightInPixels * 3;
     If getCode(FcellLayout.D4) <> 'NONE' Then Grid.DefaultRowHeight := fontHeightInPixels * 4;
     If getCode(FcellLayout.D5) <> 'NONE' Then Grid.DefaultRowHeight := fontHeightInPixels * 5;
     If getCode(FcellLayout.D6) <> 'NONE' Then Grid.DefaultRowHeight := fontHeightInPixels * 6;
     If getCode(FcellLayout.D7) <> 'NONE' Then Grid.DefaultRowHeight := fontHeightInPixels * 7;
     If getCode(FcellLayout.D8) <> 'NONE' Then Grid.DefaultRowHeight := fontHeightInPixels * 8;
     End;
     // Przedmiot (tab 5) stacks up to 5 classes per cell (see DrawSubjectMulti) - the D1..D8
     // line-count above is calibrated for ONE class's info-lines (Lecturer/Group/Room views)
     // and is normally far too short for this tab, silently hiding all content in the cell.
     If TabViewType.TabIndex = 5 Then Grid.DefaultRowHeight := fontHeightInPixels * 5;
     FcellLayout.ForcedCellHeight.Position := Grid.DefaultRowHeight;
   end;

  grid.ColWidths[0] := Grid.ColWidths[1];
  grid.FixedRows    := 0;
  //aviod error "Fixed column count must be less than column count"
  if grid.ColCount >=2 then
    grid.FixedCols    := 2;

 //autoExpandSelection:hide rows
 for i := 1 to grid.RowCount-1 do begin
   convertGrid.ColRowToDate(AObjectId, TS,Zajecia,1,i);
   if zajecia >0 then 
     if gridHiddenRows[zajecia]
         then Grid.RowHeights[i] := Grid.DefaultRowHeight div 4;       
 end;

 LprofileObjectNameL.Font.Style   := LprofileObjectNameL.Font.Style - [fsBold];
 LprofileObjectNameG.Font.Style   := LprofileObjectNameG.Font.Style - [fsBold];
 BRescat0.Font.Style := BRescat0.Font.Style - [fsBold];
 BRescat1.Font.Style := BRescat1.Font.Style - [fsBold];

 If TabViewType.TabIndex = 0 Then LprofileObjectNameL.Font.Style   := LprofileObjectNameL.Font.Style + [fsBold];;
 If TabViewType.TabIndex = 1 Then LprofileObjectNameG.Font.Style   := LprofileObjectNameG.Font.Style + [fsBold];
 If TabViewType.TabIndex = 2 Then BRescat0.Font.Style := BRescat0.Font.Style + [fsBold];
 If TabViewType.TabIndex = 3 Then BRescat1.Font.Style := BRescat1.Font.Style + [fsBold];

 If isBlank(conPeriod.Text)                                    Then Begin SetButtons(False); Exit; End;
 If TabViewType.TabIndex = -1                                Then Begin SetButtons(False); Exit; End;
 If (TabViewType.TabIndex = 0) And (isBlank(ConLecturer.Text)) Then Begin SetButtons(False); Exit; End;
 If (TabViewType.TabIndex = 1) And (isBlank(ConGroup.Text))    Then Begin SetButtons(False); Exit; End;
 If (TabViewType.TabIndex = 2) And (isBlank(conResCat0.Text))  Then Begin SetButtons(False); Exit; End;
 If (TabViewType.TabIndex = 3) And (isBlank(CONResCat1.Text))  Then Begin SetButtons(False); Exit; End;
 If (TabViewType.TabIndex = 5) And (isBlank(ConSubject.Text))   Then Begin SetButtons(False); Exit; End;
 SetButtons(True);

 refreshGridAndLegend;
 finally
   LockWindowUpdate(0);
   Self.Refresh;
 end;
end;

Procedure TFMain.BuildCalendar (triggeredObject : String);
var  colCnt, rowCnt : integer;
     rId : string;
     rName : string;

  // 2026-11: dane potrzebne do narysowania siatki wczytane przed rysowaniem: zajêtoœæ (wolne terminy, preferowane
  // terminy) i zajêcia bie¿¹cego obiektu. Wczeœniej wczytywa³a je dopiero pierwsza rysowana komórka - siatka stawa³a
  // po pierwszej kropce zajêtoœci, a potem rysowa³a siê widocznie z góry na dó³. Warunki takie jak w GridDrawCell.
  procedure preloadGridData;
  var TS : TTimeStamp;
      st : integer;
      cl : TClass_;
  begin
    if TabViewType.TabIndex >= 4 then exit;
    if seeAvailOn or plan2Selected or ShowFreeTermsL.Checked or ShowFreeTermsG.Checked or ShowFreeTermsR.Checked or ShowFreeTermsResCat1.Checked or (FavSelected.Checked) or (FavAll.Checked) then
      if not BusyClassesCache.Valid then BusyClassesCache._LoadPeriod( StrToInt(NVL(conPeriod.text,'-1')) );
    // zajêcia obiektu: pierwszy dzieñ bufora, pierwsza godzina - wczytuje do pamiêci ca³y okres
    // (to samo zapytanie co w ccLoadPeriod, tak¿e dla zakresu dat CustomdateRange - pierwszy dzieñ = FirstDay bufora)
    Dmodule.SingleValue(dmodule.CustomdateRange('SELECT TO_CHAR(DATE_FROM,''YYYY/MM/DD''),TO_CHAR(DATE_TO,''YYYY/MM/DD''), date_to-date_from, DATE_FROM, HOURS_PER_DAY FROM PERIODS WHERE ID='+conPeriod.TEXT));
    if Dmodule.QWork.Fields[4].AsInteger < 1 then exit;
    TS.Date := DateTimeToTimeStamp(Dmodule.QWork.Fields[3].AsDateTime).Date;
    TS.Time := 0;
    Case TabViewType.TabIndex Of
      0: ClassByLecturerCaches.LGetClass(TS, 1, ConLecturer.Text, st, cl);
      1: ClassByGroupCaches.GetClass   (TS, 1, ExtractWord(1, ConGroup.Text,   [';']), st, cl);
      2: ClassByRoomCaches.GetClass    (TS, 1, ExtractWord(1, conResCat0.Text, [';']), st, cl);
      3: ClassByResCat1Caches.GetClass (TS, 1, ExtractWord(1, CONResCat1.Text, [';']), st, cl);
    end;
  end;

Begin
  if not canShow Then exit;
  if not CanBuildCalendar then exit;
  Cursor := crHourGlass;
  suppressCounterRefresh := true; //2026-07: BuildCalendar runs on mere cell-click/resource-selection navigation - refreshPanels below (direct + via RefreshGrid) must not requery Podsumowanie godzin
  try

  if instr('L#G#R',triggeredObject)<>0 then begin
    Case TabViewType.TabIndex Of
      0:With DModule do begin rId := ExtractWord(1, ConLecturer.Text,  [';']); UpsertRecentlyUsed(rId,'L');   end;
      1:With DModule do begin rId := ExtractWord(1, ConGroup.Text,  [';']);    UpsertRecentlyUsed(rId,'G');   end;
      2:With DModule do begin rId := ExtractWord(1, conResCat0.Text,  [';']);  UpsertRecentlyUsed(rId,'R');  end;
      3:With DModule do begin rId := ExtractWord(1, conResCat1.Text,  [';']);  UpsertRecentlyUsed(rId,'R');  end;
      4:begin self.Caption := 'Edycja kalendarza dni wolnych'+', Plansoft.org'; end;
    end;
  end;

  Case TabViewType.TabIndex Of
    0:With DModule do begin rName := ExtractWord(1, ConLecturer_value.Text,  [';']);  self.Caption := rname;  end;
    1:With DModule do begin rName := ExtractWord(1, ConGroup_value.Text,  [';']);  self.Caption := rname;  end;
    2:With DModule do begin rName := ExtractWord(1, conResCat0_value.Text,  [';']);  self.Caption := rname; end;
    3:With DModule do begin rName := ExtractWord(1, conResCat1_value.Text,  [';']);  self.Caption := rname; end;
    5:With DModule do begin rName := ExtractWord(1, CONSUBJECT_value.Text,  [';']);  self.Caption := rname; end;
    4:begin self.Caption := 'Edycja kalendarza dni wolnych'; end;
  end;

  refreshPanels;

  If isBlank(conPeriod.TEXT) Then begin
    GridPanel.Visible := False;
    Exit;
  End;

  If conPeriod.TEXT <> LastValidatedPeriodId Then Begin
    If Dmodule.SingleValue('SELECT COUNT(1) FROM PERIODS WHERE ID='+conPeriod.TEXT) <> '1' Then Begin
      conPeriod.TEXT := '';
      Exit;
    End;
    LastValidatedPeriodId := conPeriod.TEXT;
  End;

  preloadGridData;

  TabViewType.Tabs[0] := fprogramsettings.profileObjectNameL.text+' '+ExtractWord(1, ConLecturer_value.Text,  [';']);
  TabViewType.Tabs[1] := fprogramsettings.profileObjectNameG.text+' '+ExtractWord(1, ConGroup_value.Text   ,  [';']);
  TabViewType.Tabs[2] := dmodule.pResCatName0+' '+ExtractWord(1, conResCat0_value.Text ,  [';']);
  TabViewType.Tabs[3] := dmodule.pResCatName1+' '+ExtractWord(1, CONResCat1_value.Text ,  [';']);
  TabViewType.Tabs[5] := fprogramsettings.profileObjectNameC1.text+' '+ExtractWord(1, CONSUBJECT_value.Text ,  [';']);

  // okres tygodniowy w uk³adzie wyk³adowcy / grupy / sali: ka¿dy wybrany obiekt w osobnej kolumnie, w kolejnoœci z pola wyboru
  convertGrid.setWeekObjects('', '');
  if FSettings.WeeklyView.Checked then
    Case TabViewType.TabIndex Of
      0: convertGrid.setWeekObjects(ConLecturer.Text, ConLecturer_value.Text);
      1: convertGrid.setWeekObjects(ConGroup.Text,    ConGroup_value.Text);
      2: convertGrid.setWeekObjects(conResCat0.Text,  conResCat0_value.Text);
      3: convertGrid.setWeekObjects(conResCat1.Text,  conResCat1_value.Text);
    end;
  convertGrid.setupGrid (conPeriod.text, TabViewType.TabIndex, colCnt, rowCnt);
  // obiekty w kolumnach: tytu³ zak³adki i okna z wszystkimi wybranymi obiektami (powy¿ej ustawiono tylko pierwszy)
  if convertGrid.convertMode = ConvWeekObjects then begin
    rName := convertGrid.weekObjectNames(', ');
    self.Caption := rName;
    Case TabViewType.TabIndex Of
      0: TabViewType.Tabs[0] := fprogramsettings.profileObjectNameLs.text+' '+rName;
      1: TabViewType.Tabs[1] := fprogramsettings.profileObjectNameGs.text+' '+rName;
      2: TabViewType.Tabs[2] := dmodule.pResCatName0+' '+rName;
      3: TabViewType.Tabs[3] := dmodule.pResCatName1+' '+rName;
    end;
  end;
  Grid.ColCount := colCnt;
  Grid.RowCount := rowCnt;

  HeaderGrid.ColCount := colCnt;

  RefreshGrid;

  finally
    suppressCounterRefresh := false;
  end;
  Cursor := crDefault;
End;

procedure TFMain.ConLecturerChange(Sender: TObject);
begin
  embedRorButtons; // "Rotuj" tylko przy kilku obiektach w polu
  BusyClassesCache.ClearCache;
  If CanShow Then Begin
   ConLecturer_value.Text := FChange(ConLecturer.text, sql_LECDESC);
   //DModule.RefreshLookupEdit(Self, TControl(Sender).Name,sql_LECNAME,'LECTURERS','');
   ClassByLecturerCaches.reset(StringToInt(conPeriod.Text), bool_NOTreloadFromDatbase);
   BuildCalendar('L');
   if TabViewType.TabIndex = 0 then refreshPanels; // 2026-12: the object of the active tab changed (double click / Rotuj / list organizer / choice) - Podsumowanie godzin must follow it (BuildCalendar suppresses its requery, as for a tab switch)
  End;
  ShowAllAnyL.Visible       := ShowFreeTermsL.Checked;
end;

procedure TFMain.ConGroupChange(Sender: TObject);
begin
  embedRorButtons; // "Rotuj" tylko przy kilku obiektach w polu
  BusyClassesCache.ClearCache;
  If CanShow Then Begin
   ConGroup_value.Text := FChange(ConGroup.text, sql_GRODESC);
   //DModule.RefreshLookupEdit(Self, TControl(Sender).Name,'NAME||''(''||abbreviation||'')''','GROUPS','');
   ClassByGroupCaches.reset(StringToInt(conPeriod.Text), bool_NOTreloadFromDatbase);
   BuildCalendar('G');
   if TabViewType.TabIndex = 1 then refreshPanels; // 2026-12: the object of the active tab changed (double click / Rotuj / list organizer / choice) - Podsumowanie godzin must follow it (BuildCalendar suppresses its requery, as for a tab switch)
  End;
  ShowAllAnyG.Visible       := ShowFreeTermsG.Checked;

end;

procedure TFMain.conResCat0Change(Sender: TObject);
begin
  embedRorButtons; // "Rotuj" tylko przy kilku obiektach w polu
  BusyClassesCache.ClearCache;
  If CanShow Then Begin
   conResCat0_value.Text := FChange(conResCat0.text,sql_ResCat0DESC);
   //DModule.RefreshLookupEdit(Self, TControl(Sender).Name,sql_ROMNAME,'ROOMS','');
   ClassByRoomCaches.reset(StringToInt(conPeriod.Text),  bool_NOTreloadFromDatbase);
   BuildCalendar('R');
   if TabViewType.TabIndex = 2 then refreshPanels; // 2026-12: the object of the active tab changed (double click / Rotuj / list organizer / choice) - Podsumowanie godzin must follow it (BuildCalendar suppresses its requery, as for a tab switch)
  End;
  ShowAllAnyResCat0.Visible       := ShowFreeTermsR.Checked;

end;

procedure TFMain.ConSubjectChange(Sender: TObject);
begin
  BusyClassesCache.ClearCache;
  If CanShow Then begin
   DModule.RefreshLookupEdit(Self, TControl(Sender).Name,'NAME||''(''||abbreviation||'')''','SUBJECTS','');
   UpsertRecentlyUsed(ExtractWord(1, TEdit(Sender).Text,  [';']),'S');
   ClassBySubjectCaches.reset(StringToInt(conPeriod.Text), bool_NOTreloadFromDatbase);
   BuildCalendar('S');
  end;
end;

//very similar to conPeriodChange but does not call  UpsertRecentlyUsed
procedure TFMain.setPeriod;
begin
  If CanShow Then Begin
   if isBlank(conPeriod.Text) then exit;
   SetVisibles;
   DeepRefreshImmediate('setPeriod');
  End;
end;

procedure TFMain.conPeriodChange(Sender: TObject);
var i : integer;
    hide_rows : string;
begin
  If CanShow Then Begin
   if isBlank(conPeriod.Text) then exit;
   //and date_to - date_from <=7 is to do not treat 2025.01.01 - 2025.12.31 as single week
   DModule.RefreshLookupEdit(Self, TControl(Sender).Name,'NAME,  case when TO_CHAR(date_from, ''IW'') =  TO_CHAR(date_to, ''IW'') and date_to - date_from <=7  then ''yes'' else ''no'' end as one_week_flag, ATTRIBS_15 HIDE_ROWS,ATTRIBS_14 GRID_LABELS,ATTRIBS_13 WEEK_VISIBILITY','PERIODS','');
   SetVisibles;

  //autoExpandSelection:setup
  hide_rows := Dmodule.QWork.Fields[2].AsString;
  if hide_rows='' then hide_rows := '+';
  while length(hide_rows) < 120 do
   hide_rows := hide_rows + hide_rows;
  for i := 1 to dm.maxHours do begin
    gridHiddenRows[i] := hide_rows[i]='-';
    gridCustomLabels[i] :=  Copy(extractWord(i, Dmodule.QWork.Fields[3].AsString, [',']),1,20);
  end;

  //hiding weeks in the grid (see OmitWeeks in UUtilities.pas): PERIODS.ATTRIBS_13, same convention as ATTRIBS_15/hide_rows above
  week_visibility := Dmodule.QWork.Fields[4].AsString;
  if week_visibility='' then week_visibility := '+';
  while length(week_visibility) < 120 do
   week_visibility := week_visibility + week_visibility;

   FSettings.WeeklyView.Checked := Dmodule.QWork.Fields[1].AsString {one_week_flag} ='yes';
   SetVisibles; // EditPeriod / << >> zale¿¹ od WeeklyView
   syncWeeks.invalidate;    // inny okres - inne tygodnie do synchronizacji
   currSelectedArea := ''; // tmp_selected_dates dotycz¹ dat poprzedniego okresu

   //invalid period id, deleted period?
   If isBlank(CONPERIOD_VALUE.Text) then begin conPeriod.Text :=''; exit; end;
   PeriodHolidaysReadOnly := isReadOnlyAccess('PERIODS', conPeriod.Text);

   UpsertRecentlyUsed(ExtractWord(1, conPeriod.text,  [';']),'P');  //TEdit(Sender).Text
   DeepRefreshDelayed;
  End;
end;

Procedure TFMain.SetVisibles;
Begin
  LprofileObjectNameL.Visible    := not isBlank(conPeriod.Text);
  ConLecturer_value.Visible      := not isBlank(conPeriod.Text);
  SelectL.Visible                := not isBlank(conPeriod.Text);
  LprofileObjectNameG.Visible    := not isBlank(conPeriod.Text);
  ConGroup_value.Visible         := not isBlank(conPeriod.Text);
  SelectG.Visible                := not isBlank(conPeriod.Text);
  BRescat0.Visible               := not isBlank(conPeriod.Text);
  conResCat0_value.Visible       := not isBlank(conPeriod.Text);
  SelectR.Visible                := not isBlank(conPeriod.Text);
  LprofileObjectNameC1.Visible   := not isBlank(conPeriod.Text);
  ConSubject_value.Visible       := not isBlank(conPeriod.Text);
  //BitBtnSUB.Visible              := not isBlank(conPeriod.Text);
  FcellLayout.CellColor.Visible     := not isBlank(conPeriod.Text);
  FcellLayout.selectFill.Visible   := not isBlank(conPeriod.Text);
  FcellLayout.DESCRIPTIONS.Visible := not isBlank(conPeriod.Text);
  EditPeriod.Visible                := not isBlank(conPeriod.Text) and not FSettings.WeeklyView.Checked;
  WeekDown.Visible                  := not isBlank(conPeriod.Text);
  PrevWeek.Visible                  := not isBlank(conPeriod.Text) and FSettings.WeeklyView.Checked;
  NextWeek.Visible                  := PrevWeek.Visible;
  WeekUp.Visible                    := PrevWeek.Visible;
  WeekSync.Visible                  := PrevWeek.Visible;
  layoutPeriodButtons;
  embedRorButtons; // przyciski w polach wyboru - widocznoœæ przycisku wyboru zale¿y od okresu
  LeftPanel.Invalidate;
End;

procedure TFMain.GridDrawCell(Sender: TObject; ACol, ARow: Integer;
  Rect: TRect; State: TGridDrawState);
	Var Class_ : TClass_;
    cellExcluded : Boolean;     // 2026-12: the class is a class of an excluded group (see gCellExcluded)
    cellClasses  : TClassArray; // 2026-12: Status = ClassMulti - the classes of the excluded groups
	fontHeightInPixels : integer;
	code               : shortString;
    originalRect : trect;

	Procedure DrawStriped(Var Rect : TRect; text : string);
	Var t : Integer;
      RWidth, RHeight : integer;
      partA, partB : shortString;
	Begin
	 t:=Rect.Left;
	 grid.Canvas.Pen.Color := clBlack;


    //text := '+:holiday'
    partA := Copy(text, 1, 1);
    partB := Copy(text, 3, Length(text));

   if partA = '-' then begin
  	//Procedure DrawCross(Var Rect : TRect);
  	//Begin
  	 grid.Canvas.Pen.Color := clBlack;
  	 grid.Canvas.MoveTo(Rect.Left,Rect.Top);
  	 grid.Canvas.LineTo(Rect.Right,Rect.Bottom);
  	 grid.Canvas.MoveTo(Rect.Right,Rect.Top);
  	 grid.Canvas.LineTo(Rect.Left,Rect.Bottom);
  	//End;
   end else begin
	  While t<=Rect.Right Do
	   Begin
	    grid.Canvas.MoveTo(t,Rect.Top);
	    grid.Canvas.LineTo(t,Rect.Bottom);
	    t := t + 5;
	   End;
   end;

   if partB = 'HOLIDAY' then partB := '';
	 grid.Canvas.Font.Color := clBlack;
	 RWidth := Rect.right - Rect.Left;
	 RHeight := Rect.Bottom - Rect.top;
	 grid.Canvas.TextOut(
	   Rect.Left+RWidth div 2-3
	 , Rect.Top+RHeight div 2-6
	 , partB );

	End;

	Procedure DrawEdge(Var Rect : TRect; edgeNo : integer; lineWidth : integer);
	Begin
		 {    3
		  	-----
		   |     |
		 1 |     |2
		   |     |
	  		-----
			  4    }

		 case edgeNo of
		   1:begin
			  grid.Canvas.MoveTo(Rect.Left,Rect.Top);  grid.Canvas.LineTo(Rect.Left,Rect.Bottom);
			  grid.Canvas.MoveTo(Rect.Left+lineWidth,Rect.Top);  grid.Canvas.LineTo(Rect.Left+lineWidth,Rect.Bottom);
			 end;
		   2:begin
			  grid.Canvas.MoveTo(Rect.right,Rect.Top);  grid.Canvas.LineTo(Rect.right,Rect.Bottom);
			  grid.Canvas.MoveTo(Rect.right-lineWidth,Rect.Top);  grid.Canvas.LineTo(Rect.right-lineWidth,Rect.Bottom);
			 end;
		   3:begin
			  grid.Canvas.MoveTo(Rect.Left,Rect.Top);  grid.Canvas.LineTo(Rect.right,Rect.top);
			  grid.Canvas.MoveTo(Rect.Left,Rect.Top+lineWidth);  grid.Canvas.LineTo(Rect.right,Rect.top+lineWidth);
			 end;
		   4:begin
			  grid.Canvas.MoveTo(Rect.Left,Rect.bottom);  grid.Canvas.LineTo(Rect.right,Rect.bottom);
			  grid.Canvas.MoveTo(Rect.Left,Rect.bottom-lineWidth);  grid.Canvas.LineTo(Rect.right,Rect.bottom-lineWidth);
			 end;
		 end;
	End;


	procedure DrawTriangle(var Rect : TRect; ratio : integer);
	var t : integer;
	begin
	 if ratio < 0 then grid.Canvas.Pen.Color := clred
				  else grid.Canvas.Pen.Color := clgreen;

	 for t:= 1 to round (abs(ratio) / 100)  do begin
	   grid.Canvas.MoveTo(rect.left+t+1,rect.Top+1);
	   grid.Canvas.LineTo(rect.left+1,rect.Top+t+1);
	 end;
	end;

	procedure DrawBusy(Var Rect : TRect; busyCnt : integer; color : Tcolor; bgroups : string);
	Var RWidth : integer;
		RHeight: integer;

	begin
	 grid.Canvas.Pen.Color := color;
	 grid.Canvas.Brush.Color := color;
	 RWidth := Rect.right - Rect.Left;
	 RHeight := Rect.Bottom - Rect.top;
	 grid.Canvas.Ellipse(
		  (Rect.Left+RWidth div 2-6)
		, (Rect.Top+RHeight  div  2-6)
		, (Rect.Right-RWidth  div 2+6)
		, (Rect.Bottom-RHeight  div 2+6)
	 );

    if showbgroups.Checked then
    if bgroups <>'' then
	   grid.Canvas.TextOut(
		   Rect.Left+1
		 , Rect.Top+1
		 , bgroups );

	 if busyCnt > 1 then begin
	   grid.Canvas.Font.Color := clWhite;
	   grid.Canvas.TextOut(
		   Rect.Left+RWidth div 2-3
		 , Rect.Top+RHeight div 2-6
		 , intToStr(busyCnt) );
	 end;
	end;

	Procedure DrawError(Var Rect : TRect);
	Begin
	 grid.Canvas.Pen.Color := clRed;
	 grid.Canvas.MoveTo(Rect.Left,Rect.Top);
	 grid.Canvas.LineTo(Rect.Right,Rect.Bottom);
	 grid.Canvas.MoveTo(Rect.Right,Rect.Top);
	 grid.Canvas.LineTo(Rect.Left,Rect.Bottom);
	End;

	// 2026-12 (exclusions of groups): the mark of a class of an excluded group - a grey triangle in the upper right corner
	Procedure DrawExcludedMark(R : TRect);
	Begin
	 grid.Canvas.Pen.Color   := clGray;
	 grid.Canvas.Brush.Color := clGray;
	 grid.Canvas.Brush.Style := bsSolid;
	 grid.Canvas.Polygon([Point(R.Right-9, R.Top), Point(R.Right-1, R.Top), Point(R.Right-1, R.Top+8)]);
	End;

	// 2026-12 (exclusions of groups): classes of several excluded groups at the term - grey cell, one line per class
	// (groups and subject); a class is edited after choosing it from a list (double click / edit)
	Procedure DrawExcludedMany(R : TRect; const list : TClassArray);
	Var k, h, y : Integer;
	    lineR : TRect;
	Begin
	 grid.Canvas.Brush.Color := $00E0E0E0;
	 grid.Canvas.Brush.Style := bsSolid;
	 grid.Canvas.FillRect(R);
	 grid.Canvas.Font.Color := clBlack;
	 h := grid.Canvas.TextHeight('X');
	 y := R.Top + 1;
	 For k := 0 To High(list) Do Begin
	   If y >= R.Bottom Then Break;
	   // a rectangle of this line only: TextRect with a solid brush fills the whole rectangle given - with R (the whole
	   // cell) every line erased the previous ones and only the last class was visible
	   lineR := R;
	   lineR.Top := y;
	   lineR.Bottom := y + h;
	   If lineR.Bottom > R.Bottom Then lineR.Bottom := R.Bottom;
	   grid.Canvas.TextRect(lineR, R.Left + 2, y, list[k].calc_groups + ' ' + list[k].sub_abbreviation);
	   y := y + h;
	 End;
	 DrawExcludedMark(R);
	End;

	Procedure DrawReservation(Rez : String; Var Rect : TRect);
	Var t : Integer;
	Begin
	 t:=Rect.Top;
	 grid.Canvas.Pen.Color := clSilver;

	 While t<=Rect.Bottom Do
	  Begin
	   grid.Canvas.MoveTo(Rect.Left,t);
	   grid.Canvas.LineTo(Rect.Right,t);
	   t := t + 5;
	  End;
	 grid.Canvas.TextOut(Rect.Left, Rect.Top, Rez);
	End;

	Procedure DrawAlert(var Rect : TRect);
	Begin
	 Grid.Canvas.Font.Color := clRed;
	 Grid.Canvas.Font.Style := Grid.Canvas.Font.Style + [fsBold];
	 Grid.Canvas.TextOut(Rect.Left , Rect.Top, '????');
	 Grid.Canvas.Font.Color := clBlack;
	 Grid.Canvas.Font.Style := Grid.Canvas.Font.Style - [fsBold];
	End;

    Procedure DrawRect;

                 //------------------------------------------------------
                 Procedure Generic (Counter : Integer; Colors : TColors);
                     Var w, t : Integer;
                         Top, Left : Integer;
                         ComboBoxes : Array[1..8] Of TComboBox;
                         colR, colG, colB : ShortString;
                         currText : string;
                         part, oneLineText : string;

                     procedure ColorToRGB(I : Integer);
                     Var s: ShortString;
                     Begin
                      s := IntToHex(I,6);
                      colB := Copy(S,1,2);
                      colG := Copy(S,3,2);
                      colR := Copy(S,5,2);
                     End;

                     procedure TextoutResource ( t : integer);
                     Var resourceList : string;
                     begin
                      if code = 'ALL_RES' then resourceList := Class_.CALC_ROOMS
                                          else resourceList := ucommon.getResourcesByType(code, Class_.CALC_RESCAT_IDS, Class_.CALC_ROOMS );
                      Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), resourceList );
                     end;


                 Begin // Generic
                   Grid.Canvas.Brush.Color := clWhite;
                   Grid.Canvas.FillRect(rect);
                   // for reservation show always form regardless of view settings
                   If (Class_.FOR_KIND = 'R') and (getCode(FcellLayout.CellColor)<>'F') Then Begin
                     Rect.Top    := Rect.Top    + 1;
                     Rect.Left   := Rect.Left   + 1;
                     DrawReservation(Class_.FOR_abbreviation, Rect);
                     Exit;
                   End;

                   // for non reservations do:
                   Top := Rect.Top+1; Left := Rect.Left;
                   Grid.Canvas.Brush.Color := clWhite;
                   If Counter > 0 Then
                   Begin
                     If getCode(FcellLayout.CellColor)  <> 'NONE' Then Begin
                       Rect.Top    := Rect.Top    + 1;
                       Rect.Left   := Rect.Left   + 1;
                       Rect.Bottom := Rect.Top + Round((Rect.Bottom - Rect.Top) * Class_.FILL/100);
                       W := (Rect.Right - Rect.Left) div Counter;
                       For t:=0 To Counter-1 Do Begin
                           Rect.Right := Rect.Left + W;
                           Grid.Canvas.Brush.Color := Colors[t];
                           //
                           ColorToRGB ( Colors[t] );
                           if (colR < '80') and ( colG < '80') and ( colB < '80')
                             then Grid.Canvas.Font.Color := clWhite
                             else Grid.Canvas.Font.Color := clBlack;
                           //
                           Grid.Canvas.FillRect(Rect);
                           Rect.Left := Rect.Left + W;
                       End;
                     End;
                   End
                   Else DrawAlert(Rect);

                   Grid.Canvas.Pen.Color := clWhite;

                   //Grid.Canvas.Font.Size := -7;
                   ComboBoxes[1] := FcellLayout.D1;
                   ComboBoxes[2] := FcellLayout.D2;
                   ComboBoxes[3] := FcellLayout.D3;
                   ComboBoxes[4] := FcellLayout.D4;
                   ComboBoxes[5] := FcellLayout.D5;
                   ComboBoxes[6] := FcellLayout.D6;
                   ComboBoxes[7] := FcellLayout.D7;
                   ComboBoxes[8] := FcellLayout.D8;

                   fontHeightInPixels := grid.Canvas.TextHeight('X');

                   currText := '';
                   oneLineText := '';

                    For t := 1 To 5 Do begin
                     code := getCode(ComboBoxes[t]);
                     part := '';
                     if  code= 'NONE'       then {}                                                                              else
                     if  code= 'L'          then part := Class_.CALC_LECTURERS                                  else
                     if  code= 'L+'         then part :=  LecToNames (Class_.calc_lec_ids)                       else
                     if  code= 'G'          then part := Class_.CALC_GROUPS                                      else
                     if  code= 'S'          then part :=  Class_.SUB_abbreviation                                 else
                     if  code= 'F'          then part :=  Class_.FOR_abbreviation                                 else
                     if  code= 'SF'         then part :=  Class_.SUB_abbreviation+'('+Class_.FOR_abbreviation+')' else
                     if  code= 'SF+'        then part :=  Class_.sub_name+'('+Class_.FOR_abbreviation+')' else
                     if  code= 'OWNER'      then part :=  Class_.Owner                                            else
                     if  code= 'CREATED_BY' then part :=  Class_.Created_by                                       else
                     if  code= 'DESC1'      then part :=  Class_.desc1                                            else
                     if  code= 'DESC2'      then part :=  Class_.desc2                                            else
                     if  code= 'DESC3'      then part :=  Class_.desc3                                            else
                     if  code= 'DESC4'      then part :=  Class_.desc4                                            else
                     if  code= 'ALL_RES'    then part :=  Class_.CALC_ROOMS  else
                     part := ucommon.getResourcesByType(code, Class_.CALC_RESCAT_IDS, Class_.CALC_ROOMS );
                     currText := currText + part;
                     if part <> '' then oneLineText := iif(oneLineText = '', part, oneLineText + ' - ' + part);
                   end;

                   //2026-11: compare with the left neighbour (if visible), not with the previously painted cell -
                   //when a single cell is repainted (e.g. after a click) the previously painted cell is a different one
                   setCellText(acol, arow, currText);
                   if (FCellLayout.HideTheSameDesc.Checked) and (acol - 1 >= Grid.LeftCol) and (currText = getCellText(acol - 1, arow)) then
                   begin
                    //Grid.Canvas.TextOut(Left, Top+((1-1)*fontHeightInPixels), inttostr(acol) + inttostr(arow) + currText + ':' + PriorText  )
                   end
                   else
                   if FCellLayout.OneLineDesc.Checked then
                     Grid.Canvas.TextOut(Left, Top, oneLineText)
                   else
                   For t := 1 To 5 Do begin
                     code := getCode(ComboBoxes[t]);
                     if  code= 'NONE'       then {}                                                                                                                 else
                     if  code= 'L'          then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.CALC_LECTURERS )                                  else
                     if  code= 'L+'         then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), LecToNames (Class_.calc_lec_ids)  )                      else
                     if  code= 'G'          then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.CALC_GROUPS )                                     else
                     if  code= 'S'          then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.SUB_abbreviation )                                else
                     if  code= 'F'          then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.FOR_abbreviation )                                else
                     if  code= 'SF'         then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.SUB_abbreviation+'('+Class_.FOR_abbreviation+')') else
                     if  code= 'SF+'        then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.sub_name+'('+Class_.FOR_abbreviation+')') else
                     if  code= 'OWNER'      then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.Owner )                                           else
                     if  code= 'CREATED_BY' then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.Created_by )                                      else
                     if  code= 'DESC1'      then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.desc1 )                                           else
                     if  code= 'DESC2'      then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.desc2 )                                           else
                     if  code= 'DESC3'      then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.desc3 )                                           else
                     if  code= 'DESC4'      then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.desc4 )                                           else
                     if  code= 'ALL_RES'    then Grid.Canvas.TextOut(Left, Top+((T-1)*fontHeightInPixels), Class_.CALC_ROOMS )
                     else TextOutResource (t);
                   end;


                   PriorText := currText;
                   PriorCol := acol;
                   PriorRow := arow;
                 End; // Generic

                 Var Colors : TColors;

                 //------------------------------------------------------
                 procedure DrawL;
                 Var Count,t : Integer;
                  begin
                   Count := WordCount(Class_.CALC_LEC_IDS, [';']);
                   If Count > maxInClass Then Count := maxInClass;
                   For t := 1 To Count Do Colors[t-1] := dmodule.LecturerGetColour(ExtractWord(t,Class_.CALC_LEC_IDS, [';']));
                   Generic(Count, Colors);
                  end;

                 //------------------------------------------------------
                 procedure DrawG;
                 Var Count,t : Integer;
                  begin
                   Count := WordCount(Class_.CALC_GRO_IDS, [';']);
                   If Count > maxInClass Then Count := maxInClass;
                   For t := 1 To Count Do  begin
                     Colors[t-1] := dmodule.GroupGetColour(ExtractWord(t,Class_.CALC_GRO_IDS, [';']));
                   end;
                   Generic(Count, Colors);
                  end;

                 //------------------------------------------------------
                 procedure DrawR;
                 Var Count,t : Integer;
                     resourceIdList : string;
                 begin
                   if code = 'ALL_RES' then resourceIdList := Class_.CALC_ROM_IDS
                                       else resourceIdList := ucommon.getResourcesByType(code, Class_.CALC_RESCAT_IDS, Class_.CALC_ROM_IDS );
                   Count := WordCount(resourceIdList, [';']);
                   If Count > maxInClass Then Count := maxInClass;
                   For t := 1 To Count Do Colors[t-1] := dmodule.RoomGetColour(ExtractWord(t,resourceIdList, [';']));
                   Generic(Count, Colors);
                 end;

                 //------------------------------------------------------
                 procedure DrawDesc;
                 begin
                   if code = 'DESC1' then begin if not isBlank(Class_.desc1) then Colors[0] := clRed else Colors[0] := clSilver; end;
                   if code = 'DESC2' then begin if not isBlank(Class_.desc2) then Colors[0] := clRed else Colors[0] := clSilver; end;
                   if code = 'DESC3' then begin if not isBlank(Class_.desc3) then Colors[0] := clRed else Colors[0] := clSilver; end;
                   if code = 'DESC4' then begin if not isBlank(Class_.desc4) then Colors[0] := clRed else Colors[0] := clSilver; end;
                   Generic(1, Colors);
                 end;

                 //------------------------------------------------------
                 procedure DrawS;
                  begin
                   Colors[0] := Class_.SUB_COLOUR;
                   Generic(1, Colors);
                  end;

                 //------------------------------------------------------
                 procedure DrawF;
                  begin
                   Colors[0] := Class_.FOR_COLOUR;
                   Generic(1, Colors);
                  end;

                 //------------------------------------------------------
                 procedure DrawOwner;
                  begin
                   Colors[0] := Class_.OWNER_COLOUR;
                   Generic(1, Colors);
                  end;

                 //------------------------------------------------------
                 procedure DrawCreatedBy;
                  begin
                   Colors[0] := Class_.CREATOR_COLOUR;
                   Generic(1, Colors);
                  end;

                 //------------------------------------------------------
                 procedure DrawClass;
                 begin
                   Colors[0] := Class_.CLASS_COLOUR;
                   Generic(1, Colors);
                 end;

                 //------------------------------------------------------
                 procedure DrawEmpty;
                 begin
                   Generic(1, Colors);
                 end;

                 //------------------------------------------------------
                 Procedure DrawSuppressionH(Var Rect : TRect);
                 Var t : Integer;
                 Begin
                  t:=Rect.Top;
                  Grid.Canvas.Pen.Color := clWhite;

                  While t<=Rect.Bottom Do
                   Begin
                    Grid.Canvas.MoveTo(Rect.Left,t);
                    Grid.Canvas.LineTo(Rect.Right,t);
                    t := t + 3;
                   End;
                 End;

                 //------------------------------------------------------
                 Procedure DrawSuppressionV(Var Rect : TRect);
                 Var t : Integer;
                 Begin
                  t:=Rect.Left;
                  Grid.Canvas.Pen.Color := clWhite;

                  While t<=Rect.Right Do
                   Begin
                    Grid.Canvas.MoveTo(t,Rect.top);
                    Grid.Canvas.LineTo(t,Rect.bottom);
                    t := t + 3;
                   End;
                 End;

    //draw rect
    Begin
      code := getCode(FcellLayout.CellColor);
      if code = 'L'          then DrawL         else
      if code = 'G'          then DrawG         else
      if code = 'S'          then DrawS         else
      if code = 'F'          then DrawF         else
      if code = 'OWNER'      then DrawOwner     else
      if code = 'CREATED_BY' then DrawCreatedBy else
      if code = 'CLASS'      then DrawClass     else
      if code = 'DESC1'      then DrawDesc{red color for description} else
      if code = 'DESC2'      then DrawDesc{red color for description} else
      if code = 'DESC3'      then DrawDesc{red color for description} else
      if code = 'DESC4'      then DrawDesc{red color for description} else
      if code = 'NONE'       then DrawEmpty     else
      if code = 'ALL_RES'    then DrawR         else DrawR;

      if DrawSuppressionS.Checked then
      if not isBlank(CONSUBJECT.Text) then
          if (intToStr(class_.sub_id) <> CONSUBJECT.Text) then begin
              DrawSuppressionH(originalRect);
              DrawSuppressionV(originalRect);
          end;

      if DrawSuppressionF.Checked then
      if not isBlank(CONFORM.Text) then
          if (intToStr(class_.for_id) <> CONFORM.Text) then begin
              DrawSuppressionH(originalRect);
              DrawSuppressionV(originalRect);
          end;

    //draw rect
    End;

  Var Status : Integer;

   function GetColor(const S: string): TColor;
   begin
    if S = '[W]' then
      Result := clYellow
    else if S = '[G]' then
      Result := RGB(255, 128, 128)  //A lighter red, with more white mixed in
    else if S = '[S]' then
      Result := RGB(192, 0, 0) //A middle red tone, slightly darker
    else if S = '[P]' then
      Result := RGB(128, 0, 255) //2026-11: Plan2 - only the selected study plan item (source "Plan")
    else
      Result := clRed;
   end;

	 Procedure BusyClasses;
	  var out_isbusy  : boolean;
		  out_busyCnt : integer;
		  out_claIds : string;
      out_bgroups : string;
		  out_ratio   : integer;
		  out_hints   : string;
	 Begin
     out_ratio := 0;
	   if seeAvailOn or plan2Selected or ShowFreeTermsL.Checked or ShowFreeTermsG.Checked or ShowFreeTermsR.Checked or ShowFreeTermsResCat1.Checked or ( (FavSelected.Checked) or (FavAll.Checked) ) then begin
     	   BusyClassesCache.IsBusy(TS, Zajecia, out_isbusy, out_busyCnt, out_ratio, out_claids, out_bgroups, AObjectId); // 2026-12: the object of the column

		     if out_isbusy Then begin
            DrawBusy(Rect, out_busyCnt, GetColor(Copy(out_claids, 1, 3)), out_bgroups );
         end;
     end;
	   if (FavSelected.Checked) or (FavAll.Checked) then begin
	     BusyClassesCache.GetHints(TS, Zajecia, AObjectId, out_ratio, out_hints);
	     if out_ratio <> 0 then DrawTriangle(Rect, out_ratio);
	   end;
	 End;

	 function iif( c : boolean; w1 : string; w2 : string) : string;
	 begin
	  if c then result := w1 else result := w2;
	 end;

	 Procedure drawReservationsCalendar;
   var resType : string;
	 Begin
    resType := ReservationsCache.IsReserved(TS, Zajecia);
	  If resType<>'' Then DrawStriped(Rect, resType);
	 End;

	 // Przedmiot (subject) view: a cell can hold several parallel classes, so this bypasses
	 // DrawRect/Generic entirely (those assume exactly one Class_ per cell) and draws its own
	 // compact stacked list instead - up to 5 short lines, then an ellipsis line if there are more.
	 // Both the per-line color and the per-line text are still driven by FCellLayout (CellColor / D1-D5),
	 // exactly like the single-class tabs - just resolved once per class instead of once per cell,
	 // and collapsed to a single representative color/line instead of Generic's multi-segment/multi-row layout.
	 Procedure DrawSubjectMulti;
   Var classList : TClassArray;
       n, shown, lineH, rowOffset : Integer;
       lineY : Integer;
       lineText : string;
       lineColor : TColor;
       lineRect : TRect;
       hex : ShortString;
       isDark : Boolean;
       colorCode : shortString;

     Function GetLineColor(const pClass : TClass_) : TColor;
     Var resourceIdList : string;
     Begin
       If colorCode = 'NONE' Then Begin Result := clWhite; Exit; End;
       If colorCode = 'L' Then Begin
         If pClass.CALC_LEC_IDS <> '' Then Result := dmodule.LecturerGetColour(ExtractWord(1, pClass.CALC_LEC_IDS, [';'])) Else Result := clWhite;
       End
       Else If colorCode = 'G' Then Begin
         If pClass.CALC_GRO_IDS <> '' Then Result := dmodule.GroupGetColour(ExtractWord(1, pClass.CALC_GRO_IDS, [';'])) Else Result := clWhite;
       End
       Else If colorCode = 'S'          Then Result := pClass.SUB_COLOUR
       Else If colorCode = 'F'          Then Result := pClass.FOR_COLOUR
       Else If colorCode = 'OWNER'      Then Result := pClass.OWNER_COLOUR
       Else If colorCode = 'CREATED_BY' Then Result := pClass.CREATOR_COLOUR
       Else If colorCode = 'CLASS'      Then Result := pClass.CLASS_COLOUR
       Else If colorCode = 'DESC1'      Then Begin If not isBlank(pClass.desc1) Then Result := clRed Else Result := clSilver; End
       Else If colorCode = 'DESC2'      Then Begin If not isBlank(pClass.desc2) Then Result := clRed Else Result := clSilver; End
       Else If colorCode = 'DESC3'      Then Begin If not isBlank(pClass.desc3) Then Result := clRed Else Result := clSilver; End
       Else If colorCode = 'DESC4'      Then Begin If not isBlank(pClass.desc4) Then Result := clRed Else Result := clSilver; End
       Else If colorCode = 'ALL_RES'    Then Begin
         If pClass.CALC_ROM_IDS <> '' Then Result := dmodule.RoomGetColour(ExtractWord(1, pClass.CALC_ROM_IDS, [';'])) Else Result := clWhite;
       End
       Else Begin
         resourceIdList := ucommon.getResourcesByType(colorCode, pClass.CALC_RESCAT_IDS, pClass.CALC_ROM_IDS);
         If resourceIdList <> '' Then Result := dmodule.RoomGetColour(ExtractWord(1, resourceIdList, [';'])) Else Result := clWhite;
       End;
     End;

     Function GetLineText(const pClass : TClass_) : string;
     Var t : Integer;
         slotCode : shortString;
         ComboBoxes : Array[1..8] Of TComboBox;
         part : string;
     Begin
       ComboBoxes[1] := FcellLayout.D1;
       ComboBoxes[2] := FcellLayout.D2;
       ComboBoxes[3] := FcellLayout.D3;
       ComboBoxes[4] := FcellLayout.D4;
       ComboBoxes[5] := FcellLayout.D5;
       ComboBoxes[6] := FcellLayout.D6;
       ComboBoxes[7] := FcellLayout.D7;
       ComboBoxes[8] := FcellLayout.D8;

       Result := '';
       For t := 1 To 5 Do Begin
         slotCode := getCode(ComboBoxes[t]);
         part := '';
         If     slotCode = 'NONE'       Then part := ''
         Else If slotCode = 'L'          Then part := pClass.CALC_LECTURERS
         Else If slotCode = 'L+'         Then part := LecToNames(pClass.calc_lec_ids)
         Else If slotCode = 'G'          Then part := pClass.CALC_GROUPS
         Else If slotCode = 'S'          Then part := pClass.SUB_abbreviation
         Else If slotCode = 'F'          Then part := pClass.FOR_abbreviation
         Else If slotCode = 'SF'         Then part := pClass.SUB_abbreviation+'('+pClass.FOR_abbreviation+')'
         Else If slotCode = 'SF+'        Then part := pClass.sub_name+'('+pClass.FOR_abbreviation+')'
         Else If slotCode = 'OWNER'      Then part := pClass.Owner
         Else If slotCode = 'CREATED_BY' Then part := pClass.Created_by
         Else If slotCode = 'DESC1'      Then part := pClass.desc1
         Else If slotCode = 'DESC2'      Then part := pClass.desc2
         Else If slotCode = 'DESC3'      Then part := pClass.desc3
         Else If slotCode = 'DESC4'      Then part := pClass.desc4
         Else If slotCode = 'ALL_RES'    Then part := pClass.CALC_ROOMS
         Else part := ucommon.getResourcesByType(slotCode, pClass.CALC_RESCAT_IDS, pClass.CALC_ROOMS);

         If part <> '' Then Begin
           If Result <> '' Then Result := Result + '  ';
           Result := Result + part;
         End;
       End;
     End;

	 Begin
    classList := ClassBySubjectCaches.GetClasses(TS, Zajecia, StrToInt(conPeriod.Text), ConSubject.Text);
    if Length(classList) = 0 then Exit;

    colorCode := getCode(FcellLayout.CellColor);

    Grid.Canvas.Brush.Color := clWhite;
    Grid.Canvas.FillRect(Rect);

    lineH := Grid.Canvas.TextHeight('X');
    shown := Length(classList);
    if shown > 5 then shown := 5;

    // put the "there's more" marker FIRST, not last, so a long list is obvious at a glance
    // instead of only after scanning past all 5 shown entries
    rowOffset := 0;
    if Length(classList) > 5 then begin
      rowOffset := 1;
      lineY := Rect.Top + 1;
      if lineY + lineH <= Rect.Bottom then begin
        Grid.Canvas.Font.Color := clBlack;
        Grid.Canvas.Brush.Style := bsClear;
        Grid.Canvas.TextOut(Rect.Left+2, lineY, '...');
        Grid.Canvas.Brush.Style := bsSolid;
      end;
    end;

    for n := 0 to shown-1 do begin
      lineColor := GetLineColor(classList[n]);

      lineY := Rect.Top + 1 + (n+rowOffset)*lineH;
      if lineY + lineH > Rect.Bottom then break;

      lineRect.Left   := Rect.Left+1;
      lineRect.Right  := Rect.Right-1;
      lineRect.Top    := lineY;
      lineRect.Bottom := lineY+lineH;
      Grid.Canvas.Brush.Color := lineColor;
      Grid.Canvas.FillRect(lineRect);

      lineText := GetLineText(classList[n]);

      hex := IntToHex(lineColor, 6);
      isDark := (Copy(hex,5,2) < '80') and (Copy(hex,3,2) < '80') and (Copy(hex,1,2) < '80');
      if isDark then Grid.Canvas.Font.Color := clWhite else Grid.Canvas.Font.Color := clBlack;

      Grid.Canvas.Brush.Style := bsClear;
      Grid.Canvas.TextOut(lineRect.Left+1, lineRect.Top, lineText);
      Grid.Canvas.Brush.Style := bsSolid;
    end;
	 End;

//----------------------GridDrawCell
begin
   grid.Canvas.Font.Assign( gridFont.Font );

   originalRect :=  Rect;
   If Not CanShow Then Exit;

   If isBlank(conPeriod.Text) Then Begin
      GridPanel.Visible := False;
      Exit;
   End;


   Case convertGrid.ColRowToDate(AObjectId, TS, Zajecia, ACol, ARow) Of
    //ConvDayOfWeek:   If Zajecia=0 Then Grid.Canvas.TextOut(1+Rect.Left,1+Rect.Top,NumToDayOfWeek(ARow div (ConvertDateColRow.MaxIloscGodzin+1))+DateTimeToStr(TimeStampToDateTime(TS)));
    ConvDayOfWeek   :begin
                       if (ARow>0) and (ARow >=grid.Selection.Top) and (ARow <= grid.Selection.Bottom ) then HighLight (grid, Rect);
                       if TS.Date<>-1 then if Zajecia=0 then Grid.Canvas.TextOut(1+Rect.Left,1+Rect.Top,ShortDayNames[DayOfWeek(TimeStampToDateTime(TS))]);

                       //to do:
                       //    - za czeste odswiezanie (moze odswiezaj tylko gdy zmienie sie aktywna komorka?)
                       //    - zaznaczaj takze gdy nie uzywasz klawiatury

                     end;
    ConvNumeryZajec :begin
                       if  (ARow>0) and (ARow >=grid.Selection.Top) and (ARow <= grid.Selection.Bottom ) then HighLight (grid, Rect);
                       if Zajecia<>0 then
                         if gridHiddenRows[zajecia]=false then
                           Grid.Canvas.TextOut(1+Rect.Left,1+Rect.Top,gridDefinition.getLabel(Zajecia));
                     end;
    convOutOfRange  :begin Grid.Canvas.Brush.Color := clMenu; Grid.Canvas.FillRect(Rect); DrawCross(grid, Rect); End;
    ConvHeader      :begin
                       Grid.Canvas.Brush.Color := clMenu;
                       Grid.Canvas.FillRect(Rect);
                       if  (ACol>0) and (ACol >=grid.Selection.Left) and (ACol <= grid.Selection.Right ) then HighLight (grid, Rect);


                       Grid.Canvas.TextOut(1+Rect.Left,1+Rect.Top
                         , iif(FSettings.WeeklyView.Checked, '', GetDate(TS.Date))
                       );


                     End;
    ConvClass:
     Begin
      setCellText(ACol, ARow, ''); //2026-11: no text unless Generic draws one (see "Ukryj takie same opisy")
      If TabViewType.TabIndex<4 Then BusyClasses;
      cellExcluded := false;
      cellClasses  := nil;

      Case TabViewType.TabIndex Of
       0: Begin ClassByLecturerCaches.LGetClass(TS, Zajecia, iif(AObjectId = -1, ConLecturer.Text, intToStr(AObjectId)), Status, Class_);
                cellExcluded := gCellExcluded; cellClasses := gCellClasses; // 2026-12
                drawReservationsCalendar; End;
       1: Begin ClassByGroupCaches.GetClass   (TS, Zajecia, iif(AObjectId = -1, ExtractWord(1,ConGroup.Text   ,[';']), intToStr(AObjectId)), Status, Class_);
                cellExcluded := gCellExcluded; cellClasses := gCellClasses; // before anything else reads a cache
                drawReservationsCalendar;
          End;
       2: Begin ClassByRoomCaches.GetClass    (TS, Zajecia, iif(AObjectId = -1, ExtractWord(1,conResCat0.Text ,[';']), intToStr(AObjectId)), Status, Class_);
                cellExcluded := gCellExcluded; cellClasses := gCellClasses; // 2026-12
                drawReservationsCalendar; End;
       3: Begin ClassByResCat1Caches.GetClass (TS, Zajecia, iif(AObjectId = -1, ExtractWord(1,CONResCat1.Text ,[';']), intToStr(AObjectId)), Status, Class_);
                cellExcluded := gCellExcluded; cellClasses := gCellClasses; // 2026-12
                drawReservationsCalendar; End;
       4: drawReservationsCalendar;
       5: DrawSubjectMulti;
      End;

      If (TabViewType.TabIndex = 0) or (TabViewType.TabIndex = 1) or (TabViewType.TabIndex = 2) or (TabViewType.TabIndex = 3)
      Then
      Case Status Of
       ClassNotFound : Begin End;
       ClassFound    : Begin DrawRect; If cellExcluded Then DrawExcludedMark(originalRect); End;
       ClassError    : DrawError(Rect);
       ClassMulti    : DrawExcludedMany(originalRect, cellClasses);
      End;
     End;
   End;

   //show selection
   if (acol >= GridSelectionLeft) and (acol <= GridSelectionRight) and (arow >= GridSelectionTop) and (arow <= GridSelectionBottom) then
   begin
    Grid.Canvas.Pen.Color := GridSelectionMode;
    Grid.Canvas.Pen.Style := psDot; //psSolid, psDash, psDot, psDashDot, psDashDotDot, psClear, psInsideFrame
    //Grid.Canvas.Pen.Mode  :=  pmBlack;    //pmBlack, pmWhite, pmNop, pmNot, pmCopy, pmNotCopy, pmMergePenNot, pmMaskPenNot, pmMergeNotPen, pmMaskNotPen, pmMerge, pmNotMerge, pmMask, pmNotMask, pmXor, pmNotXor

    if acol = GridSelectionLeft   then begin DrawEdge(originalRect,1,1); end;
    if acol = GridSelectionRight  then begin DrawEdge(originalRect,2,1); end;
    if arow = GridSelectionTop    then begin DrawEdge(originalRect,3,1); end;
    if arow = GridSelectionBottom then begin DrawEdge(originalRect,4,1); end;
    Grid.Canvas.Pen.Style := psSolid;
   end;

   if (gdSelected in state) then
   begin
    if GetAsyncKeyState(VK_LBUTTON)=0 then begin
      Grid.Canvas.Pen.Color := clBlack;
      Grid.Canvas.Pen.Style := psSolid; //psSolid, psDash, psDot, psDashDot, psDashDotDot, psClear, psInsideFrame
      //Grid.Canvas.Pen.Mode  :=  pmXor;    //pmBlack, pmWhite, pmNop, pmNot, pmCopy, pmNotCopy, pmMergePenNot, pmMaskPenNot, pmMergeNotPen, pmMaskNotPen, pmMerge, pmNotMerge, pmMask, pmNotMask, pmXor, pmNotXor

      if acol = Grid.Selection.Left   then begin DrawEdge(originalRect,1,2); end;
      if acol = Grid.Selection.Right  then begin DrawEdge(originalRect,2,2); end;
      if arow = Grid.Selection.Top    then begin DrawEdge(originalRect,3,2); end;
      if arow = Grid.Selection.Bottom then begin DrawEdge(originalRect,4,2); end;
      Grid.Canvas.Pen.Style := psSolid;
    end else begin
      if  (Grid.Selection.Left<>Grid.Selection.Right) or (Grid.Selection.Top<>Grid.Selection.Bottom) then
          HighLight(grid, originalRect);
    end;
   end;

   //if (gdFocused in state) then   label1.Caption := 'focused' else label1.Caption := '' ;
   //if (gdFixed in state) then   label5.Caption := 'fixed' else label5.Caption := '' ;




end;

Procedure TFMain.insertClasses;

 var priorDataStamp : string;
     priorAnswer    : TModalResult;
     Answer    : TModalResult;
     anyHintsExist  : Boolean;
     weekSyncing    : Boolean; // synchronizacja tygodni w³¹czona dla tej operacji
     syncAborted    : Boolean; // synchronizacja tygodni: b³¹d zapisu - ca³a operacja zostanie wycofana
     syncReplacedIds: String;  // synchronizacja tygodni, edycja: odpowiedniki edytowanego zajêcia (zastêpowane)

 function XAddClass : boolean;
 var t : Integer;
     PLecturers, PGroups, PRooms : TPointers;
     value : String;
     L, G, R, Created_by, _Owner : string;
     LwithChildsAndParents, GwithChildsAndParents, RwithChildsAndParents  : string;
     pdesc1, pdesc2, pdesc3, pdesc4  : string;
     S, FormId, Fill, colour  : integer;
     ttCombIds                   : string;
     hintsFound                  : Boolean;
     capacityOverflowVal         : integer;
     hasConflictFlag             : Boolean;
     syncDays                    : TDayList; // synchronizacja tygodni: ten sam termin w pozosta³ych tygodniach
 Begin
    With FDetails Do Begin
     GetValues(L, G, R, S, FormId, Fill, colour, created_by, _Owner, pdesc1, pdesc2, pdesc3, pdesc4 );

     IdsToPointers(L, PLecturers, 'wyk³adowcy');
     IdsToPointers(G, PGroups,    'grupy');
     IdsToPointers(R, PRooms,     'zasoby');

     //add dependency records: childs and parents
     if calculateWithChilds then begin

        LWithChildsAndParents := L;
        For t := 1 To WordCount(L,[';']) Do Begin
          value := ExtractWord(t, L, [';']);
          LWithChildsAndParents := getChildsAndParents(value, LWithChildsAndParents, false, false, true);
        End;
        IdsToPointers(LWithChildsAndParents, PLecturersWithChilds, 'wyk³adowcy razem z nadrzêdnymi i podrzêdnymi');


        GWithChildsAndParents := G;
        For t := 1 To WordCount(G,[';']) Do Begin
          value := ExtractWord(t, G, [';']);
          GWithChildsAndParents := getChildsAndParents(value, GWithChildsAndParents, false, false, true);
        End;
        IdsToPointers(GWithChildsAndParents, PGroupsWithChilds, 'grupy razem z nadrzêdnymi i podrzêdnymi');
      
        RWithChildsAndParents := R;
        For t := 1 To WordCount(R,[';']) Do Begin
          value := ExtractWord(t, R, [';']);
          RWithChildsAndParents := getChildsAndParents(value, RWithChildsAndParents, false, false, true);
        End;
        IdsToPointers(RWithChildsAndParents, PRoomsWithChilds, 'zasoby razem z nadrzêdnymi i podrzêdnymi');
        //set after the arrays are filled: an exception above (too many objects) must not leave stale arrays for the next class
        calculateWithChilds := false;

        //2026-07: one-time, whole-batch conflict existence pre-check. If NO existing class conflicts
        //with ANY (day,hour) combination in this batch, every subsequent class can skip its own
        //per-class conflict lookup entirely (capacity+hints below are still computed per class).
        batchConfirmedNoConflicts := not checkConflicts.BatchHasAnyConflict(
          batchConflictCheckDayList, batchConflictCheckHourList,
          PLecturersWithChilds, PGroupsWithChilds, PRoomsWithChilds);
     end;


     //2026-12: usunieto sprawdzanie kombinacji TT_COMB (tt_planner.verify) wraz z liczeniem listy zasobow.
     ttCombIds := '';

     // passing parameters sometimes failed !
     TS      := UFmain.dummyTS;
     Zajecia := UFmain.dummyHour;

     syncDays := weekSyncDays(TS.Date, Zajecia);

     if batchConfirmedNoConflicts then begin
       hintsFound := checkConflicts.QuickPreCheck(
         TS
       , Zajecia
       , PLecturers
       , PGroups
       , PRooms
       , PLecturersWithChilds
       , PGroupsWithChilds
       , PRoomsWithChilds
       , anyHintsExist
       , capacityOverflowVal
       , hasConflictFlag
       , true); //skipConflictCheck: batch-wide pre-check already proved no conflicts exist
       hasConflictFlag := false;
     end else begin
       hintsFound := checkConflicts.QuickPreCheck(
         TS
       , Zajecia
       , PLecturers
       , PGroups
       , PRooms
       , PLecturersWithChilds
       , PGroupsWithChilds
       , PRoomsWithChilds
       , anyHintsExist
       , capacityOverflowVal
       , hasConflictFlag);
       // QuickPreCheck sprawdza tylko bie¿¹cy termin - pozosta³e tygodnie sprawdzi ConflictsReport
       if Length(syncDays) > 0 then hasConflictFlag := true;
     end;

     checkConflicts.ConflictsReport(
       TS
     , Zajecia
     , FDetails.currentClassId
     , PLecturers
     , PGroups
     , PRooms
     , PLecturersWithChilds
     , PGroupsWithChilds
     , PRoomsWithChilds
     , S
     , FormId
     , 0
     , fill
     , colour
     , Created_by
     , _Owner
     , pdesc1
     , pdesc2
     , pdesc3
     , pdesc4
     , not hasConflictFlag
     , syncDays
     , syncReplacedIds);

     if anyHintsExist and (Length(syncDays) > 0) then
       if checkConflicts.addSyncHints(Zajecia, PLecturers, PGroups, PRooms) then hintsFound := true;
    End;

    result := false;
    If (Not checkConflicts.Empty) or hintsFound Then
    begin

      priorDataStamp := fShowConflicts.dataStamp;
      checkConflicts.GetDesc(fShowConflicts.SGNewClass, fShowConflicts.SGConflicts, fShowConflicts.infoDeleteForbiden, fShowConflicts.dataStamp);
      checkConflicts.GetHintsDesc(fShowConflicts.SGHints, fShowConflicts.dataStamp);

      fShowConflicts.SetSectionsVisible(Not checkConflicts.Empty, hintsFound);
      if checkConflicts.Empty then
        fShowConflicts.BDelete.Caption := 'Kontynuuj'
      else
        fShowConflicts.BDelete.Caption := format('Kontynuuj - usuñ istniej¹ce %s', [fprogramsettings.profileObjectNameClasses.Text]);
      fShowConflicts.BDelete.Enabled := not checkConflicts.Truncated; // za du¿o konfliktów w innych tygodniach

      priorAnswer := answer;

      if (priorDataStamp = fShowConflicts.dataStamp) then
        answer := priorAnswer
      else begin
        answer := fShowConflicts.ShowModal;
      end;

      if answer <> mrCancel Then
      begin
        if not checkConflicts.checkConflictsInsert ( ttCombIds, capacityOverflowVal, true ) then
          if weekSyncing then syncAborted := true;
        result := true;
      end;
    end
    else begin
      if not checkConflicts.checkConflictsInsert ( ttCombIds, capacityOverflowVal, true ) then
        if weekSyncing then syncAborted := true;
      result := true;
    End;
 End;

Var xp, yp           : Integer;
    classesCount     : integer;
    classesToAdd     : integer;
    //calendarSelected : boolean;
    addedFlag        : boolean;
    currentCnt       : integer;
    resType          : shortString;
    autoSaverWasEnabled : boolean;

    procedure XprocessPattern (x0,xp : integer);
     var canInsertClass : boolean;
    begin
      if syncAborted then exit; // synchronizacja tygodni: operacja zostanie wycofana - nie dodawaj kolejnych zajêæ
      // passing parameters via procedure worked sometimes badly !
      UFmain.dummyTS.time := TS.time;
      UFmain.dummyTS.date := TS.date;
      UFmain.dummyHour    := Zajecia;

      //if calendarSelected then
      resType := ReservationsCache.IsReserved(TS, Zajecia);
      canInsertClass := (resType='') or (Copy(resType,1,1)='+');
      //else canInsertClass := true;

      addedFlag := false;
      if (canInsertClass) then begin
        addedFlag := XAddClass();
      end;

      if (addedFlag) then begin
        inc(classesCount);
      end;
    end;

    // synchronizacja tygodni: wstêpne sprawdzenie konfliktów ca³ej operacji obejmuje tak¿e pozosta³e tygodnie
    procedure addSyncDaysToBatch;
     var syncDays : TDayList;
         d        : integer;
    begin
      syncDays := weekSyncDays(TS.Date, Zajecia);
      for d := 0 to High(syncDays) do
        if pos(TSDateToOracle(dayToTimeStamp(syncDays[d])), batchConflictCheckDayList)=0 then
          batchConflictCheckDayList := merge(batchConflictCheckDayList, TSDateToOracle(dayToTimeStamp(syncDays[d])), ',');
    end;

    function siblingIdsOf(classId : integer) : string;
     var editedClass : TClass_;
         siblings    : TClassArray;
         status, i   : integer;
    begin
      result   := '';
      siblings := nil;
      DBGetClassByClassId(IntToStr(classId), status, editedClass);
      if status <> ClassFound then exit;
      siblings := weekSyncCounterparts(editedClass);
      for i := 0 to High(siblings) do result := merge(result, IntToStr(siblings[i].id), ';');
    end;

//-------------------------------- insertClasses ------------------------------------------------------
begin
 priorDataStamp := '';
 fShowConflicts.dataStamp := '';
 weekSyncing := weekSyncActive;
 syncAborted := false;
 FDetails.setWeekSyncInfo(weekSyncing);
 uutilities.suppressedDeleteClassOwners := ''; //fresh batch: show each owner's 'cannot change' message at most once


 If FDetails.ShowModal = mrOK Then Begin

    //fix perf: check ONCE per batch whether any negative res_hints exist at all, so XAddClass can skip the per-cell query entirely in the common case
    anyHintsExist := DModule.SingleValue('select case when exists (select 1 from res_hints where ratio<0) then 1 else 0 end val from dual') = '1';

    With Grid Do
    Begin
      dmodule.CommitTrans;
      autoSaverWasEnabled := weekSyncBatchBegin;
      try

      // synchronizacja tygodni, edycja zajêcia: jego odpowiedniki w pozosta³ych tygodniach zast¹pi nowa wersja
      syncReplacedIds := '';
      if weekSyncing and (FDetails.currentClassId <> -1) then syncReplacedIds := siblingIdsOf(FDetails.currentClassId);

      calculateWithChilds := true;
      batchConfirmedNoConflicts := false;

      classesCount := 0;
      classesToAdd := (Selection.Bottom-Selection.Top+1)*(Selection.Right-Selection.Left+1);
      // obiekty w kolumnach: jedno zajêcie na wiersz (termin) - z wszystkimi wyk³adowcami/grupami/salami
      // zaznaczonych kolumn, tak jak zaproponowano w oknie szczegó³ów (AddClassToGrid)
      if weekObjectFromColumn then classesToAdd := Selection.Bottom-Selection.Top+1;

      //2026-07: pre-pass over the selection to collect the (day,hour) universe of this batch,
      //used by the one-time whole-batch conflict pre-check (see calculateWithChilds block in XAddClass).
      batchConflictCheckDayList := '';
      batchConflictCheckHourList := '';
      For xp:=Selection.Left To Selection.Right Do
       For yp:=Selection.Top To Selection.Bottom Do
         If convertGrid.ColRowToDate(AObjectId, TS,Zajecia,xp,yp)=ConvClass Then begin
           if pos(TSDateToOracle(TS), batchConflictCheckDayList)=0 then
             batchConflictCheckDayList := merge(batchConflictCheckDayList, TSDateToOracle(TS), ',');
           if pos(';'+IntToStr(Zajecia)+';', ';'+batchConflictCheckHourList+';')=0 then
             batchConflictCheckHourList := merge(batchConflictCheckHourList, IntToStr(Zajecia), ',');
           addSyncDaysToBatch;
         end;

      FProgress.ShowInfo('Wstawianie zajêæ');
      currentCnt := 0;
      if weekObjectFromColumn then begin
        // obiekty w kolumnach: wszystkie kolumny pokazuj¹ ten sam termin - jedno zajêcie na wiersz
        For yp:=Selection.Top To Selection.Bottom Do Begin
          currentCnt := currentCnt + 1;
          For xp:=Selection.Left To Selection.Right Do
            If convertGrid.ColRowToDate(AObjectId, TS,Zajecia,xp,yp)=ConvClass Then begin
              FProgress.ProgressBar.Position :=  round(currentCnt *  FProgress.ProgressBar.Max / classesToAdd);
              FProgress.Refresh;
              XprocessPattern(Selection.Left,xp);
              break;
            end;
        End;
      end else
      For xp:=Selection.Left To Selection.Right Do
       For yp:=Selection.Top To Selection.Bottom Do Begin
          currentCnt := currentCnt + 1;
          if classesCount < classesToAdd then
            If convertGrid.ColRowToDate(AObjectId, TS,Zajecia,xp,yp)=ConvClass Then begin
              FProgress.ProgressBar.Position :=  round(currentCnt *  FProgress.ProgressBar.Max / classesToAdd);
              FProgress.Refresh;
              XprocessPattern(Selection.Left,xp);
            end;
       End;
       
      FProgress.Hide;
      finally
        weekSyncBatchEnd(autoSaverWasEnabled);
      end;

      if syncAborted then begin
        Cofnij1Click(nil); // wycofuje ca³¹ operacjê (transakcja zatwierdzona na jej pocz¹tku) i odœwie¿a siatkê
        SError('Synchronizacja tygodni: wyst¹pi³ b³¹d - zmiany zosta³y wycofane we wszystkich tygodniach.');
      end else begin
        Refresh;
        if classesCount<classesToAdd then SError('Nie mo¿na dodaæ wszystkich zajêæ:'+inttostr(classesToAdd)+'. Dodano zajêæ: '+inttostr(classesCount));
      end;

    End;
 End;
end;

procedure TFMain.AddClassToGrid(firstResourceFlag : boolean);
var weekObjects : string;
    aLec, aGro, kindForId : string; //2026-11: Plan2 - lecturer, group, form of the new class
    aSub, aFor : integer;
begin
 If TabViewType.TabIndex = 4 Then Begin InvertReservations; Exit; End;
 If TabViewType.TabIndex = 5 Then Exit; // Przedmiot is a read-only view - a cell can hold several classes, no single-class action applies
 askWeekSyncOnceADay;

 // okres tygodniowy z obiektami w kolumnach: wyk³adowcy/grupy/sale zaznaczonych kolumn ('' w zwyk³ym uk³adzie)
 weekObjects := convertGrid.weekObjectsInCols(Grid.Selection.Left, Grid.Selection.Right);

 aLec := iif(canEditL,  iif((weekObjects <> '') and (TabViewType.TabIndex = 0), weekObjects, iif(firstResourceFlag, ExtractWord(1, ConLecturer.Text,  [';']), ConLecturer.Text)), '');
 aGro := iif(canEditG,  iif((weekObjects <> '') and (TabViewType.TabIndex = 1), weekObjects, iif(firstResourceFlag, ExtractWord(1, ConGroup.Text,  [';']), ConGroup.Text)), '');
 aSub := iif(canEditS, strToInt(iif(ConSubject.Text='','0',ConSubject.Text)),0);
 aFor := iif(canEditF, strToInt(iif(ConForm.Text=''   ,'0',ConForm.Text)),0);
 kindForId := nvl(ConForm.Text,'-1');
 //2026-11: Plan2 - a study plan item dropped onto the grid: group, subject, form and lecturer of the item;
 //item without the lecturer - the lecturer of the view (lecturer tab), otherwise chosen in the window
 if plan2Drop and plan2Selected then begin
   if canEditG then aGro := plan2Sel.GroId;
   if canEditS then aSub := strToInt(plan2Sel.SubId);
   if canEditF then aFor := strToInt(plan2Sel.ForId);
   kindForId := plan2Sel.ForId;
   if canEditL then
     if plan2Sel.LecId <> '' then aLec := plan2Sel.LecId
     else if TabViewType.TabIndex <> 0 then aLec := '';
   //the object of the grid column is not used when the item gives it
   if (TabViewType.TabIndex = 1) or ((TabViewType.TabIndex = 0) and (plan2Sel.LecId <> '')) then weekObjects := '';
 end;

 With FDetails Do Begin

   Zajecia := -1;
   if (Grid.Selection.Left=Grid.Selection.Right) and (Grid.Selection.Top=Grid.Selection.Bottom) then
     If convertGrid.ColRowToDate(AObjectId, TS,Zajecia,Grid.Selection.Left,Grid.Selection.Top) <>ConvClass Then Zajecia := -1;

   FDetails.SetValues(
     TS
   , Zajecia
   , -1
   , aLec
   , aGro
   , iif(canEditR,  iif((weekObjects <> '') and (TabViewType.TabIndex = 2), merge ( weekObjects, conResCat1.Text, ';'),
                    iif((weekObjects <> '') and (TabViewType.TabIndex = 3), merge ( conResCat0.Text, weekObjects, ';'),
                    iif(firstResourceFlag, ExtractWord(1, merge ( conResCat0.Text, conResCat1.Text, ';'),  [';']), merge ( conResCat0.Text, conResCat1.Text, ';')))), '')
   //resource types
   , merge(
       repeatString(dmodule.pResCatId0, wordCount(iif((weekObjects <> '') and (TabViewType.TabIndex = 2), weekObjects, conResCat0.Text),[';']) ,';' )
      ,repeatString(dmodule.pResCatId1, wordCount(iif((weekObjects <> '') and (TabViewType.TabIndex = 3), weekObjects, conResCat1.Text),[';']) ,';' )
      ,';'
     )
   , aSub
   , aFor
   , 100
   , 0
   , dmodule.SingleValue('select kind from forms where id='+kindForId)
   , TabViewType.TabIndex
   , dm.UserName
   , dm.UserName
   , '','','',''
   );

 End;

 weekObjectFromColumn := weekObjects <> '';
 try
   InsertClasses;
 finally
   weekObjectFromColumn := false;
 end;
 refreshPanels;
end;

procedure TFMain.BAddClassClick(Sender: TObject);
begin
  AddClassToGrid(gFirstResourceFlag);
end;

procedure TFMain.refreshPanels;
begin
 //2026-11: Plan2 - the list "Plan studiów" is read again only after a change (not on a mere click in the grid:
 //BuildCalendar sets suppressCounterRefresh - the same rule as for "Podsumowanie godzin" below)
 if not suppressCounterRefresh then plan2Dirty := true;
 //Refresh recently used
 refreshRecentlyUsed('');
 //Refresh Legend
 if not suppressCounterRefresh then //2026-07: set by BuildCalendar around its own work, so mere cell-click/resource navigation does not requery Podsumowanie godzin
 if FLegend.Visible then
   if (FLegend.FLegendTabs.ActivePage = FLegend.TabSheetCOUNTER) or (FLegend.FLegendTabs.ActivePage = FLegend.TabSheetTimetableNotes) then
     FLegend.BRefreshClick(nil);
end;

procedure TFMain.DeepRefreshButtonClick(Sender: TObject);
begin
 DeepRefreshImmediate('DeepRefreshButtonClick');
end;

procedure TFMain.Cofnij1Click(Sender: TObject);
begin
  Dmodule.RollbackTrans;
  DeepRefreshImmediate('Cofnij1Click');
  //
  AutoSaveCounterDown := -1;
  StatusBar.Panels[0].Text:=''; //saved
end;

procedure TFMain.Zapisz1Click(Sender: TObject);
begin
   if DModule.ADOConnection.Connected then begin
     DModule.dbSetSystemParam(upperCase(username)+'.ACTIVEPULPIT',  IntToStr(activePulpit) );
     SavePulpit;
     dmodule.CommitTrans;
   end;
  AutoSaveCounterDown := -1;
  StatusBar.Panels[0].Text:=''; //saved
end;

Var PrevCol, PrevRow : Integer;

function TFMain.LecToNames (lec_ids : string) : string;
var t : integer;
	id : string;
begin
  result := '';
  for t :=1 to WordCount(lec_ids,[';']) do begin
	id := ExtractWord(t,lec_ids,[';']);
	result := merge(result, MapLecNames.getValue(id),'; ');
  end;
end;


Procedure TFMain.FillPanel(Col, Row: Integer);
var drawDone : boolean;

    // preferowane terminy komórki (trójk¹t) - do dymka
    function hintsText : string;
    var r : integer;
    begin
      result := '';
      if not (FavSelected.Checked or FavAll.Checked) then exit;
      BusyClassesCache.GetHints(TS, Zajecia, AObjectId, r, result);
    end;

    Procedure DrawP(Class_ : TClass_);
     var point : tpoint;
         rect  : trect;
    Begin
       drawDone := true;
       StatusBar.Panels[1].Text := Class_.CALC_LECTURERS;
       StatusBar.Panels[2].Text := Class_.CALC_GROUPS;
       StatusBar.Panels[3].Text := Class_.CALC_ROOMS;

       StatusBar.Panels[4].Text :=Class_.SUB_NAME;
       StatusBar.Panels[5].Text :=Class_.FOR_NAME;
       StatusBar.Panels[6].Text :=Class_.Owner;

       HideBaloonHint;
       //FBalloon.left := 10000;
       rect := grid.CellRect(col + 1,row + 1);
       point.X := rect.Left + grid.Left+SearchPanel.Width;
       point.Y := rect.Top + grid.top + iif(LeftPanel.Visible,LeftPanel.Height,0) + iif(TopPanel.Visible,TopPanel.Height,0);
       point := fmain.ClientToScreen(point);

       uutilityparent.ShowBaloonHint(Point, self.Handle,
       CenterString( Class_.SUB_NAME + ' ('+ Class_.FOR_NAME +')', 97) ,
       fprogramsettings.profileObjectNameLs.text+':  '        + LecToNames (Class_.calc_lec_ids) + cr+
       fprogramsettings.profileObjectNameGs.text+':             '  + Class_.CALC_GROUPS +  cr+
       dmodule.pResCatName0+':          ' + ucommon.getResourcesByType(dmodule.pResCatId0, Class_.CALC_RESCAT_IDS, Class_.CALC_ROOMS ) + cr+
       dmodule.pResCatName1+':          ' + ucommon.getResourcesByType(dmodule.pResCatId1, Class_.CALC_RESCAT_IDS, Class_.CALC_ROOMS ) + cr+
       //fprogramsettings.profileObjectNameC1s.text+':       '    + Class_.sub_name +  cr+
       //fprogramsettings.profileObjectNameC2.text+':             '  + Class_.for_name +  cr+
       'W³aœciciel:       '   + Class_.Owner+
       //
       iif( ((FProgramSettings.getClassDescPlural(1) <> '') and (Class_.desc1 <> ''))
         or ((FProgramSettings.getClassDescPlural(2) <> '') and (Class_.desc2 <> ''))
         or ((FProgramSettings.getClassDescPlural(3) <> '') and (Class_.desc3 <> ''))
         or ((FProgramSettings.getClassDescPlural(4) <> '') and (Class_.desc4 <> '')) , cr+cr+'--------------'+cr, '') +
       iif((FProgramSettings.getClassDescPlural(1) <> '') and (Class_.desc1 <> ''), FProgramSettings.getClassDescPlural(1) + ': ' + Class_.desc1 + cr, '') +
       iif((FProgramSettings.getClassDescPlural(2) <> '') and (Class_.desc2 <> ''), FProgramSettings.getClassDescPlural(2) + ': ' + Class_.desc2 + cr, '') +
       iif((FProgramSettings.getClassDescPlural(3) <> '') and (Class_.desc3 <> ''), FProgramSettings.getClassDescPlural(3) + ': ' + Class_.desc3 + cr, '') +
       iif((FProgramSettings.getClassDescPlural(4) <> '') and (Class_.desc4 <> ''), FProgramSettings.getClassDescPlural(4) + ': ' + Class_.desc4 + cr, '') +
       iif(hintsText <> '', cr + '--------------' + cr + 'Preferowane terminy:' + cr + hintsText, '')
       , 1 );
    End;

    Procedure drawFreeText(title, s : string);
     var point : tpoint;
         rect  : trect;
    Begin
       HideBaloonHint;
       rect := grid.CellRect(col + 1,row + 1);
       point.X := rect.Left + grid.Left+SearchPanel.Width;
       point.Y := rect.Top + grid.top + iif(LeftPanel.Visible,LeftPanel.Height,0) + iif(TopPanel.Visible,TopPanel.Height,0);
       point := fmain.ClientToScreen(point);

       uutilityparent.ShowBaloonHint(Point, self.Handle,
        title,s
       , 1 );
    End;

    // 2026-12 (exclusions): a cell with classes of several excluded resources - the balloon lists all the classes
    Procedure DrawMultiP(const list : TClassArray);
     var k : integer;
         s : string;
    Begin
       drawDone := true;
       StatusBar.Panels[1].Text := '';
       StatusBar.Panels[2].Text := '';
       StatusBar.Panels[3].Text := '';
       StatusBar.Panels[4].Text := 'Zajêcia obiektów zale¿nych: '+IntToStr(Length(list));
       StatusBar.Panels[5].Text := '';
       StatusBar.Panels[6].Text := '';
       s := '';
       for k := 0 to High(list) do begin
         if s <> '' then s := s + cr + '--------------' + cr;
         s := s + list[k].SUB_NAME + ' (' + list[k].FOR_NAME + ')' + cr +
              fprogramsettings.profileObjectNameLs.text+':  ' + LecToNames(list[k].calc_lec_ids) + cr +
              fprogramsettings.profileObjectNameGs.text+':  ' + list[k].CALC_GROUPS + cr +
              dmodule.pResCatName0+':  ' + ucommon.getResourcesByType(dmodule.pResCatId0, list[k].CALC_RESCAT_IDS, list[k].CALC_ROOMS) + cr +
              'W³aœciciel:  ' + list[k].Owner;
       end;
       if Length(s) > 900 then s := Copy(s, 1, 900) + cr + '...';
       drawFreeText(CenterString('Zajêcia obiektów zale¿nych ('+IntToStr(Length(list))+') - dwuklik: wybór do edycji', 97), s);
    End;

    Procedure ClearPanel;
    Begin
      HideBaloonHint;
      //FBalloon.left := 10000;
      StatusBar.Panels[1].Text := '';
      StatusBar.Panels[2].Text := '';
      StatusBar.Panels[3].Text := '';
      StatusBar.Panels[4].Text := '';
      StatusBar.Panels[5].Text := '';
      StatusBar.Panels[6].Text := '';
    End;

  Var Class_ : TClass_;
      Status : Integer;
      panelClasses : TClassArray; // 2026-12: Status = ClassMulti - the classes of the excluded resources
 Procedure LecturerPanel;
 Begin
   ClassByLecturerCaches.LGetClass(TS, Zajecia, iif(AObjectId = -1, ConLecturer.Text, intToStr(AObjectId)), Status, Class_);
   panelClasses := gCellClasses; // 2026-12: before anything else reads a cache
   Case Status Of
    ClassNotFound : ClearPanel;
    ClassFound    : DrawP(Class_);
    ClassError    : ClearPanel;
    ClassMulti    : DrawMultiP(panelClasses);
   End;
   //StatusBar1.Panels[0].Text := inttostr(ts.Date)+' '+ inttostr(zajecia) ;
 End;

 Procedure GroupPanel;
 Begin
   ClassByGroupCaches.GetClass(TS, Zajecia, iif(AObjectId = -1, ConGroup.Text, intToStr(AObjectId)), Status, Class_);
   panelClasses := gCellClasses; // 2026-12: before anything else reads a cache
   Case Status Of
    ClassNotFound : ClearPanel;
    ClassFound    : DrawP(Class_);
    ClassError    : ClearPanel;
    ClassMulti    : DrawMultiP(panelClasses);
   End;
 End;

 Procedure RoomPanel;
 Begin
   ClassByRoomCaches.GetClass(TS, Zajecia, iif(AObjectId = -1, conResCat0.Text, intToStr(AObjectId)), Status, Class_);
   panelClasses := gCellClasses; // 2026-12: before anything else reads a cache
   Case Status Of
    ClassNotFound : ClearPanel;
    ClassFound    : DrawP(Class_);
    ClassError    : ClearPanel;
    ClassMulti    : DrawMultiP(panelClasses);
   End;
 End;

 Procedure ResPanel;
 Begin
   ClassByResCat1Caches.GetClass(TS, Zajecia, iif(AObjectId = -1, CONResCat1.Text, intToStr(AObjectId)), Status, Class_);
   panelClasses := gCellClasses; // 2026-12: before anything else reads a cache
   Case Status Of
    ClassNotFound : ClearPanel;
    ClassFound    : DrawP(Class_);
    ClassError    : ClearPanel;
    ClassMulti    : DrawMultiP(panelClasses);
   End;
 End;

 procedure drawBusy;
 	  var out_isbusy  : boolean;
		  out_busyCnt : integer;
		  out_claIds : string;
		  out_bgroups : string;
		  out_ratio   : integer;
		  hints       : string;
 begin
     out_isbusy := false;
     hints      := hintsText;
	   if seeAvailOn or plan2Selected or ShowFreeTermsL.Checked or ShowFreeTermsG.Checked or ShowFreeTermsR.Checked or ShowFreeTermsResCat1.Checked then
	      BusyClassesCache.IsBusy(TS, Zajecia, out_isbusy, out_busyCnt, out_ratio, out_claids, out_bgroups, AObjectId); // 2026-12: the object of the column
     if out_isbusy then DrawFreeText('Kolizje', out_claids + iif(hints <> '', cr + cr + 'Preferowane terminy:' + cr + hints, ''))
     else if hints <> '' then DrawFreeText('Preferowane terminy', hints);
 end;

begin
 drawDone := false;
 If (PrevCol <> Col) Or (PrevRow <> Row) Then Begin
 PrevCol :=  Col;
 PrevRow := Row;

 If convertGrid.ColRowToDate(AObjectId, TS,Zajecia,Col,Row) = ConvClass Then begin
      Case TabViewType.TabIndex Of
       0: LecturerPanel;
       1: GroupPanel;
       2: RoomPanel;
       3: ResPanel;
       4: ClearPanel;
       5: ClearPanel; // Przedmiot: a cell can hold several classes, no single one to summarize here
      End;
      if not drawDone then
          If TabViewType.TabIndex<4 Then
              drawBusy;
     end
     Else
      ClearPanel;
 End;
end;

procedure TFMain.GridMouseMove(Sender: TObject; Shift: TShiftState; X,
  Y: Integer);
Var Col, Row   : Integer;
    distance1  : integer;
    distance3  : integer;
    distance   : real;
    xabs, yabs : integer;
    cursorPos       : TPoint;
begin
 FCellLayout.hideCellLayout(false);
  //“A call to an OS function failed” problem
 //Use cursorPos.Y instead of Mouse.CursorPos.Y
 GetCursorPos(cursorPos);

 xabs := cursorPos.x;
 yabs := cursorPos.y;

 {    3
    -----
   |     |
 1 |     |2
   |     |
    -----
      4    }

  if ( (xabs >= ftoolwindow.Left) and ( xabs <= (ftoolwindow.Left + ftoolwindow.width) ) )
     and
     ( (yabs >= ftoolwindow.top) and ( yabs <= (ftoolwindow.top + ftoolwindow.height) ) )
  then
  begin
    distance := 0;
  end
  else
  begin
    distance1 := ftoolwindow.Left - xabs;
    if distance1 < 0 then
      distance1 := xabs - (ftoolwindow.Left + ftoolwindow.width);
    if distance1 < 0 then distance1 := 0;

    distance3 := ftoolwindow.top - yabs;
    if distance3 < 0 then
    distance3 := yabs - (ftoolwindow.top + ftoolwindow.height );
    if distance3 < 0 then distance3 := 0;

    distance := distance1 + distance3;

    if distance > 255 then distance := 255;
    if distance > 200 then  ftoolwindow.hide;
  end;

  if distance > 255 / 5 then distance := 255 / 5;
  ftoolwindow.AlphaBlendValue := 255 - round(distance*5);
  //self.Caption := inttostr(distance1);

 Grid.MouseToCell(X, Y, Col, Row);
 FillPanel(Col, Row);

 HighLightGrid;
end;

procedure TFMain.TabViewTypeClick(Sender: TObject);
var triggredObject : string[10];
begin
 if not userLogged then exit;
 UpdateLeftPanel;
 if TabViewType.TabIndex = 0 then triggredObject := 'L';
 if TabViewType.TabIndex = 1 then triggredObject := 'G';
 if TabViewType.TabIndex = 2 then triggredObject := 'R';
 if TabViewType.TabIndex = 5 then triggredObject := 'S';

 BuildCalendar(triggredObject);
 refreshPanels; // BuildCalendar suppresses its own Podsumowanie godzin requery - a tab switch is exactly the kind of change that must still force one
end;

procedure TFMain.BDeleteClassClick(Sender: TObject);
Var xp, yp  : Integer;
    Class_ : TClass_;
    Status : Integer;
    multiSkipped : Integer; // 2026-12: cells with classes of several excluded groups - not deleted
    pId : String;
    cntTotal, cntCurrent : integer;
    weekSyncing, syncAborted : boolean; // synchronizacja tygodni (zob. insertClasses)
    autoSaverWasEnabled : boolean;

	function deleteChildsAndParents (objectType :integer) : boolean;
			var childsAndParents : String;
			currentChildOrParent : String;
			t : integer;
	begin
			result := true;
			childsAndParents := getChildsAndParents(pId, '', true, true, true);

			For t := 1 To WordCount(childsAndParents,[';']) Do Begin
					currentChildOrParent := ExtractWord(t, childsAndParents, [';']);

					//compare to Function TCheckConflicts.DeleteConflictClasses : Boolean;
          Case TabViewType.TabIndex Of
           0: dm.DBGetClassByLecturer(TSDateToOracle(TS), TSDateToOracle(TS), Zajecia, currentChildOrParent,Status,Class_);
           1: dm.DBGetClassByGroup(TSDateToOracle(TS), TSDateToOracle(TS), Zajecia, currentChildOrParent,Status,Class_);
           2: dm.DBGetClassByRoom(TSDateToOracle(TS), TSDateToOracle(TS), Zajecia, currentChildOrParent,Status,Class_);
           3: dm.DBGetClassByRoom(TSDateToOracle(TS), TSDateToOracle(TS), Zajecia, currentChildOrParent,Status,Class_);
          end;

					Case Status Of
					ClassNotFound : Begin End;
					ClassFound    : If Result Then Result := Result And DeleteClass(Class_, -1);
					ClassError    : If Result Then Result := Result And DeleteClass(Class_, -1);
			End;

			End;
	end;

  // usuwa zajêcie, a przy synchronizacji tygodni tak¿e jego odpowiedniki w pozosta³ych widocznych tygodniach;
  // b³¹d przy synchronizacji przerywa operacjê - zostanie wycofana w ca³oœci
  procedure deleteWithSiblings(aClass : TClass_);
  var siblings : TClassArray;
      i  : integer;
      ok : boolean;
  begin
    siblings := weekSyncCounterparts(aClass);
    ok := DeleteClass(aClass, -1);
    for i := 0 to High(siblings) do
      if ok then ok := DeleteClass(siblings[i], -1);
    if (not ok) and weekSyncing then syncAborted := true;
  end;

begin
 If TabViewType.TabIndex = 4 Then Begin InvertReservations; Exit; End;
 If TabViewType.TabIndex = 5 Then Exit; // Przedmiot is a read-only view - a cell can hold several classes, no single-class action applies

 If TabViewType.TabIndex = -1 Then Begin
  SError( Format('Jeœli chcesz usun¹æ %s, wybierz kalendarz %s, %s lub zasobu', [fprogramsettings.profileObjectNameClass.text, fprogramsettings.profileObjectNameLgen.text, fprogramsettings.profileObjectNameGgen.text]) );
  Exit;
 End;

 With Grid Do
 Begin
   dmodule.CommitTrans;
   weekSyncing := weekSyncActive;
   syncAborted := false;
   autoSaverWasEnabled := weekSyncBatchBegin;
   try
   FProgress.ShowInfo('Usuwanie zajêæ');
   multiSkipped := 0;
   cntTotal :=  (Selection.Bottom-Selection.Top+1)*(Selection.Right-Selection.Left+1);;
   cntCurrent := 0;
   For xp:=Selection.Left To Selection.Right Do
    For yp:=Selection.Top To Selection.Bottom Do Begin
       If (not syncAborted) and (convertGrid.ColRowToDate(AObjectId, TS,Zajecia,xp,yp)=ConvClass) Then Begin
        Case TabViewType.TabIndex Of
         0: begin pId := iif(AObjectId = -1, ConLecturer.Text, intToStr(AObjectId)); ClassByLecturerCaches.LGetClass(TS, Zajecia, pId, Status, Class_); end;
         1: begin pId := iif(AObjectId = -1, ConGroup.Text, intToStr(AObjectId));    ClassByGroupCaches.GetClass(TS, Zajecia, pId, Status, Class_);     end;
         2: begin pId := iif(AObjectId = -1, conResCat0.Text, intToStr(AObjectId));  ClassByRoomCaches.GetClass(TS, Zajecia, pId, Status, Class_);      end;
         3: begin pId := iif(AObjectId = -1, CONResCat1.Text, intToStr(AObjectId));  ClassByResCat1Caches.GetClass(TS, Zajecia, pId, Status, Class_);   end;
        End;
        Case Status Of
         ClassNotFound : Begin End;
         ClassFound    : begin
           if Class_.owner ='AUTO'  then begin if not deleteChildsAndParents (TabViewType.TabIndex) then Dmodule.RollbackTrans; end
                                    else deleteWithSiblings(Class_);
         end;
         ClassError    : deleteWithSiblings(Class_);
         ClassMulti    : inc(multiSkipped);
        End;
       End;
       cntCurrent := cntCurrent + 1;
       FProgress.ProgressBar.Position := round(cntCurrent * FProgress.ProgressBar.Max / cntTotal);
       Fprogress.Refresh;
    End;
   FProgress.Hide;
   if multiSkipped > 0 then
     Info('Nie usuniêto '+IntToStr(multiSkipped)+' komórek z zajêciami kilku obiektów zale¿nych.'+cr+
          'Kliknij dwukrotnie tak¹ komórkê, wybierz zajêcia z listy i usuñ je w oknie edycji lub w ich rozk³adzie.');
   finally
     weekSyncBatchEnd(autoSaverWasEnabled);
   end;
   if syncAborted then begin
     Cofnij1Click(nil);
     SError('Synchronizacja tygodni: wyst¹pi³ b³¹d - zmiany zosta³y wycofane we wszystkich tygodniach.');
   end else
     Refresh;
 End;

  refreshGridAndLegend;
end;

procedure TFMain.Rodzajerezerwacji1Click(Sender: TObject);
begin
  inherited;
  RESERVATIONS_KINDSShowModalAsBrowser;
  BuildCalendar('X');
end;

procedure TFMain.showClasses(ignoreLgr, selectedDatesOnly, hideEdit : boolean);
var l,g,r : shortString;
begin
  l := '';
  g := '';
  r := '';
  if ignoreLgr=false then
    Case TabViewType.TabIndex of
     0: l := ExtractWord(1, ConLecturer.Text,  [';']);
     1: g := ExtractWord(1, ConGroup.Text   ,  [';']);
     2: r := ExtractWord(1, conResCat0.Text ,  [';']);
     3: r := ExtractWord(1, conResCat1.Text ,  [';'])
    end;

  AutoCreate.CLASSESShowModalAsBrowser(l,g,r, '' {CONPERIOD.Text},'','','',selectedDatesOnly, true);
end;

procedure TFMain.LegendClick(Sender: TObject);
var currentDockingPanel : tpanel;
begin
 If Legend.Down  Then
 begin
   case dockingPanel of
    C_RIGHT   : currentDockingPanel := fmain.pRightDockPanel;
    C_LEFT    : currentDockingPanel := fmain.pLeftDockPanel;
    C_FLOATING: currentDockingPanel := nil;
    else begin
      dockingPanel := C_RIGHT;
      currentDockingPanel := fmain.pRightDockPanel;
    end;
   end;

   if dockingPanel <> C_FLOATING then begin
     FLegend.Width  := strToInt( getSystemParam('FLegend.Width' ,'400' ) );
     flegend.ManualDock(currentDockingPanel);
   end;
   fLegend.Show;
   if dockingPanel <> C_FLOATING then
     currentDockingPanel.DockManager.ResetBounds(true);
 end
 else
 begin
   if FLegend.Visible then
       FLegend.Close;
   //with flegend do
   //  ManualFloat(rect(Left,Top,Left+UndockWidth,Top + undockHeight ));
 end;

 Legenda1.Checked := Legend.Down;
end;

procedure TClassByChildCache.ccLoadPeriod(PER_ID: Integer; childId: String; _SQL: String; pres_type: string);
Var fields : TClassFields; // 2026-11: pola wyniku wyszukane raz przed pêtl¹
    t : Integer;
    DateFrom, DateTo : String;
    X, Y : Integer;
    L1, L2 : Integer;
    aMaxHours : Integer;
    pcleanUpMode : shortstring;

    Procedure internalInit (aFirstDay, aCount, aMaxHours : Integer);
    Var t, t2 : Integer;
    Begin
      MaxHours := aMaxHours;
      SetLength(Classes, aCount);       // inicjuje dlugosc tabeli dynamicznej ...
      for t := 0 to aCount -1 do     // ... i to samo dla kazdej tabeli zagniezdzonej
        setLength(Classes[t], MaxHours+1);

      FirstDay := aFirstDay;
      Count    := aCount;

     For t := 0 To Count-1 Do
      For t2 := 1 To MaxHours Do
        Classes[t][t2].Valid := False;
    End;

begin
  If (PER_ID = 0) Or (PER_ID = -1) Then Exit;
  If (childId = '0') Or (childId = '-1') or (isBlank(childId)) Then Exit;

  dInitDone := 'In progress per_id='+inttostr(PER_ID)+' childId='+childId;

  pcleanUpMode := iif(fmain.recreateDependencies.Checked,'+','-');

  with dmodule.QWork do begin
    SQL.Clear;
    ParamCheck := true;
    SQL.Add(
	  'begin '+ cr+
	  ' planner_utils.insert_dependency_classes (:pres_id, :pres_type, :pper_id, :pcleanUpMode); '+ cr+
	  'end;'
	  );
    parameters.ParamByName('pres_id').value    := childId;
    parameters.ParamByName('pres_type').value  := pres_type;
    parameters.ParamByName('pper_id').value    := PER_ID;
    parameters.ParamByName('pcleanUpMode').value:= pcleanUpMode;

    execSQL;
  end;

  dPER_ID := PER_ID;
  dchildId := childId;
  d_SQL := _SQL;
  dResType := pres_type;

  With DModule Do Begin
   Dmodule.SingleValue(CustomdateRange('SELECT TO_CHAR(DATE_FROM,''YYYY/MM/DD''),TO_CHAR(DATE_TO,''YYYY/MM/DD''), date_to-date_from, DATE_FROM, HOURS_PER_DAY FROM PERIODS WHERE ID='+IntToStr(PER_ID)));
   DateFrom := 'TO_DATE('''+QWork.Fields[0].AsString+''',''YYYY/MM/DD'')';
   DateTo   := 'TO_DATE('''+QWork.Fields[1].AsString+''',''YYYY/MM/DD'')';
   Count    :=  QWork.Fields[2].AsInteger+1;

   FirstDay := DateTimeToTimeStamp(QWork.Fields[3].AsDateTime).Date;
   aMaxHours := QWork.Fields[4].AsInteger;

   internalInit (FirstDay, Count, aMaxHours);

   For L1 := 0 To Count -1 Do Begin
     For L2 := 1 To MaxHours Do Begin
       Classes[L1][L2].Valid  := True;
       Classes[L1][L2].Status := ClassNotFound;
      End;
   End;

  // 2026-11: kursor klienta - wszystkie zajêcia okresu jednym transferem (jak przy zajêtoœci w tBusyClassesCache._LoadPeriod)
  QWork.Close;
  QWork.CursorLocation := clUseClient;
  try
  OPENSQL(
   'SELECT CLA.*, '+
   '       SUB.abbreviation SUB_abbreviation,SUB.NAME SUB_NAME,SUB.COLOUR SUB_COLOUR,FRM.COLOUR FOR_COLOUR, OWNER.COLOUR OWNER_COLOUR, CREATOR.COLOUR CREATOR_COLOUR, CLA.COLOUR CLASS_COLOUR, CLA.DESC1, CLA.DESC2, CLA.DESC3, CLA.DESC4,'+
   '       FRM.abbreviation FOR_abbreviation,FRM.NAME FOR_NAME,FRM.KIND FOR_KIND '+
   'FROM CLASSES CLA, '+
   '     subjects SUB, '+
   '     FORMS FRM, '+
   '     PLANNERS OWNER, '+
   '     PLANNERS CREATOR '+
   'WHERE SUB.ID (+)= CLA.SUB_ID AND OWNER.NAME (+)= CLA.OWNER AND CREATOR.NAME (+)= CLA.CREATED_BY AND CLA.FOR_ID = FRM.ID AND '+
   '      CLA.DAY BETWEEN '+DateFrom+' AND '+DateTo+' AND '+
   '      CLA.ID IN ('+_SQL+'('+ExtractWord(1,childId,[';'])+')) ');
  fields := QWorkClassFields(Dmodule.QWork);

  While Not QWork.EOF Do Begin
   X := DateTimeToTimeStamp(fields.DAY.AsDateTime).Date;
   Y := fields.HOUR.AsInteger;

   t := X-FirstDay;

   if  (t < 0) or (t >high(Classes)) then SError('Wyst¹pi³o zdarzenie "3 Liczba dni poza zakresem". Zg³oœ problem serwisowi, lub usuñ b³êdne rekordy za pomoc¹ formularza Lista Zajêæ') else
   if  (y < 1) or (y >MaxHours) then //Warning('Zaplanowana liczba godzin ( wartoœæ '+inttostr(y)+') jest wiêksza, ni¿ liczba godzin zdefiniowana dla okresu. Powoduje to, ¿e czêœæ zaplanowanych rekordów nie pojawia siê na ekranie. Mo¿liwe rozwi¹zania problemu: '+'1. Zwiêksz liczbê godzin w definicji dla okresu lub 2. Usuñ b³êdne rekordy za pomoc¹ formularza Lista Zajêæ lub 3. Przeka¿ opis problemu serwisowi')
   else begin
     //dGeneralDebug := 'Status='+inttostr(Data[t][y].Status) + 'day='+ dateToYYYYMMDD_HHMMSSMI(QWork.FieldByName('DAY').AsDateTime) +'hour='+ QWork.FieldByName('HOUR').AsString + ' ' + qwork.SQL.Text; //@@@@
     Classes[t][y].Status := SuccStatus(Classes[t][y].Status);
     //if (Data[t][y].Status=classError) then begin
     // SError('@@@@ ERROR4 ' + dGeneralDebug);
     // fmain.Memo1.Lines.Text := dGeneralDebug;
     // copyToClipboard('@@@@ ERROR4 ' + dGeneralDebug);
     // end;
     Classes[t][y].Class_ := FieldsToClass(fields);
   end;

   QWork.Next;
  End;
  finally
    QWork.Close;
    QWork.CursorLocation := clUseServer;
  end;
  End;

  ccLoadExcluded(DateFrom, DateTo, -1); // 2026-12: the classes of the excluded groups (nothing without exclusions)

  dHighData := high(Classes);
  dInitDone := 'Y';
end;

procedure TFMain.buildMenu;
 var item : tMenuItem;
     lVisible : boolean;
     //2026-11: the custom resource categories read once - the 33 comboboxes below used to scroll QWork (a server
     //cursor) back with First each time, ~60 ms per combobox, ~2 s of every login
     catNames, catIds : TStringList;

     Procedure synchronizeComboboxColor( pcombobox : TComboBox);
     Var j, c : integer;
         tmp  : integer;
     begin
       tmp := pcombobox.ItemIndex;
       pcombobox.Items.BeginUpdate;   // 2026-11: no redraw of the (owner drawn) combobox after every item
       try
       with pcombobox.Items do
       begin
         for j := 0 to Count - 1 do
         begin
           if assigned(Objects[j]) then begin
             TString(Objects[j]).Free;
             Objects[j] := nil;
           end;
         end;
         Clear;
         AddObject(fprogramSettings.profileObjectNameL.Text, TString.Create('L')         );
         AddObject(fprogramSettings.profileObjectNameG.Text, TString.Create('G')         );
         AddObject(fprogramSettings.profileObjectNameC1.Text, TString.Create('S')         );
         AddObject(fprogramSettings.profileObjectNameC2.Text, TString.Create('F')         );
         AddObject('W³aœciciel', TString.Create('OWNER')     );
         AddObject('Utworzy³'  , TString.Create('CREATED_BY'));
         AddObject(fprogramSettings.profileObjectNameClass.Text , TString.Create('CLASS')     );
         //
         for c := 0 to catNames.Count - 1 do
           AddObject(catNames[c], TString.Create(catIds[c]));
         //
         //red color for description
         if not isBlank(FProgramSettings.getClassDescPlural(1)) then AddObject(FProgramSettings.getClassDescPlural(1), TString.Create('DESC1') );
         if not isBlank(FProgramSettings.getClassDescPlural(2)) then AddObject(FProgramSettings.getClassDescPlural(2), TString.Create('DESC2') );
         if not isBlank(FProgramSettings.getClassDescPlural(3)) then AddObject(FProgramSettings.getClassDescPlural(3), TString.Create('DESC3') );
         if not isBlank(FProgramSettings.getClassDescPlural(4)) then AddObject(FProgramSettings.getClassDescPlural(4), TString.Create('DESC4') );
         AddObject('Zasoby - wszystkie', TString.Create('ALL_RES')      );
         AddObject('Brak'      , TString.Create('NONE')      );
       end;
       finally
         pcombobox.Items.EndUpdate;
       end;

       if tmp+1 > pcombobox.Items.Count then pcombobox.ItemIndex := -1
                                        else pcombobox.ItemIndex := tmp;
     end;

     Procedure synchronizeComboboxDesc( pcombobox : TComboBox);
     Var j, c : integer;
         tmp  : integer;
     begin
       tmp := pcombobox.ItemIndex;
       pcombobox.Items.BeginUpdate;   // 2026-11: no redraw of the (owner drawn) combobox after every item
       try
       with pcombobox.Items do
       begin
         for j := 0 to Count - 1 do
         begin
           if assigned(Objects[j]) then begin
             TString(Objects[j]).Free;
             Objects[j] := nil;
           end;
         end;
         Clear;

         AddObject(fprogramSettings.profileObjectNameL.Text+' Skrót', TString.Create('L')         );
         AddObject(fprogramSettings.profileObjectNameL.Text+' Nazwa', TString.Create('L+')         );
         AddObject(fprogramSettings.profileObjectNameG.Text, TString.Create('G')         );
         //
         for c := 0 to catNames.Count - 1 do
           AddObject(catNames[c], TString.Create(catIds[c]));
         //
         AddObject(fprogramSettings.profileObjectNameC1.Text, TString.Create('S')         );
         AddObject(fprogramSettings.profileObjectNameC2.Text, TString.Create('F')         );
         AddObject(fprogramSettings.profileObjectNameC1.Text+'+'+fprogramSettings.profileObjectNameC2.Text+' Skrót', TString.Create('SF')        );
         AddObject(fprogramSettings.profileObjectNameC1.Text+'+'+fprogramSettings.profileObjectNameC2.Text+' Nazwa', TString.Create('SF+')       );
         AddObject('Utworzy³'          , TString.Create('CREATED_BY'));
         AddObject('W³aœciciel'        , TString.Create('OWNER')     );
         AddObject('Zasoby - wszystkie', TString.Create('ALL_RES')   );
         AddObject('Brak'              , TString.Create('NONE')      );
         if not isBlank(FProgramSettings.getClassDescPlural(1)) then AddObject(FProgramSettings.getClassDescPlural(1), TString.Create('DESC1') );
         if not isBlank(FProgramSettings.getClassDescPlural(2)) then AddObject(FProgramSettings.getClassDescPlural(2), TString.Create('DESC2') );
         if not isBlank(FProgramSettings.getClassDescPlural(3)) then AddObject(FProgramSettings.getClassDescPlural(3), TString.Create('DESC3') );
         if not isBlank(FProgramSettings.getClassDescPlural(4)) then AddObject(FProgramSettings.getClassDescPlural(4), TString.Create('DESC4') );
       end;
       finally
         pcombobox.Items.EndUpdate;
       end;

       if tmp+1 > pcombobox.Items.Count then pcombobox.ItemIndex := -1
                                        else pcombobox.ItemIndex := tmp;
     end;

begin
 // -- buildMenu --
 catNames := TStringList.Create;
 catIds   := TStringList.Create;
 try
 Integration.Visible := dmodule.dbgetSystemParam('INT_IS_ACTIVE') = '1';
 USOSIntegracja1.Visible := isUSOSInstalled;

 if MM.Items[3].Caption <> '&Dane' then begin
  SError('B³¹d w procedurze buildMenu. Jest:"'+MM.Items[3].Caption+'". Powinno byæ:"&S³owniki". Zg³oœ problem serwisowi technicznemu');
 end;

 // usuñ pozycje menu ( je¿eli s¹ )
 While MM.Items[3].Count > 21 do
   MM.Items[3].Delete(MM.Items[3].count-1);

 With DModule do begin
   // select custom categories only
   openSQL('select * from resource_categories where id > 0 order by name');
   while not QWork.Eof do begin
    item := tMenuItem.Create(self);
    item.Caption := QWork.fieldByName('NAME').AsString;
    item.Tag := QWork.fieldByName('ID').AsInteger;
    item.OnClick := RESOURCESClick;
    MM.Items[3].Add(item);
    catNames.Add(QWork.fieldByName('NAME').AsString);
    catIds.Add(QWork.fieldByName('ID').AsString);
    QWork.Next;
   end;
 end;
 synchronizeComboboxColor ( FcellLayout.CellColor );
 synchronizeComboboxColor ( FSettings.LViewType );
 synchronizeComboboxColor ( FSettings.GViewType );
 synchronizeComboboxColor ( FSettings.RViewType );
 synchronizeComboboxColor ( FSettings.SViewType );

 synchronizeComboboxDesc ( FcellLayout.D1 );
 synchronizeComboboxDesc ( FcellLayout.D2 );
 synchronizeComboboxDesc ( FcellLayout.D3 );
 synchronizeComboboxDesc ( FcellLayout.D4 );
 synchronizeComboboxDesc ( FcellLayout.D5 );
 synchronizeComboboxDesc ( FcellLayout.D6 );
 synchronizeComboboxDesc ( FcellLayout.D7 );
 synchronizeComboboxDesc ( FcellLayout.D8 );

 with FSettings do begin
 synchronizeComboboxDesc ( LD1 );
 synchronizeComboboxDesc ( LD2 );
 synchronizeComboboxDesc ( LD3 );
 synchronizeComboboxDesc ( LD4 );
 synchronizeComboboxDesc ( LD5 );
 synchronizeComboboxDesc ( GD1 );
 synchronizeComboboxDesc ( GD2 );
 synchronizeComboboxDesc ( GD3 );
 synchronizeComboboxDesc ( GD4 );
 synchronizeComboboxDesc ( GD5 );
 synchronizeComboboxDesc ( RD1 );
 synchronizeComboboxDesc ( RD2 );
 synchronizeComboboxDesc ( RD3 );
 synchronizeComboboxDesc ( RD4 );
 synchronizeComboboxDesc ( RD5 );
 synchronizeComboboxDesc ( SD1 );
 synchronizeComboboxDesc ( SD2 );
 synchronizeComboboxDesc ( SD3 );
 synchronizeComboboxDesc ( SD4 );
 synchronizeComboboxDesc ( SD5 );
 end;

 with fprogramsettings do begin
   //pulpit
   LprofileObjectNamePeriod.Caption := profileObjectNamePeriod.Text;
   LprofileObjectNameL.caption    := profileObjectNameL.Text;
   LprofileObjectNameG.caption    := profileObjectNameG.Text;
   LprofileObjectNameC1.caption     := profileObjectNameC1.Text;
   LprofileObjectNameC2.caption     := profileObjectNameC2.Text;
   //main menu
   mmprofileObjectNameR1s.Caption      := profileObjectNameLs.Text;
   mmprofileObjectNameR2s.Caption      := profileObjectNameGs.Text;
   mmprofileObjectNameC1s.Caption      := profileObjectNameC1s.Text;
   mmprofileObjectNameC2s.Caption      := profileObjectNameC2s.Text + ' / rezerwacje';
   mmprofileObjectNamePeriods.Caption  := profileObjectNamePeriods.Text;
   mmprofileObjectNamePlanners.Caption := profileObjectNamePlanners.Text + ' i Autoryzacje';;

   cdesc1.Visible := FProgramSettings.getClassDescPlural(1)<>'';
   cdesc2.Visible := FProgramSettings.getClassDescPlural(2)<>'';
   cdesc3.Visible := FProgramSettings.getClassDescPlural(3)<>'';
   cdesc4.Visible := FProgramSettings.getClassDescPlural(4)<>'';
   ddesc1.Visible := FProgramSettings.getClassDescPlural(1)<>'';
   ddesc2.Visible := FProgramSettings.getClassDescPlural(2)<>'';
   ddesc3.Visible := FProgramSettings.getClassDescPlural(3)<>'';
   ddesc4.Visible := FProgramSettings.getClassDescPlural(4)<>'';

   Cdesc1.Caption := 'Zmieñ '+FProgramSettings.getClassDescPlural(1);
   Cdesc2.Caption := 'Zmieñ '+FProgramSettings.getClassDescPlural(2);
   Cdesc3.Caption := 'Zmieñ '+FProgramSettings.getClassDescPlural(3);
   Cdesc4.Caption := 'Zmieñ '+FProgramSettings.getClassDescPlural(4);
   ddesc1.Caption := 'Usuñ '+FProgramSettings.getClassDescPlural(1);
   ddesc2.Caption := 'Usuñ '+FProgramSettings.getClassDescPlural(2);
   ddesc3.Caption := 'Usuñ '+FProgramSettings.getClassDescPlural(3);
   ddesc4.Caption := 'Usuñ '+FProgramSettings.getClassDescPlural(4);


   //hardcoding
   lVisible := profileType.ItemIndex = 0;
   mmplanL.Visible      := lVisible;
   mmplanG.Visible      := lVisible;
   mmplanR.Visible      := lVisible;
   mmconsolidation.Visible := lVisible;
   mmpurge.Visible      := lVisible;
   //FormFormulas.Visible := lVisible;
   massImport.Visible   := lVisible;
   exportTimetable.Visible := lVisible;
   MMDiagram.Visible    := lVisible;
   N14.Visible          := lVisible;

   //legend
   with FLegend do begin
     //TabsheetL.caption     := profileObjectNameLs.Text;
     //TabsheetG.caption     := profileObjectNameGs.Text;
     //TabsheetS.caption     := profileObjectNameC1s.Text;
     groupByForm.Caption   := profileObjectNameC2s.Text;
     groupByDesc1.Caption  := getClassDescPlural(1);
     groupByDesc2.Caption  := getClassDescPlural(2);
     groupByDesc3.Caption  := getClassDescPlural(3);
     groupByDesc4.Caption  := getClassDescPlural(4);
     groupByLDesc1.Caption := getClassDescSingular(1);
     groupByLDesc2.Caption := getClassDescSingular(2);
     groupByLDesc3.Caption := getClassDescSingular(3);
     groupByLDesc4.Caption := getClassDescSingular(4);
     groupByL.Caption      := profileObjectNameL.Text;
     SelectedSubOnly.caption           := 'Tylko wybrany: '+ profileObjectNameC1.Text;
   end;

   //main window toolbar: 3mm
   ppaddL.Caption       := 'Do³¹cz '+ profileObjectNameLacc.Text;
   ppAddG.Caption       := 'Do³¹cz '+ profileObjectNameGacc.Text;
   ppchangeS.Caption    := 'Zmieñ ' + profileObjectNameC1acc.Text;
   ppchangeF.Caption    := 'Zmieñ ' + profileObjectNameC2acc.Text;
   ppchangeClass.Caption:= 'Zmieñ ' + profileObjectNameClassacc.Text;
   ppminusL.Caption     := 'Od³¹cz '+ profileObjectNameLacc.Text;
   ppminusG.Caption     := 'Od³¹cz '+ profileObjectNameGacc.Text;
   ppminusS.Caption     := 'Od³¹cz '+ profileObjectNameC1acc.Text;

   //main window baloon hints          10min
   BAddClass.hint    := 'Dodaj ' + profileObjectNameClasses.Text + ' lub rezerwacje';
   BEditClass.hint   := 'Edytuj '+ profileObjectNameClasses.Text;
   BDeleteClass.hint := 'Usuñ '  + profileObjectNameClasses.Text;
   //main window texts

   //class details  +texts
   with fdetails do
   begin
     TSClasses.Caption := profileObjectNameClass.Text;
     LL1.Caption       := profileObjectNameLs.Text;
     LG1.Caption       := profileObjectNameGs.Text;
     LS1.Caption       := profileObjectNameC1.Text;
     LF1.Caption       := profileObjectNameC2.Text;
     LL2.Caption       := profileObjectNameLs.Text;
     LG2.Caption       := profileObjectNameGs.Text;
     LF2.Caption       := profileObjectNameC2.Text;
     //
     SelectL1.Hint     := 'Wybierz ' + profileObjectNameLacc.Text;
     SelectL2.Hint     := 'Wybierz ' + profileObjectNameLacc.Text;
     SelectG1.Hint     := 'Wybierz ' + profileObjectNameGacc.Text;
     SelectG2.Hint     := 'Wybierz ' + profileObjectNameGacc.Text;
     SelectS1.Hint     := 'Wybierz ' + profileObjectNameC1acc.Text;
     SelectF1.Hint     := 'Wybierz ' + profileObjectNameC2acc.Text;
     SelectF2.Hint     := 'Wybierz ' + profileObjectNameC2acc.Text;
     //
     L_value1.Hint     := ansiUpperCase( profileObjectNameL.Text );
     L_value2.Hint     := ansiUpperCase( profileObjectNameL.Text );
     G_value1.Hint     := ansiUpperCase( profileObjectNameG.Text );
     G_value2.Hint     := ansiUpperCase( profileObjectNameG.Text );
     S_value1.Hint     := ansiUpperCase( profileObjectNameC1.Text );
     F_value1.Hint     := ansiUpperCase( profileObjectNameC2.Text );
     //
     //Lhint1.caption    := format('Aby usun¹æ %s, %s lub zasób z listy zaznacz pole i ',[profileObjectNameLacc.Text, profileObjectNameGacc.Text]);
     //Lhint2.Caption    := lhint1.Caption;
     //
     rgReservationFor.Items.Clear;
     rgReservationFor.Items.Add(profileObjectNameLgen.Text);
     rgReservationFor.Items.Add(profileObjectNameGgen.Text);
     rgReservationFor.Items.Add(dmodule.pResCatName0); //@@@form
     rgReservationFor.Items.Add(dmodule.pResCatName1);
   end;

   //prints
   with FSettings do begin
     TabSheetL.Caption := profileObjectNameLs.Text;
     TabSheetG.Caption := profileObjectNameGs.Text;
     //
     LMaxLengthCALC_GROUPS.Caption      := format('Maksymalna d³ugoœæ nazwy %s w komórce w znakach', [profileObjectNameGgen.Text]);
     LMaxLengthCALC_LECTURERS.Caption   := format('jw. dla %s', [profileObjectNameLgen.Text]);
     LMaxLengthSUB_abbreviation.Caption := format('jw. dla %s', [profileObjectNameC1gen.Text]);
     LMaxLengthFOR_abbreviation.Caption := format('jw. dla %s', [profileObjectNameC2gen.Text]);
     LMaxLecturersInLegend.Caption      := format('Legenda: %s - maksymalna liczba przy jednym %s', [profileObjectNameLs.Text, profileObjectNameC1gen.Text]);
   end;

   with fShowConflicts do begin
     PanelNew.Caption           := format('%s - nowe', [profileObjectNameClass.Text]);
     PanelIs.Caption            := format('Istniej¹ce %s', [profileObjectNameClasses.Text]);
     infoDeleteForbiden.Caption := format('Nie powiedzie siê usuniêcie %s, poniewa¿ w³aœcicielem tych danych jest inny %s', [profileObjectNameClassgen.Text, profileObjectNamePlanner.Text]);
     BDelete.Caption            := format('Usuñ istniej¹ce %s a nastêpnie dopisz nowe', [profileObjectNameClasses.Text]);

     SGNewClass.Cells[0,0] := 'Data';
     SGNewClass.Cells[1,0] := 'Blok';
     SGNewClass.Cells[2,0] := profileObjectNameLs.Text;
     SGNewClass.Cells[3,0] := profileObjectNameGs.Text;
     SGNewClass.Cells[4,0] := 'Zasoby';
     SGNewClass.Cells[5,0] := profileObjectNameC1.Text;
     SGNewClass.Cells[6,0] := profileObjectNameC2.Text + '/ rezerwacja';
     SGNewClass.Cells[7,0] := 'W³aœciel';

     SGConflicts.Cells[0,0] := 'Data';
     SGConflicts.Cells[1,0] := 'Blok';
     SGConflicts.Cells[2,0] := profileObjectNameLs.Text;
     SGConflicts.Cells[3,0] := profileObjectNameGs.Text;
     SGConflicts.Cells[4,0] := 'Zasoby';
     SGConflicts.Cells[5,0] := profileObjectNameC1.Text;
     SGConflicts.Cells[6,0] := profileObjectNameC2.Text + '/ rezerwacja';
     SGConflicts.Cells[7,0] := 'W³aœciel';
     SGConflicts.Cells[8,0] := 'Przyczyna';

     SGHints.Cells[0,0] := 'Data';
     SGHints.Cells[1,0] := 'Blok';
     SGHints.Cells[2,0] := 'Zasób';
     SGHints.Cells[3,0] := 'Preferencja';
   end;
   //uprawnienia do obj +texts
   // dict windows - details + rzutnik +hints
   // classes       +texts
     //po zmienie profilu programu trzeba wymusic wyzerowanie opisow w plikach konfig, w innym razie w oknie classes pozostaja stare etykiety
     //sortorder captions
   //FWWWGenerator - filters
   // FGrouping: group stats +texts
   //  texts
   //kopiuj rozklad - detail +texts
   //lock
     //scalaj  +texts
     //massImport
     //delete archive +texts
   //typy ograniczen / ograniczenia  +texts

   // ->
   // clear db
   // default forms, subjects
   // problem z pesel
   // movie
 end;
 finally
   catNames.Free;
   catIds.Free;
 end;
end;

procedure TFMain.commandLineGrouping     (inifilename : string);
var exportMethod : shortstring;
    filename     : tfilename;
begin
  silentMode := true;
  with FGrouping do begin
    show;
    LoadFromIni( inifilename );
    BRefreshClick(BRefresh);

    exportMethod := uutilityparent.LoadFromIni(inifilename , 'grouping', 'exportMethod','');
    filename     := uutilityparent.LoadFromIni(inifilename , 'grouping', 'filename','');

    if exportMethod = 'txt'                            then SaveAsTxt( filename );
    if exportMethod = 'html'                           then SaveAsHtml( filename );
    if exportMethod = 'csv'                            then SaveAsCsv( filename );
    if exportMethod = 'LEC_UTILIZATION_SEPARATE_LINE'  then generateReport (LEC_UTILIZATION, true,  true, filename);
    if exportMethod = 'LEC_UTILIZATION'                then generateReport (LEC_UTILIZATION, false, true, filename);
    if exportMethod = 'STUDENTHOURS_SEPARATE_LINE'     then generateReport (STUDENTHOURS,    true,  true, filename);
    if exportMethod = 'STUDENTHOURS'                   then generateReport (STUDENTHOURS,    false, true, filename);

  end;
end;

procedure TFMain.commandLineMatrix     (inifilename : string);
var  iniFile : tinifile;
     //exportMethod : shortstring;
     setupFileName, poutFileName     : tfilename;
begin
 iniFile := TIniFile.Create( inifilename );
 With iniFile do begin
   setupFileName := ReadString ('matrix','setup','');
   poutFileName   := ReadString ('matrix','outFileName','');
 end;

 iniFile.Free;

  silentMode := true;
  with FMatrix do begin
    Show;
    loadFromIni (setupFileName);
    outFileName := poutFileName;
    generate('');
  end;
end;


procedure TFMain.commandLineWwwGenerator ( inifilename : string );
var  iniFile : tinifile;
     pperiodName, pRoleName     : string[255];
     pgentype                   : integer;
     pdefaultFolder             : string ;
     pPageName                  : string ;
     pAddText                   : string ;
     pTitleSuffix               : string ; //2026-11: "Tytu³: Przyrostek"
     pQRCodes                   : boolean; //2026-11: KodyQR.docx
     pQRDomain                  : string ;
     pDoNotGenerateTableOfCon   : boolean;
     pGoogleUser                : string ;
     pGooglePassword            : string ;
     pGroups                    : boolean;
     pResources                 : boolean;
     pLecturers                 : boolean;
     pPrintSettingsFileName     : string;

     periodId, roleId           : string[255];
     errText                    : string;
begin
 iniFile := TIniFile.Create( inifilename );

 With iniFile do begin
   pPeriodName              := ReadString ('wwwgenerator','PeriodName','');     //'2013.PS-ISE--2';
   pGenType                 := ReadInteger('wwwgenerator','GenType',0);         //0; //0=www 1=google cal
   pDefaultFolder           := ReadString ('wwwgenerator','DefaultFolder','');
   pPageName                := ReadString ('wwwgenerator','PageName','');        //empty = period name
   pAddText                 := ReadString ('wwwgenerator','AddText','');
   pTitleSuffix             := ReadString ('wwwgenerator','TitleSuffix','- Plansoft.org'); //files saved before 2026-11 - the default
   pQRCodes                 := ReadBool   ('wwwgenerator','QRCodes',false);
   pQRDomain                := ReadString ('wwwgenerator','QRDomain','https://Tu_wpisz_domene_swojej_uczelni');
   pDoNotGenerateTableOfCon := ReadBool   ('wwwgenerator','DoNotGenerateTableOfCon',false);
   pGoogleUser              := ReadString ('wwwgenerator','GoogleUser','');
   pGooglePassword          := ReadString ('wwwgenerator','GooglePassword','');
   //pGoogleSavePassword      := ReadBool   ('wwwgenerator','GoogleSavePassword',false);
   pRoleName                := ReadString ('wwwgenerator','RoleName','');
   pGroups                  := ReadBool   ('wwwgenerator','Groups',true);
   pResources               := ReadBool   ('wwwgenerator','Resources',true);
   pLecturers               := ReadBool   ('wwwgenerator','Lecturers',true);
   // starsze pliki: "folder/settings.ini" - zapisywane z "/" zamiast "\"
   pPrintSettingsFileName   := StringReplace(ReadString ('wwwgenerator','PrintSettingsFileName',''), '/', '\', [rfReplaceAll]);
 end;

 iniFile.Free;

 silentMode := true;

 //2026-12: diagnostyka - etap i obiekt, przy którym eksport siê zatrzyma³, zawsze do logu programu
 //(tak¿e bez "SQL log"): jedna linia na start i koniec, a przy b³êdzie - rodzaj b³êdu i etap
 writelog(GetNowMarker + ' Eksport wsadowy: start, plik ' + inifilename + ', okres ' + pperiodName);
 UFWWWGenerator.wwwDiagStep := 'ustawianie okresu ' + pperiodName + ': odczyt okresu i autoryzacji z bazy';
 try

 periodId := dmodule.SingleValue('SELECT ID FROM PERIODS  WHERE NAME =:NAME','NAME='+pperiodName);
 if proleName <> ''
   then roleId := dmodule.SingleValue('SELECT ID FROM PLANNERS WHERE NAME =:NAME','NAME='+proleName)
   else roleId := '';

 UFWWWGenerator.wwwDiagStep := 'ustawianie okresu ' + pperiodName + ': wybór okresu (id ' + periodId + ')';
 conPeriod.Text := periodid;
 UFWWWGenerator.wwwDiagStep := 'ustawianie okresu ' + pperiodName + ': wybór autoryzacji "' + pRoleName + '" (id ' + roleId + ')';
 conRole.text   := RoleId;
 UFWWWGenerator.wwwDiagStep := 'ustawianie okresu ' + pperiodName + ': odœwie¿enie siatki (setPeriod)';
 setPeriod;

 UFWWWGenerator.wwwDiagStep := 'tworzenie okna generatora';
 FWWWGenerator  := TFWWWGenerator.Create(Application);
 UFWWWGenerator.wwwDiagStep := 'ustawienia okna generatora z pliku ini';
 with FWWWGenerator do begin
     currentPeriod.Text               := periodid;
     genType.ItemIndex                := pgenType;
     defaultFolder                    := pdefaultFolder;
     PageName.Text                    := pPageName;
     addText.Text                     := pAddText;
     TitleSuffix.Text                 := pTitleSuffix;
     GenQRCodes.Checked               := pQRCodes;
     QRDomain.Text                    := pQRDomain;
     DoNotGenerateTableOfCon.Checked  := pDoNotGenerateTableOfCon;
     Groups.Checked                   := pGroups;
     Resources.Checked                := pResources;
     Lecturers.Checked                := pLecturers;
     UFWWWGenerator.wwwDiagStep := 'otwieranie okna (listy grup, wyk³adowców, sal)';
     Show;
     UFWWWGenerator.wwwDiagStep := 'ustawienia wydruku ' + pPrintSettingsFileName;
     with fsettings do begin
       Show;
       if pPrintSettingsFileName <> '' then Load(pPrintSettingsFileName);
       BCloseSettingsClick(nil);
     end;
     UFWWWGenerator.wwwDiagStep := 'tworzenie witryny';

     fmain.wlog('BCreateClick: Start');
     BCreateClick(nil);
     fmain.wlog('BCreateClick: Stop');

     Free;
 end;

 writelog(GetNowMarker + ' Eksport wsadowy: koniec');
 except
   on E:Exception do begin
     errText := 'Eksport wsadowy przerwany (' + ExtractFileName(inifilename) + '): ' + E.ClassName + ': ' + E.Message +
                '. Etap: ' + UFWWWGenerator.wwwDiagStep;
     writelog(GetNowMarker + ' ' + errText);
     raise Exception.Create(errText + cr + 'Zapisano w logu programu (plik *.log w folderze ' +
                            uutilityParent.ApplicationDocumentsPath + ').');
   end;
 end;
end;

//2026-11: the progress of the login (FProgress) and the time of its steps - written to the log of the program when
//"SQL log" is on (Plik | Ustawienia programu): "Logon times: po³¹czenie 350 ms; ..."
var loginBarOn : boolean = false;
    loginTick0, loginTickPrev : cardinal;
    loginTimes : string;

//the first call shows the bar; the next ones: the time from the previous call is the time of the step aStep
procedure loginStep(const aStep : string; aPos : integer);
var t : cardinal;
  //2026-12: the text in the bar - the next step (aStep is the step just finished)
  function nextStep : string;
  begin
    if aStep = 'start'                 then result := '³¹czenie z baz¹ danych' else
    if aStep = 'po³¹czenie'            then result := 'przygotowanie sesji' else
    if aStep = 'sesja'                 then result := 'wczytywanie konfiguracji' else
    if aStep = 'konfiguracja'          then result := 'sprawdzanie uprawnieñ' else
    if aStep = 'uprawnienia'           then result := 'sprawdzanie struktury bazy danych' else
    if aStep = 'aktualizacje bazy'     then result := 'wczytywanie ustawieñ planisty' else
    if aStep = 'planista'              then result := 'budowanie menu' else
    if aStep = 'menu'                  then result := 'wczytywanie s³owników' else
    if aStep = 's³owniki'              then result := 'wczytywanie komunikatów' else
    if aStep = 'komunikaty'            then result := 'wczytywanie pulpitu' else
    if aStep = 'pulpit'                then result := 'wczytywanie uk³adu komórek' else
    if aStep = 'uk³ad komórek'         then result := 'koñczenie logowania' else
    if aStep = 'zakoñczenie logowania' then result := 'sprawdzanie wersji programu' else
    if aStep = 'wersja programu'       then result := 'wczytywanie rozk³adu zajêæ' else
                                            result := 'uruchamianie programu';
    result := 'Logowanie: ' + result;
  end;
begin
  t := GetTickCount;
  if not loginBarOn then begin
    loginBarOn := true;
    loginTick0 := t;
    loginTickPrev := t;
    loginTimes := '';
    progressBegin(aPos, nextStep);
  end else begin
    loginTimes := loginTimes + aStep + ' ' + IntToStr(t - loginTickPrev) + ' ms; ';
    loginTickPrev := t;
    progressSet(aPos, nextStep);
  end;
end;

procedure loginDone;
begin
  if not loginBarOn then exit;
  loginBarOn := false;
  progressEnd;
  fmain.wlog('Logon times: ' + loginTimes + 'razem ' + IntToStr(GetTickCount - loginTick0) + ' ms');
end;

Function TFMain.Logon : Boolean;
Var aUserName, aPassword, aDBName : ShortString;
    loginParamsDelivered : boolean;
    userCancelled : boolean;
    gProvider : string;
    customConnectionString : string;

      procedure commandLineProcessing;
         var
            paramString : string;
            Command     : string;
            arguments   : string;
            initype     : string;
            iniFile     : TIniFile;
      begin
        if (AnsiContainsText( UpperCase(paramStr(1)+paramStr(2)+paramStr(3)+paramStr(4)+paramStr(5)), 'DEBUG_ON')) then FProgramSettings.SQLLog.Checked := true;

        paramString := paramStr(4);
        command     := upperCase(ExtractWord(1,paramString,['=']));
        arguments   := extractWord(2,paramString,['=']);

        if not(command = 'INIFILE') then exit;

        if extractFileName( arguments ) = arguments then
          arguments :=  uutilityParent.ApplicationDocumentsPath + arguments;

        if not fileExists( arguments ) then
         arguments := ApplicationDir + '\' + extractFileName( arguments );

        if not fileExists( arguments ) then begin
          SError('Nie mo¿na wykonaæ przetwarzania w tle, poniewa¿ plik ini nie zosta³ odnaleziony: ' + extractFileName( arguments ));
          exit;
        end;

        iniFile := TIniFile.Create(arguments);
        initype := iniFile.ReadString ('initype','initype','');
        iniFile.Free;

        //@@@todo
        // documentation
        //    export sql
        //    export history
        //    export dictionaries

        if initype = 'wwwgenerator' then
        begin
          fmain.wlog('commandLineWwwGenerator: Start');
          commandLineWwwGenerator ( arguments );
          fmain.wlog('commandLineWwwGenerator: Stop');
          close;
          fmain.wlog('commandLineWwwGenerator: Done');
        end;

        if initype = 'grouping' then
        begin
          commandLineGrouping(  arguments );
          close;
        end;


        if initype = 'matrix' then
        begin
          commandLineMatrix(  arguments );
          close;
        end;

      end;

  function decryptPassword (p : string) : string;
  var decryptedPassword : string;
  begin
    decryptedPassword := uutilityparent.DecryptShortString(1, p, 'SoftwareFactory');
    if copy(decryptedPassword, 1, 9) = 'PASSWORD:'
      then result :=  copy(decryptedPassword, 10, 500)
      else result := p;
  end;

  procedure autoUpdate;
  var LastAutoUpdateDate : string;
      extentionSql, extentionName, extentionDate : string;
      updateFound : boolean;
      i : integer;
      function executeUpdate : boolean;
      begin
          try
          dmodule.sql(extentionSql);
          dmodule.dbsetSystemParam('Extention_installed:'+extentionName+' '+extentionDate,'INSTALLED');
          dmodule.dbsetSystemParam('LastAutoUpdateDate',extentionDate);
          result := true;
          except
             on E:exception do Begin
             dmodule.dbsetSystemParam('Extention_installed:'+extentionName,extentionDate+'FAILED');
             copyToClipboard( extentionSql );
             SError('Wyst¹pi³ b³¹d podczas instalacji rozszerzenia: '+extentionName+'. Mo¿esz kontynuowaæ prace, ale zaleca siê zg³oszenie tego problemu administratorowi systemu'+#13#10#13#10#13#10+E.message);
             result := false;
             end;
          end;
      end;
      procedure getNextUpdate;
      begin
        while (i <> DBUpdates.Lines.Count-1) and (DBUpdates.lines[i]<>'### EXTENTION BEGIN') do inc(i);
        if i= DBUpdates.Lines.Count-1 then begin
            updateFound := false;
            exit;
        end;
        extentionName := Copy(DBUpdates.lines[i+1],20,200);
        extentionDate := Copy(DBUpdates.lines[i+2],10,200);
        i := i + 3;
        extentionSql := '';
        while DBUpdates.lines[i]<>'### EXTENTION END' do begin
            if extentionSql <> '' then extentionSql := extentionSql + #13#10;
            extentionSql := extentionSql + DBUpdates.lines[i];
            inc(i);
        end;
      end;
  begin
      i := 0;
      updateFound    := true;
      LastAutoUpdateDate := dmodule.dbgetSystemParam('LastAutoUpdateDate','1000-01-01');
      getNextUpdate;
      repeat
          if extentionDate > LastAutoUpdateDate then begin
              if ansiUpperCase(userName)<>'PLANNER' then begin
                   SError('Musisz wykonaæ aktualizacjê programu. Aby uruchomiæ aktualizacjê programu musisz zalogowaæ siê na konto u¿ytkownika PLANNER');
                  exit;
              end;
              if not ExecuteUpdate then exit;
          end;
          getNextUpdate;
      until updateFound=false;
  end;

  // TYMCZASOWE ROZWI¥ZANIE - DO SKASOWANIA PO 2027.12.31 (do tego czasu wszyscy pobior¹ aktualizacjê programu,
  // a bazy dostan¹ kolumny skryptem cd/serverInstall/updates/2026.10.25.sql).
  // Program korzysta z PERIODS.SUB_PERIOD_PARENT / SUB_PERIOD_NUM (tygodnie okresu - "Utwórz tygodnie"). Je¿eli w bazie
  // ich jeszcze nie ma, tworzymy je przy logowaniu, ¿eby nowa wersja programu nie koñczy³a siê b³êdem.
  // Bez komunikatów: u¿ytkownik bez uprawnieñ do zmiany tabeli PERIODS po prostu nic nie zmieni.
  procedure ensureSubPeriodColumns;
  begin
    //2026-11: the columns exist (almost always) - a query on PERIODS, without the slow dictionary view ALL_TAB_COLUMNS
    try
      with DModule.QWork do begin
        SQL.Text := 'select count(*) from planner.periods where 1 = 0 and sub_period_parent is null and sub_period_num is null';
        Open;
        Close;
      end;
      exit;
    except
    end;
    try
      with DModule.QWork do begin
        SQL.Text :=
          'declare'+cr+
          '  c number;'+cr+
          'begin'+cr+
          '  select count(*) into c from all_tab_columns'+cr+
          '   where owner = ''PLANNER'' and table_name = ''PERIODS'' and column_name in (''SUB_PERIOD_PARENT'', ''SUB_PERIOD_NUM'');'+cr+
          '  if c < 2 then'+cr+
          '    begin execute immediate ''alter table planner.periods add (sub_period_parent number)''; exception when others then null; end;'+cr+
          '    begin execute immediate ''alter table planner.periods add (sub_period_num number)''; exception when others then null; end;'+cr+
          '    begin execute immediate ''alter table planner.periods add constraint periods_sub_period_parent_fk foreign key (sub_period_parent) references planner.periods (id) on delete set null enable novalidate''; exception when others then null; end;'+cr+
          '    begin execute immediate ''create index planner.periods_sub_period_parent_i on planner.periods (sub_period_parent)''; exception when others then null; end;'+cr+
          '  end if;'+cr+
          'end;';
        ExecSQL;
      end;
    except
    end;
  end;

begin
  inherited;
  emergencyExit := false;
  dm.isSSOLogin := false;

  gProvider         := GetSystemParam('Provider', 'OraOLEDB.Oracle.1');
  CanShow           := False;
  GridPanel.Visible := False;

  logSession('LOGOFF'); // ponowne logowanie: wylogowanie poprzedniego u¿ytkownika (gdy by³ po³¹czony)
  DModule.CloseDBConnection(true);

  Result    := False;
  aUserName := nvl(getSystemParam('LoginUserName'),'PLANNER');
  aPassword := getSystemParam('LoginPassword');
  aDBName   := nvl(getSystemParam('LoginDataBaseName'),'XE');

  loginParamsDelivered := false;

  if (paramStr(1) <> '') and (paramStr(2) <> '') and (paramStr(3) <> '') and (StartUp) then
  begin
    aUserName := paramStr(1);
    aPassword := decryptPassword( paramStr(2) );
    aDBName   := nvl(paramStr(3), aDBName);
    loginParamsDelivered := true;
  end;

  StartUp := false;

  customConnectionString := GetSystemParam('ConnectionString', false);

  if GetSystemParam('AutoLogin')<>'Yes' then begin
    if customConnectionString <> '' then begin
      FCustomConnectionString.connectionString.Text :=  customConnectionString;
      FCustomConnectionString.BLogin.Caption := GetSystemParam('ConnectionStringLabel', false);
      if FCustomConnectionString.ShowModal = mrOK
        then  customConnectionString :=  FCustomConnectionString.connectionString.Text
        else  customConnectionString :=  '';
    end;
  End;


  if customConnectionString <> '' then begin
	   DModule.ADOConnection.ConnectionString := customConnectionString;
	   Try
       loginStep('start', 5);
		   dmodule.ADOConnection.CommandTimeout := 60000;
		   dmodule.ADOConnection.Open;
		   dmodule.ADOConnection.BeginTrans;
       SetSystemParam('AutoLogin', 'Yes');
       isSSOLogin := true;
	   Except
		  on E:EDatabaseError do begin SetSystemParam('AutoLogin', 'No'); loginDone; SError('Problem z logowaniem:'+CR+E.Message); end;
		  on E:exception      do begin SetSystemParam('AutoLogin', 'No'); loginDone; SError('Problem z logowaniem:'+CR+E.Message); end;
	   End;
  end
  else begin
	  userCancelled := false;
	  repeat
		if not loginParamsDelivered then
		  If Login(aDBName, aUserName, aPassword) = mrOK Then begin
			loginParamsDelivered := true;
			setSystemParam('LoginDataBaseName', aDBName);
			setSystemParam('LoginUserName', aUserName);
		  end else
			userCancelled := true;

		if loginParamsDelivered then
		Begin
		 if upperCase(aDBName) = 'DOK'          then aDBName := 'devdokplaner.wat.edu.pl:1521/xepdb1';
		 if upperCase(aDBName) = 'PLANSOFTORG'  then aDBName := 'plansoftOrg:1521/xe';
		 if upperCase(aDBName) = 'PLANSOFT'     then aDBName := 'plansoft:1521/xe';
		 if upperCase(aDBName) = 'XE'            then aDBName := '127.0.0.1:1521/xe';

		 DM.UserName  := aUserName;
		 DM.Password  := aPassword;
		 DM.DBname    := aDBName;
		 DModule.ADOConnection.ConnectionString := 'Provider='+gProvider+';Password='+aPassword+';Persist Security Info=True;User ID='+aUserName+';Data Source='+aDBName
		                                            +';FetchSize=500'; // OraOLEDB: rows fetched per round trip (default 100)
												  //Provider=OraOLEDB.Oracle.1;Password=4154;Persist Security Info=True;User ID=planner;Data Source=planner.wat.edu.pl:1522/planner

		 Try
		   //dmodule.ADOConnection.Attributes :=  dmodule.ADOConnection.Attributes + [xaCommitRetaining];
		   //dmodule.ADOConnection.Attributes :=  dmodule.ADOConnection.Attributes + [xaAbortRetaining];
		   loginStep('start', 5);
		   dmodule.ADOConnection.CommandTimeout := 60000;
		   dmodule.ADOConnection.Open;
		   dmodule.ADOConnection.BeginTrans;
		 Except
			on E:EDatabaseError do begin loginDone; SError('Problem z logowaniem:'+CR+E.Message); loginParamsDelivered := false; aPassword := ''; end;
			on E:exception      do begin loginDone; SError('Problem z logowaniem:'+CR+E.Message); loginParamsDelivered := false; aPassword := ''; end;
		 End;
		End;
	  until DModule.ADOConnection.Connected or userCancelled;
  end;


  Result :=  DModule.ADOConnection.Connected;
  If Not Result Then begin loginDone; Exit; end;
  loginStep('po³¹czenie', 15);

  // przed pierwszym wywo³aniem planner_utils - pakiet przy inicjalizacji sprawdza wersjê programu (min_app_version)
  setSessionAppVersion;

  //set the role
  DModule.SQL(DModule.AdditionalPerrmisions.Strings[0]);
  DModule.SQL('ALTER SESSION SET NLS_SORT=POLISH');
  DModule.SQL('ALTER SESSION SET NLS_LANGUAGE = POLISH');
  loginStep('sesja', 20);

  If Not Assigned(FLegend) Then FLegend := TFLegend.Create(Application);
  dmodule.pResCatId0 := nvl( getSystemParam('RESOURCE_CATEGORY_ID0')  , dmodule.dbgetSystemParam('RESOURCE_CATEGORY_ID0'));
  dmodule.pResCatId1 := nvl( getSystemParam('RESOURCE_CATEGORY_ID1')  , dmodule.dbgetSystemParam('RESOURCE_CATEGORY_ID1'));

  //set abolition time = sysdate
  with dmodule do
  if dbgetSystemParam('PLANOWANIE.LICENCE_FOR') <> 'Wersja demonstracyjna' then begin
    if dbgetSystemParam('FIRST_LOGON_FLAG','Y')='Y' then begin
      //dbEncSetSystemParam('ABOLITION_TIME', currentYear + '.' + currentMonth + '.' + currentDay );
      dbEncSetSystemParam('ABOLITION_TIME', '2012.01.30' );
      dbSetSystemParam('FIRST_LOGON_FLAG','N');
    end;
  end;

  dmodule.pAbolitionTime := dmodule.dbEncGetSystemParam( 'ABOLITION_TIME' ) ;

  onpResCatId0Change;
  onpResCatId1Change;

  fprogramSettings.loadConfiguration;
  loginStep('konfiguracja', 30);

  If  0=StrToInt(DModule.SingleValue2('select count(1) from SYS.DBA_ROLE_PRIVS WHERE GRANTEE=USER AND GRANTED_ROLE=''PLA_PERMISSION''')) Then Begin
    SError('Nie masz uprawnieñ do korzystania z aplikacji - brak nadanych uprawnieñ');
    Result := False;
    Exit;
  End;

  loginStep('uprawnienia', 35);
  ensureSubPeriodColumns; // TYMCZASOWE - do skasowania po 2027.12.31, zob. wy¿ej
  autoUpdate;
  setHistoryEnabled;
  loginStep('aktualizacje bazy', 45);

  //if dmodule.SingleValue('select count(*) from grids') = '0' then uutilities.importPreviousGridSettings;

  Try
    dm.UserName  := DModule.SingleValue('SELECT NAME, ID, IS_ADMIN, EDIT_ORG_UNITS, EDIT_FLEX, LOG_CHANGES, IS_INTEGRATED, EDIT_RESERVATIONS, edit_sharing, Can_Edit_L, Can_Edit_G, '
        +'Can_Edit_R, Can_Edit_S, Can_Edit_F, Can_Delete, Can_Insert, Can_Edit_O, Can_Edit_D, first_Resource_Flag, EDIT_OBJ_PERMISSIONS, CAN_RUN_INTEGRATION FROM PLANNERS WHERE NAME=USER');
    UserID           := DModule.QWork.Fields[1].AsString;
    if UserID='' then begin
      SError('Brak uprawnieñ do korzystania z Aplikacji. '+cr+cr+'Skontaktuj siê z administratorem systemu w celu dodania planisty za pomoc¹ menu Dane | Planiœci.');
      dmodule.CloseDBConnection(false);
      Result := False;
      exit;
    end;
    isAdmin          := DModule.QWork.Fields[2].AsString = '+';
    EditOrgUnits     := DModule.QWork.Fields[3].AsString = '+';
    EditFlex         := DModule.QWork.Fields[4].AsString = '+';
    LogChanges       := DModule.QWork.Fields[5].AsString = '+';
    isIntegrated     := DModule.QWork.Fields[6].AsString = '+';
    editReservations := DModule.QWork.Fields[7].AsString = '+';
    editSharing      := DModule.QWork.Fields[8].AsString = '+';
    CanEditL      := DModule.QWork.Fields[9].AsString = '+';
    CanEditG      := DModule.QWork.Fields[10].AsString = '+';
    CanEditR      := DModule.QWork.Fields[11].AsString = '+';
    CanEditS      := DModule.QWork.Fields[12].AsString = '+';
    CanEditF      := DModule.QWork.Fields[13].AsString = '+';
    CanDelete     := DModule.QWork.Fields[14].AsString = '+';
    CanInsert     := DModule.QWork.Fields[15].AsString = '+';
    CanEditO      := DModule.QWork.Fields[16].AsString = '+';
    CanEditD      := DModule.QWork.Fields[17].AsString = '+';
    CanEditAll  := CanEditL and CanEditG and CanEditR and CanEditS and CanEditF and CanEditO and CanEditD;
    gFirstResourceFlag := DModule.QWork.Fields[18].AsString = '+';
    EditObjPermisions := DModule.QWork.Fields[19].AsString = '+';
    CanRunIntegration := DModule.QWork.Fields[20].AsString = '+';

    activePulpit := StrToInt( DModule.dbGetSystemParam(upperCase(username)+'.ACTIVEPULPIT', '1') );

    ppaddL.Enabled := canEditL;
    ppminusL.Enabled := canEditL;
    ppAddG.Enabled := canEditG;
    ppminusG.Enabled := canEditG;
    ppAddR.Enabled := canEditR;
    ppminusR.Enabled := canEditR;
    ppchangeS.Enabled := canEditS;
    ppminusS.Enabled := canEditS;
    ppchangeF.Enabled := canEditF;

    ppDelete.Enabled := canDelete;
    bdelpopup.Enabled := canDelete or CanEditL or CanEditG or CanEditR or CanEditS or CanEditF or CanEditO or CanEditD;

    ppAddO.Enabled := canEditO;
    ppChangeO.Enabled := canEditO;
    ppchangeClass.Enabled := canEditAll;
    Cdesc1.Enabled := canEditD;
    Cdesc2.Enabled := canEditD;
    Cdesc3.Enabled := canEditD;
    Cdesc4.Enabled := canEditD;
    ppminusO.Enabled := canEditO;
    Ddesc1.Enabled := canEditD;
    Ddesc2.Enabled := canEditD;
    Ddesc3.Enabled := canEditD;
    Ddesc4.Enabled := canEditD;
  Except dm.UserName := ''; SError('Wyst¹pi³ b³¹d krytyczny podczas wykonywania zapytania SELECT * FROM PLANNERS WHERE NAME=USER'); raise; End;

  loginStep('planista', 50);
  dmodule.DbversionInstalled := dmodule.SingleValue('select max(name) from system_parameters where name like ''VERSION%'' order by name desc');
  setUserOrRoleId;

  isUSOSInstalled := dmodule.dbgetSystemParam('USOS_CYKL')<>'';
  BFastSearchNew.Visible := isIntegrated = false;

  buildMenu;
  loginStep('menu', 55);

  dmodule.loadMap('select id,NVL(COLOUR,0) from lecturers order by id', MapLecColors, true);
  dmodule.loadMap('select id,NVL(COLOUR,0) from groups order by id', MapGroColors, true);
  dmodule.loadMap('select id,NVL(COLOUR,0) from rooms order by id', MapRomColors, true);
  //
  dmodule.loadMap('select lpad(id,10,''0''), upper(last_name||'' ''||first_name) from lecturers order by id', MapLecNames, true);
  dmodule.loadMap('select id, decode(type,''USER'','''',''ROLE'',''Autoryzacja:'',''Zewn.'') || name from planners where (id in (select rol_id from ROL_PLA where pla_id = '+UserID+')) or ('+iif(editSharing,'0=0',' name='''+dm.UserName+'''')+') order by decode(type,''USER'','''',''ROLE'',''Autoryzacja:'',''Zewn.'') || name', MapPlanners, false);
  dmodule.loadMap('select name, parent from planners', MapPlannerSupervisors, true);
  loginStep('s³owniki', 65);


  If FcellLayout.D1.ItemIndex = -1 Then FcellLayout.D1.ItemIndex := getItemIndex(FcellLayout.D1, 'NONE');
  If FcellLayout.D2.ItemIndex = -1 Then FcellLayout.D2.ItemIndex := getItemIndex(FcellLayout.D2, 'NONE');
  If FcellLayout.D3.ItemIndex = -1 Then FcellLayout.D3.ItemIndex := getItemIndex(FcellLayout.D3, 'NONE');
  If FcellLayout.D4.ItemIndex = -1 Then FcellLayout.D4.ItemIndex := getItemIndex(FcellLayout.D4, 'NONE');
  If FcellLayout.D5.ItemIndex = -1 Then FcellLayout.D5.ItemIndex := getItemIndex(FcellLayout.D5, 'NONE');
  If FcellLayout.D6.ItemIndex = -1 Then FcellLayout.D6.ItemIndex := getItemIndex(FcellLayout.D6, 'NONE');
  If FcellLayout.D7.ItemIndex = -1 Then FcellLayout.D7.ItemIndex := getItemIndex(FcellLayout.D7, 'NONE');
  If FcellLayout.D8.ItemIndex = -1 Then FcellLayout.D8.ItemIndex := getItemIndex(FcellLayout.D8, 'NONE');

  //load DB Messages
  DBMap.init;
  loginStep('komunikaty', 70);

  CanShow := True;
  LoadPulpit;
  loginStep('pulpit', 80);
  FCellLayout.initTabs; // 2026-12: uk³ad komórki z bie¿¹cej zak³adki okna wygl¹du komórki (ma pierwszeñstwo przed pulpitem)

  //ConFormChange(nil);
  FCellLayout.refreshLayout;
  loginStep('uk³ad komórek', 85);

  //fmain.wlog('killSessions: Start');
  //try
  //if dmodule.SingleValue('select planner_utils.killSessions from dual')='Y' then
  //   if not silentMode then SError('Aby unikn¹æ blokad skasowano z serwera Twoje poprzednie sesje');
  //except
  //  on E:exception  do
  //    SError('Brak zainstalowanego sk³adnika do kasowania poprzednich sesji.'+cr+'Dostawca pomo¿e w rozwi¹zaniu problemu, zadzwoñ pod numer +48 604224658.'+cr+'Problem nie jest krytyczny, mo¿esz kontynuowaæ pracê.');
  //End;
  //fmain.wlog('killSessions: Done');

  logSession('LOGON');

  commandLineProcessing;

  if not silentMode then begin
      Timer1.Enabled := True;
      //TimerShapesEngine.Enabled := True;
      AutoSaveCounterDown := -1;
      AutoSaver.Enabled := True;
  end;
  loginStep('zakoñczenie logowania', 88);
  fmain.wlog('Logon: Done');
end;


procedure TFMain.copyArea;
begin
  InvalidateGridArea(gridSelectionLeft, gridSelectionRight, gridSelectionTop, gridSelectionBottom); //2026-11: remove the previous frame
  gridSelectionLeft   := grid.Selection.Left;
  gridSelectionRight  := grid.Selection.Right;
  gridSelectionTop    := grid.Selection.Top;
  gridSelectionBottom := grid.Selection.Bottom;
  gridSelectionMode   := clGreen;
  //2026-11: was refreshGridAndLegend - only the frame changes, so repaint only the marked area (no flicker)
  InvalidateGridArea(gridSelectionLeft, gridSelectionRight, gridSelectionTop, gridSelectionBottom);
  HeaderGrid.Visible := true;
  refreshPanels;
end;

procedure TFMain.cutArea;
begin
  InvalidateGridArea(gridSelectionLeft, gridSelectionRight, gridSelectionTop, gridSelectionBottom); //2026-11: remove the previous frame
  gridSelectionLeft   := grid.Selection.Left;
  gridSelectionRight  := grid.Selection.Right;
  gridSelectionTop    := grid.Selection.Top;
  gridSelectionBottom := grid.Selection.Bottom;
  gridSelectionMode   := clRed;
  //2026-11: was refreshGridAndLegend - only the frame changes, so repaint only the marked area (no flicker)
  InvalidateGridArea(gridSelectionLeft, gridSelectionRight, gridSelectionTop, gridSelectionBottom);
  HeaderGrid.Visible := true;
  refreshPanels;

end;

procedure TFMain.pasteArea;
  var dx, dy : integer;
      myRect: TGridRect;
begin
	dx := grid.Selection.Left - gridSelectionLeft;
	dy := grid.Selection.Top - gridSelectionTop;
	//clear selection
	myRect.Left   := gridSelectionLeft;
	myRect.Right  := gridSelectionRight;
	myRect.Top    := gridSelectionTop;
	myRect.Bottom := gridSelectionBottom;
	grid.Selection        := myRect;
	if gridSelectionMode = clRed then begin
	 //clear selection
	 gridSelectionLeft   := -1;
	 gridSelectionRight  := -1;
	 gridSelectionTop    := -1;
	 gridSelectionBottom := -1;
	end;
	//move
	modifyClasses ( dx, dy, iif(gridSelectionMode = clRed,clMove,clCopy),'','');
  refreshGridAndLegend;
end;

procedure TFMain.clearSelection;
begin
  InvalidateGridArea(gridSelectionLeft, gridSelectionRight, gridSelectionTop, gridSelectionBottom); //2026-11: remove the frame
  gridSelectionLeft   := -1;
  gridSelectionRight  := -1;
  gridSelectionTop    := -1;
  gridSelectionBottom := -1;
  //2026-11: was refreshGridAndLegend - only the frame changes, so repaint only the marked area (no flicker)
  HeaderGrid.Visible := true;
  refreshPanels;
end;

procedure TFMain.deleteLecFromSelection;
Var KeyValues : String;
begin
  if TabViewType.TabIndex = 0 then
   if question(
       format('Wybrano polecenie od³¹czenia. Spowoduje to, ¿e %s znikn¹ z bie¿acego arkusza, o ile bie¿¹cy: %s zostanie od³¹czony. Czy kontynuowaæ ?', [fprogramsettings.profileObjectNameClasses.Text, fprogramsettings.profileObjectNameL.Text ])
      ) <> id_yes then exit;
  if not unplugAll then begin
    If LECTURERSShowModalAsMultiSelect(KeyValues,'','0=0','') = mrOK Then Begin
      modifyClasses(0,0,clDeleteLec,keyValues,'');
    end;
  end else
    modifyClasses(0,0,clDeleteLec,'' {keyValue},'');

  refreshGridAndLegend;
end;

procedure TFMain.deleteGroFromSelection;
Var KeyValues : String;
begin
  if TabViewType.TabIndex = 1 then
   if question(
       format('Wybrano polecenie od³¹czenia. Spowoduje to, ¿e %s znikn¹ z bie¿acego arkusza, o ile bie¿¹cy: %s zostanie od³¹czony. Czy kontynuowaæ ?', [fprogramsettings.profileObjectNameClasses.Text, fprogramsettings.profileObjectNameG.Text ])
   ) <> id_yes then exit;

  if not unplugAll then begin
    If GROUPSShowModalAsMultiSelect(KeyValues,'','0=0','') = mrOK Then begin
      modifyClasses(0,0,clDeleteGro,KeyValues,'');
    end;
  end else
    modifyClasses(0,0,clDeleteGro,''{keyValue},'');

  refreshGridAndLegend;
end;

procedure TFMain.deleteResFromSelection;
Var KeyValues : String;
    KeyValue  : string;
begin
  if TabViewType.TabIndex = 2 then
   if question(
       format('Wybrano polecenie od³¹czenia. Spowoduje to, ¿e %s znikn¹ z bie¿acego arkusza, o ile bie¿¹cy zasób zostanie od³¹czony. Czy kontynuowaæ ?', [fprogramsettings.profileObjectNameClasses.Text])
   ) <> id_yes then exit;

  keyValue := '';
  if not unplugAll then begin
    If ROOMSShowModalAsMultiSelect(dmodule.pResCatId0,'',KeyValues,'0=0','') = mrOK Then begin
        modifyClasses(0,0,clDeleteRes,keyValues,'');
    end;
  end else
     modifyClasses(0,0,clDeleteRes,'' {keyValue},'');

  refreshGridAndLegend;
end;

procedure TFMain.deleteOwnerFromSelection;
var keyValue : shortString;
begin
  keyValue := '';
  if not unplugAll then begin
    If PLANNERSShowModalAsSelect(KeyValue,'0=0') <> mrOK Then exit;
    KeyValue := DModule.SingleValue('SELECT NAME FROM PLANNERS WHERE ID='+KeyValue);
  end;

  modifyClasses(0,0,clDeleteOwner,keyValue,'');
  refreshGridAndLegend;
end;

procedure TFMain.deleteSubFromSelection;
begin
  modifyClasses(0,0,clDeleteSub,'','');
  refreshGridAndLegend;
end;

procedure TFMain.deleteDescFromSelection(i : integer);
begin
  modifyClasses(0,0,clDeleteDesc1+i-1,'','');
  refreshGridAndLegend;
end;

procedure TFMain.attachLec;
Var KeyValues : String;
    KeyValue  : string;
    t         : integer;
begin
  KeyValue := '';
  If LECTURERSShowModalAsMultiSelect(KeyValues,'','0=0','') = mrOK Then Begin
    // 2026-12: "Gdy nie ma" - all the chosen objects in one change: the condition "the class has none yet" is checked
    // once, before attaching. One change per object (as before) attached only the first one - for the next ones
    // the class already had the first one, so "Gdy nie ma" skipped them.
    if exitIfAnyExists then
      modifyClasses(0,0,clAttachLec,StringReplace(KeyValues, ',', ';', [rfReplaceAll]),'', true)
    else
    for t := 1 to wordCount(KeyValues, [',']) do begin
      KeyValue := extractWord(t,KeyValues, [',']);
      modifyClasses(0,0,clAttachLec,KeyValue,'', exitIfAnyExists);
    end;
    refreshGridAndLegend;
  end;
end;

procedure TFMain.attachGro;
Var KeyValues : String;
    KeyValue  : string;
    t         : integer;
begin
  KeyValue := '';
  If GROUPSShowModalAsMultiSelect(KeyValues,'','0=0','') = mrOK Then
  Begin
    // 2026-12: "Gdy nie ma" - all the chosen objects in one change: the condition "the class has none yet" is checked
    // once, before attaching. One change per object (as before) attached only the first one - for the next ones
    // the class already had the first one, so "Gdy nie ma" skipped them.
    if exitIfAnyExists then begin
      // more than one object - the same licence check as in the loop below (without it: the first object only)
      if (wordCount(KeyValues, [',']) > 1) and not elementEnabled('"Operacje grupowe-wiele zasobów"','2018.07.07', false) then
        KeyValues := extractWord(1, KeyValues, [',']);
      modifyClasses(0,0,clAttachGro,StringReplace(KeyValues, ',', ';', [rfReplaceAll]),'', true);
    end else
    for t := 1 to wordCount(KeyValues, [',']) do begin
      KeyValue := extractWord(t,KeyValues, [',']);
      modifyClasses(0,0,clAttachGro,KeyValue,'', exitIfAnyExists);
      if not elementEnabled('"Operacje grupowe-wiele zasobów"','2018.07.07', false) then exit;
    end;
    refreshGridAndLegend;
  end;
end;

procedure TFMain.attachRes;
Var KeyValues : String;
    KeyValue  : string;
    t         : integer;
begin
  KeyValue := '';
  If ROOMSShowModalAsMultiSelect(dmodule.pResCatId0,'',KeyValues,'0=0','') = mrOK Then
  Begin
    // 2026-12: "Gdy nie ma" - all the chosen objects in one change: the condition "the class has none yet" is checked
    // once, before attaching. One change per object (as before) attached only the first one - for the next ones
    // the class already had the first one, so "Gdy nie ma" skipped them.
    if exitIfAnyExists then begin
      // more than one object - the same licence check as in the loop below (without it: the first object only)
      if (wordCount(KeyValues, [',']) > 1) and not elementEnabled('"Operacje grupowe-wiele zasobów"','2018.07.07', false) then
        KeyValues := extractWord(1, KeyValues, [',']);
      modifyClasses(0,0,clAttachRes,StringReplace(KeyValues, ',', ';', [rfReplaceAll]),'', true);
    end else
    for t := 1 to wordCount(KeyValues, [',']) do begin
      KeyValue := extractWord(t,KeyValues, [',']);
      modifyClasses(0,0,clAttachRes,KeyValue,'', exitIfAnyExists);
      if not elementEnabled('"Operacje grupowe-wiele zasobów"','2018.07.07', false) then exit;
    end;
    refreshGridAndLegend;
  end;
end;

procedure TFMain.attachOwner;
Var KeyValue : ShortString;
begin
  KeyValue := '';
  If PLANNERSShowModalAsSelect(KeyValue,'0=0') = mrOK Then
  Begin
    KeyValue := DModule.SingleValue('SELECT NAME FROM PLANNERS WHERE ID='+KeyValue);
    modifyClasses(0,0,clAttachOwner,KeyValue,'', false);
    refreshGridAndLegend;
  end;
end;

procedure TFMain.changeSub;
Var KeyValue, KeyValueDsp : ShortString;
begin
  KeyValue := '';
  If SUBJECTSShowModalAsSelect(KeyValue,'') = mrOK Then
  Begin
    KeyValueDsp := dmodule.SingleValue('select name from subjects where id='+keyValue);
    modifyClasses(0,0,clChangeSub,KeyValue,KeyValueDsp);
    refreshGridAndLegend;
  end;
end;

procedure TFMain.changeFor;
Var KeyValue, KeyValueDsp : ShortString;
begin
  KeyValue := '';
  If FORMSShowModalAsSelect(KeyValue,'') = mrOK Then
  Begin
    KeyValueDsp := dmodule.SingleValue('select name||''(''||abbreviation||'')'' from forms where id='+keyValue);
    modifyClasses(0,0,clChangeFor,KeyValue,KeyValueDsp);
    refreshGridAndLegend;
  end;
end;

procedure TFMain.changeOwner;
Var KeyValue : ShortString;
begin
  KeyValue := '';

  If PLANNERSShowModalAsSelect(KeyValue,'0=0') = mrOK Then
  Begin
    keyValue := DModule.SingleValue('SELECT NAME FROM PLANNERS WHERE ID='+KeyValue);
    modifyClasses(0,0,clChangeOwner,KeyValue,'');
    refreshGridAndLegend;
  end;
end;

procedure TFMain.changeCColor;
Var keyValue : ShortString;
begin
  KeyValue := '';

  If ColorDialog.Execute Then
  Begin
    keyValue := intToStr ( ColorDialog.Color );
    modifyClasses(0,0,clChangeCColor,keyValue,'');
    refreshGridAndLegend;
  end;
end;

procedure TFMain.changeDesc(i : integer);
Var KeyValue : ShortString;
begin
  KeyValue := '';
  If FIN_LOOKUP_VALUESShowModalAsMultiselectExt(FProgramSettings.getClassDescPlural(i),KeyValue) = mrOK Then
  Begin
    modifyClasses(0,0,clChangeDesc1+i-1,KeyValue,'');
    refreshGridAndLegend;
  end;
end;


procedure TFMain.GridKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  inherited;
 Case Key Of
  45:if canInsert then bAddClassClick(nil);
  13:GridDblClick(nil);
  32:begin
       FMain.set_tmp_selected_dates;
       showClasses(true,true, true);
     end;
  46:if canDelete then BDeleteClassClick(nil);
  {c}67:if ssCtrl in Shift then copyArea;
  {x}88:if ssCtrl in Shift then cutArea;
  {v}86:if ssCtrl in Shift then pasteArea;
 End;
end;

Function TFMain.GetClassByRowCol(Col, Row: Integer; Var Class_ : TClass_ ) : Integer;
Var  Status : Integer;
Begin
 Status := ClassNotFound; // default for tabs with no single-class lookup here (e.g. 5=Przedmiot, read-only, several classes per cell)
 If convertGrid.ColRowToDate(AObjectId, TS,Zajecia,Col,Row) = ConvClass Then Begin
      Case TabViewType.TabIndex Of
       0: ClassByLecturerCaches.LGetClass(TS, Zajecia, iif(AObjectId = -1, ConLecturer.Text, intToStr(AObjectId)), Status, Class_);
       1: ClassByGroupCaches.GetClass   (TS, Zajecia, iif(AObjectId = -1, ConGroup.Text,    intToStr(AObjectId)), Status, Class_);
       2: ClassByRoomCaches.GetClass    (TS, Zajecia, iif(AObjectId = -1, conResCat0.Text,  intToStr(AObjectId)), Status, Class_);
       3: ClassByResCat1Caches.GetClass (TS, Zajecia, iif(AObjectId = -1, CONResCat1.Text,  intToStr(AObjectId)), Status, Class_);
      End;
      Result := Status;
 End Else Result := ClassNotFound;
end;

procedure TFMain.BEditClassClick(Sender: TObject);
 Var Class_ : TClass_;
     cellStatus  : Integer;
     cellClasses : TClassArray;

 // 2026-12 (exclusions of groups): a cell with classes of several excluded groups - choose one class
 function pickExcludedClass : integer;
 var ids : string;
     k   : integer;
     kv  : ShortString;
 begin
   result := -1;
   ids := '';
   for k := 0 to High(cellClasses) do ids := merge(ids, IntToStr(cellClasses[k].id), ',');
   if ids = '' then exit;
   kv := '';
   if UFLookupWindow.LookupWindow(False, DModule.ADOConnection, 'CLASSES CLA, SUBJECTS SUB, FORMS FRM', 'CLA.ID',
        'CLA.CALC_GROUPS, SUB.NAME, FRM.ABBREVIATION, CLA.CALC_LECTURERS, CLA.CALC_ROOMS',
        'Grupy,Przedmiot,Forma,Wyk³adowcy,Sale', 'CLA.CALC_GROUPS',
        'SUB.ID (+)= CLA.SUB_ID AND FRM.ID = CLA.FOR_ID AND CLA.ID IN ('+ids+')', '', kv, '150,250,60,200,150') = mrOK then
     result := StrToIntDef(kv, -1);
 end;
begin
 ftoolwindow.Hide;
 fcellLayout.Hide;
 If TabViewType.TabIndex = 4 Then Begin InvertReservations; Exit; End;
 If TabViewType.TabIndex = 5 Then Exit; // Przedmiot is a read-only view - a cell can hold several classes, no single-class action applies

 cellStatus  := GetClassByRowCol(Grid.Col, Grid.Row, Class_);
 cellClasses := gCellClasses;
 If (cellStatus = ClassFound) or (cellStatus = ClassMulti) Then Begin
   askWeekSyncOnceADay;
   if (cellStatus = ClassMulti) or (Class_.owner ='AUTO') then begin
      FMain.set_tmp_selected_dates;
      classForEdition := -1;
      if cellStatus = ClassMulti then classForEdition := pickExcludedClass
                                 else showClasses(false,true, false);
      if (classForEdition <> -1) then begin
        convertGrid.ColRowToDate(AObjectId, TS,Zajecia,Grid.Selection.Left,Grid.Selection.Top);

        dmodule.SingleValue('select * from classes, forms where forms.id = for_id and classes.id='+inttostr(classForEdition));
        with dmodule.QWork do begin
          FDetails.SetValues(
              TS
            , Zajecia
            , classForEdition
            , fieldByName('CALC_LEC_IDS').AsString
            , fieldByName('CALC_GRO_IDS').AsString
            , fieldByName('CALC_ROM_IDS').AsString
            , fieldByName('calc_rescat_ids').AsString
            , fieldByName('SUB_ID').AsInteger
            , fieldByName('FOR_ID').AsInteger
            , fieldByName('Fill').AsInteger
            , fieldByName('colour').AsInteger
            , fieldByName('KIND').AsString
            , TabViewType.TabIndex
            , fieldByName('Created_by').AsString
            , fieldByName('Owner').AsString
            , fieldByName('desc1').AsString
            , fieldByName('desc2').AsString
            , fieldByName('desc3').AsString
            , fieldByName('desc4').AsString
          );
        end;
        InsertClasses;
      end;
      deepRefreshDelayed;
   end
   else
   begin
     Zajecia := -1;
     if (Grid.Selection.Left=Grid.Selection.Right) and (Grid.Selection.Top=Grid.Selection.Bottom) then
       If convertGrid.ColRowToDate(AObjectId, TS,Zajecia,Grid.Selection.Left,Grid.Selection.Top) <>ConvClass Then Zajecia := -1;

     FDetails.SetValues(
         TS
       , Zajecia
       //Pass currentClassId ONLY if one cell is selected. currentClassId does not make sense for the block of classes
       //currentClassId decides if use can edit the class
       , iif((Grid.Selection.Left=Grid.Selection.Right) and (Grid.Selection.Top=Grid.Selection.Bottom),Class_.id,-1)
       , Class_.CALC_LEC_IDS
       , Class_.CALC_GRO_IDS
       , Class_.CALC_ROM_IDS
       , Class_.calc_rescat_ids
       , Class_.SUB_ID
       , Class_.FOR_ID
       , Class_.Fill
       , Class_.class_colour
       , Class_.FOR_KIND
       , TabViewType.TabIndex
       , Class_.Created_by
       , Class_.Owner
       , Class_.desc1
       , Class_.desc2
       , Class_.desc3
       , Class_.desc4
     );
     InsertClasses;
   end;
 End Else Begin SError('W siatce zaznacz komórkê do edycji'); End;
 refreshPanels;
end;

procedure TFMain.GridDblClick(Sender: TObject);
Var Class_ : TClass_;
begin
  If TabViewType.TabIndex = 4 Then begin InvertReservations; exit; end;
  If TabViewType.TabIndex = 5 Then begin ShowSubjectCellNavigation; exit; end;
  If GetClassByRowCol(Grid.Col, Grid.Row, Class_) in [ClassFound, ClassMulti] // 2026-12: ClassMulti - choose from a list
      Then bEditClassClick(nil)
      Else if canInsert then Fmain.AddClassToGrid(gFirstResourceFlag);
end;

// Przedmiot (subject) view double-click: the cell can hold several classes with different
// lecturers/groups/rooms, so instead of editing one class this offers the existing "Nawigacja"
// popup (the same one used from Legend's counter grid) to jump to one of the involved
// lecturer/group/room schedules - one row per object (any count), not one comma-joined label.
procedure TFMain.ShowSubjectCellNavigation;
var classList : TClassArray;
    n, t : Integer;
    itemsL, itemsG, itemsR, itemsS, itemsF : TStringList;

  procedure AppendUniqueItem(list : TStringList; id, dispName : string);
  var k : Integer;
      idPrefix : string;
      found : Boolean;
  begin
    if id = '' then Exit;
    idPrefix := id + '|';
    found := False;
    for k := 0 to list.Count - 1 do
      if Pos(idPrefix, list[k]) = 1 then begin found := True; break; end;
    if not found then list.Add(id + '|' + dispName);
  end;

begin
  if convertGrid.ColRowToDate(AObjectId, TS, Zajecia, Grid.Col, Grid.Row) <> ConvClass then Exit;

  classList := ClassBySubjectCaches.GetClasses(TS, Zajecia, StrToInt(conPeriod.Text), ConSubject.Text);
  if Length(classList) = 0 then Exit;

  itemsL := TStringList.Create;
  itemsG := TStringList.Create;
  itemsR := TStringList.Create;
  itemsS := TStringList.Create;
  itemsF := TStringList.Create;
  try
    for n := 0 to High(classList) do begin
      for t := 1 to WordCount(classList[n].calc_lec_ids, [';']) do
        AppendUniqueItem(itemsL, ExtractWord(t, classList[n].calc_lec_ids, [';']), ExtractWord(t, classList[n].CALC_LECTURERS, [';']));

      for t := 1 to WordCount(classList[n].calc_gro_ids, [';']) do
        AppendUniqueItem(itemsG, ExtractWord(t, classList[n].calc_gro_ids, [';']), ExtractWord(t, classList[n].CALC_GROUPS, [';']));

      for t := 1 to WordCount(classList[n].calc_rom_ids, [';']) do
        AppendUniqueItem(itemsR, ExtractWord(t, classList[n].calc_rom_ids, [';']), ExtractWord(t, classList[n].CALC_ROOMS, [';']));
    end;

    FLegendNavigation.Open(itemsL, itemsG, itemsR, itemsF, itemsS);

    if FLegendNavigation.selectedOption='dspL' then begin TabViewType.TabIndex := 0; ConLecturer.Text := FLegendNavigation.selectedId; end;
    if FLegendNavigation.selectedOption='dspG' then begin TabViewType.TabIndex := 1; ConGroup.Text := FLegendNavigation.selectedId; end;
    if FLegendNavigation.selectedOption='dspR' then begin TabViewType.TabIndex := 2; conResCat0.Text := FLegendNavigation.selectedId; end;

    if FLegendNavigation.selectedOption='EditL' then LECTURERSShowModalAsSingleRecord(aedit, FLegendNavigation.selectedId);
    if FLegendNavigation.selectedOption='EditG' then GROUPSShowModalAsSingleRecord(aedit, FLegendNavigation.selectedId);
    if FLegendNavigation.selectedOption='EditR' then ROOMSShowModalAsSingleRecord(aedit, FLegendNavigation.selectedId);

    if FLegendNavigation.selectedOption='StatL' then OpenFGrouping('L', FLegendNavigation.selectedId);
    if FLegendNavigation.selectedOption='StatG' then OpenFGrouping('G', FLegendNavigation.selectedId);
    if FLegendNavigation.selectedOption='StatR' then OpenFGrouping('R', FLegendNavigation.selectedId);
  finally
    itemsL.Free; itemsG.Free; itemsR.Free; itemsS.Free; itemsF.Free;
  end;
end;

procedure TFMain.refreshLegend;
var CONDL, CONDG, CONDR : String;
    seeAvailChanged : boolean;
begin
 // "Gdzie mogê przenieœæ zajêcia?" wciœniêty: zaznaczono inne zajêcia - kropki zajêtoœci dla nich;
 // zaznaczenie komórki bez zajêæ - kropki znikaj¹ (przycisk pozostaje wciœniêty do zaznaczenia zajêæ)
 if seeAvailOn then begin
   seeAvailableCollect(seeAvailChanged);
   if seeAvailChanged then begin seeAvailableHint; seeAvailableReload; end;
 end;
 StatusBar.Panels[7].Text := '(' + inttostr(grid.Selection.Top) + ':' + inttostr(grid.Selection.Left) + ')    Suma: ' + inttostr ( (grid.Selection.Right - grid.Selection.Left + 1) * (grid.Selection.bottom - grid.Selection.top + 1) );
 if not flegend.Visible then exit;

 if FLegend.FLegendTabs.ActivePage <> FLegend.TabSheetCOUNTER then
 if (FLegend.FindMode.ItemIndex > 0 ) and FLegend.Visible then begin
   //if convertGrid.ColRowToDate(AObjectId, TS,Zajecia,aCol,aRow) = ConvClass then begin
     GetEnabledLGR(ConLecturer.Text, ConGroup.Text, conResCat0.Text, ConSubject.Text, ConForm.Text, dm.UserName , FLegend.FindMode.ItemIndex = 2, CONDL, CONDG, CONDR, '1');
     FLegend.SetWheres(CONDL, CONDG, CONDR);
   //end else begin
   //  FLegend.SetWheres('LECTURERS.ID IN (-1)','GROUPS.ID IN (-1)','ROOMS.ID IN (-1)');
   //end;
 end Else begin
   FLegend.SetWheres('0=0', '0=0', '0=0');
 end;
end;

procedure TFMain.GridSelectCell(Sender: TObject; ACol, ARow: Integer; var CanSelect: Boolean);

begin
  if ACol = 0 then ACol := Grid.Col;
  if ARow = 0 then ARow := Grid.Row;
  FillPanel(ACol, ARow);


end;

procedure TFMain.Ustawieniaprogramu1Click(Sender: TObject);
begin
  FLegend.SaveTimeTableNotes;
  dmodule.CommitTrans;
  With FSettings Do Begin
   Case TabViewType.TabIndex Of
    0: PageControl.ActivePage := TabSheetL;
    1: PageControl.ActivePage := TabSheetG;
    2: PageControl.ActivePage := TabSheetR;
    3: PageControl.ActivePage := TabSheetR;
    5: PageControl.ActivePage := TabSheetS;
   End;
   ShowModal;
   DeepRefreshImmediate('DeepRefreshButtonClick');
  End;
end;

procedure TFMain.GenerateWWW(pgentype : integer);
Begin
 dmodule.CommitTrans;
 //2026-12: FProgress while the window is opened (the lists of the period take a few seconds) - FormShow hides it
 progressBegin(5, 'Otwieranie okna Tworzenie witryny www');
 FWWWGenerator := nil;
 try
   FWWWGenerator := TFWWWGenerator.Create(Application);
   FWWWGenerator.openProgress := true;
   progressSet(10);
   FWWWGenerator.currentPeriod.Text := conPeriod.Text;
   //2026-11: website: a week chosen in the main window - its semester (the parent period)
   if (pgentype = 0) and not isBlank(conPeriod.Text) then
     FWWWGenerator.currentPeriod.Text := NVL(DModule.SingleValue('select sub_period_parent from periods where id = '+conPeriod.Text), conPeriod.Text);
   FWWWGenerator.genType.ItemIndex := pgenType;
   FWWWGenerator.ShowModal;
 finally
   if (FWWWGenerator = nil) or FWWWGenerator.openProgress then progressEnd; // an error before the end of FormShow
   FWWWGenerator.Free;
 end;
End;


procedure TFMain.mmprofileObjectNamePlannersClick(Sender: TObject);
begin
 PLANNERSShowModalAsBrowser;
 setHistoryEnabled;
end;

{ TReservationsCache }

procedure TReservationsCache.Init;
Var t, t2 : Integer;
Begin
  MaxHours := aMaxHours;
  SetLength(Storage, aCount, MaxHours+1); 
  FirstDay := aFirstDay;
  Count    := aCount;

 For t := 0 To Count-1 Do
  For t2 := 1 To MaxHours Do
    Storage[t][t2] := '';
End;


procedure TReservationsCache.ReservationsCacheLoadPeriod(PPER_ID: String);
Var t : Integer;
    DateFrom, DateTo : String;
    X, Y : Integer;
    firstDay : integer;

Var L1, L2 : Integer;
begin
  PER_ID := PPER_ID;
  With DModule Do Begin
   Dmodule.SingleValue(CustomdateRange('SELECT TO_CHAR(DATE_FROM,''YYYY/MM/DD''),TO_CHAR(DATE_TO,''YYYY/MM/DD''), date_to-date_from, DATE_FROM, HOURS_PER_DAY FROM PERIODS WHERE ID='+PER_ID));
   DateFrom := 'TO_DATE('''+QWork.Fields[0].AsString+''',''YYYY/MM/DD'')';
   DateTo   := 'TO_DATE('''+QWork.Fields[1].AsString+''',''YYYY/MM/DD'')';
   Count    :=  QWork.Fields[2].AsInteger+1;

   firstDay := DateTimeToTimeStamp(QWork.Fields[3].AsDateTime).Date;

   Init(firstDay, Count, QWork.FieldByName('HOURS_PER_DAY').AsInteger);

   FirstDay := DateTimeToTimeStamp(QWork.Fields[3].AsDateTime).Date;

   For L1 := 0 To Count -1 Do Begin
     For L2 := 1 To MaxHours Do Begin
       Storage[L1][L2] := '';
      End;
   End;

  OPENSQL(
   'SELECT DAY, HOUR, TYPE, CLASSES_ALLOWED '+
     'FROM HOLIDAY_DAYS '+
    'WHERE DAY BETWEEN '+DateFrom+' AND '+DateTo+' AND PER_ID='+PER_ID);

  While Not QWork.EOF Do Begin
   X := DateTimeToTimeStamp(QWork.FieldByName('DAY').AsDateTime).Date;
   Y := QWork.FieldByName('HOUR').AsInteger;
   t := X-FirstDay;
   if t > Count    then SError('Wyst¹pi³o zdarzenie t > Count. Zg³oœ problem serwisowi technicznemu');
   if y<=maxHours then
     Storage[t][y] := QWork.FieldByName('CLASSES_ALLOWED').AsString + ':' + QWork.FieldByName('TYPE').AsString;

   QWork.Next;
  End;
  End;
end;

Function TReservationsCache.IsReserved(TS: TTimeStamp; Zajecia : Integer) : String;
Var t1 : Integer;
begin
 t1 := TS.Date - FirstDay;
 // 2026-12: a cell outside the period of the cache - e.g. the grid of the previous period (8 hours, other dates)
 // painted after the cache was loaded for a new period (7 hours): "Range check error" in the batch export.
 // Such a cell is not reserved (the same check as TClassBySubjectCache.GetClasses).
 if (t1 < 0) or (t1 > High(Storage)) or (Zajecia < 1) or (Zajecia > MaxHours) then begin
   Result := '';
   exit;
 end;
 Result := Storage[t1][Zajecia];
end;

procedure TReservationsCache.QueueCloneHolidaysToChilds;
begin
  DModule.SQL('delete from Waiting_tasks  where code=''CLONE_HOLIDAYS_TO_CHILDS'' and per_id='+PER_ID);
  DModule.SQL('INSERT INTO Waiting_tasks (id, code, per_id) VALUES (MAIN_SEQ.nextval, ''CLONE_HOLIDAYS_TO_CHILDS'', '+PER_ID+')');
  FMain.Zapisz1Click(nil);
end;

procedure TReservationsCache.Invert(TS: TTimeStamp; Zajecia: Integer);
Var t1 : Integer;
begin
 t1 := TS.Date - FirstDay;
 if (t1 < 0) or (t1 > High(Storage)) or (Zajecia < 1) or (Zajecia > MaxHours) then exit; // 2026-12: see IsReserved
 If Storage[t1][Zajecia]<>''
   Then Begin
     DModule.SQL('DELETE FROM HOLIDAY_DAYS WHERE DAY= '+TSDateToOracle(TS)+' AND HOUR='+IntToStr(Zajecia)+' AND PER_ID='+PER_ID);
     Storage[t1][Zajecia] := '';
   end Else begin
     DModule.SQL('INSERT INTO HOLIDAY_DAYS (ID, DAY, HOUR, TYPE, CLASSES_ALLOWED, PER_ID) VALUES (RES_SEQ.NextVal,'+TSDateToOracle(TS)+','+IntToStr(Zajecia)+', '''+nvl(fmain.ReservationType.Text,'HOLIDAY')+''','''+BoolToStr(fmain.CLASSES_ALLOWED.checked)+''','''+PER_ID+''')');
     Storage[t1][Zajecia] := BoolToStr(fmain.CLASSES_ALLOWED.checked) + ':' + nvl(fmain.ReservationType.Text,'HOLIDAY');
   end;
 fmain.HolidaysQueueCnt := 5;
 fmain.HolidaysQueueTimer.Enabled := true;
end;


procedure TFMain.InvertReservations;
Var xp, yp : Integer;
    operationDisabled : boolean;
begin
  if not editReservations then begin
    SError('Nie masz uprawnieñ do modyfikacji dni wolnych');
    exit;
  end;
  if PeriodHolidaysReadOnly then begin
    SError('Nie masz uprawnieñ do modyfikacji dni wolnych w tym okresie');
    exit;
  end;
  dmodule.CommitTrans;
  With Grid Do
  Begin
   For xp:=Selection.Left To Selection.Right Do
    For yp:=Selection.Top To Selection.Bottom Do
       If convertGrid.ColRowToDate(AObjectId, TS,Zajecia,xp,yp)=ConvClass Then begin
          operationDisabled := false;
         if not operationDisabled then ReservationsCache.Invert(TS, Zajecia);
       End;
   dmodule.CommitTrans;
   Refresh;
  End;
end;

procedure TFMain.SetRatio ( pratio : integer ) ;
Var xp, yp, d : Integer;
    ignore : boolean;
    days : TDayList;
begin
  dmodule.CommitTrans;
  With Grid Do
  Begin
   For xp:=Selection.Left To Selection.Right Do
    For yp:=Selection.Top To Selection.Bottom Do begin
      // uk³ad tygodniowy: AObjectId = zasób klikniêtej kolumny; uk³ad semestralny: -1 -> pierwszy zasób z pola wyboru
      if convertGrid.ColRowToDate(AObjectId, TS,Zajecia,xp,yp) <> ConvClass then continue;
      Case TabViewType.TabIndex Of
       0: AObjectId := iif(AObjectId = -1, strtoint(ExtractWord(1,ConLecturer.Text,[';'])), AObjectId);
       1: AObjectId := iif(AObjectId = -1, strtoint(ExtractWord(1,ConGroup.Text   ,[';'])), AObjectId);
       2: AObjectId := iif(AObjectId = -1, strtoint(ExtractWord(1,conResCat0.Text ,[';'])), AObjectId);
       3: AObjectId := iif(AObjectId = -1, strtoint(ExtractWord(1,CONResCat1.Text ,[';'])), AObjectId);
      end;

      Ignore := false;

      if not ignore then
        if AObjectId <> -1 then begin
            BusyClassesCache.SetRatio(TS, Zajecia, pratio, AObjectId);
            // synchronizacja tygodni: ten sam termin w pozosta³ych widocznych tygodniach (bez zablokowanych)
            days := weekSyncDays(TS.Date, Zajecia);
            for d := 0 to High(days) do
              BusyClassesCache.SetRatio(dayToTimeStamp(days[d]), Zajecia, pratio, AObjectId);
        end;
    end;

    dmodule.CommitTrans;
    BusyClassesCache.clearCache;
    Refresh;
  End;
end;


procedure TFMain.Uprawnieniadoobiektw1Click(Sender: TObject);
begin
  if EditObjPermisions=false then begin
    SError('Nie posiadasz uprawnieñ do uruchomienia funkcji Uprawnienia');
    exit;
  end;
  UFPlannerPermissions.ShowModal;
end;

procedure TFMain.BLoginClick(Sender: TObject);
var  db_version_info  : string[255];
     app_version_info : string[255];
     logonOK : boolean;
begin
 SetSystemParam('AutoLogin', 'No');
 fmain.wlog('BLoginClick: Start');
 dmodule.CommitTrans;
 logonOK := Logon;
 if silentMode then begin loginDone; exit; end;

 If logonOK Then
 Begin
   if isSSOLogin = false then
     if (uppercase(username)<>'PLANNER') then begin
       if (password = username) or (copy(password,0,11)='JEDNORAZOWE')  then begin
         changePassword('ZMIEÑ HAS£O');
       end;
     end;
   UnLockFormComponents(Self);
   try
    app_version_info  := '5.0';
    db_version_info := dmodule.dbGetSystemParam('PLANOWANIE.VERSION_INFO');
    if db_version_info <> app_version_info then begin
      //SError('Na tym komputerze jest zainstalowane nieaktualne oprogramowanie.'+CR+'Wersja oprogramowania na tym komputerze to '+app_version_info+'.'+CR+'Wersja oprogramowania na serwerze to ' + db_version_info + cr + cr + 'Program pobierze teraz i zainstaluje aktualizacjê.'+cr+'Pobieranie aktualizacji mo¿e potrwaæ od kilku sekund do kilkunastu minut, czas ten zale¿y od jakoœci po³¹czenia z Internetem');
      SError('Na tym komputerze jest zainstalowane nieaktualne oprogramowanie.'+CR+'Wersja oprogramowania na tym komputerze to '+app_version_info+'.'+CR+'Wersja oprogramowania na serwerze to ' + db_version_info + cr + cr + 'Uruchom program Aktualizacja w celu pobrania nowej wersji');
    end;
   except
    on E:exception do begin
      SError('Wykryto niezgodnoœæ pomiêdzy wersj¹ aplikacji a wersj¹ schematu w bazie danych.'+CR+'Zg³oœ problem serwisowi technicznemu.'+CR+'Wersja aplikacji to '+app_version_info+'.'+CR+'Wersja bazy danych nie zosta³a okreœlona:' +cr + e.message );
      //dmodule.CloseDBConnection;
      //Halt;
    end;
   end;

  loginStep('wersja programu', 90);
  roleClearSync;

   Self.Menu := MM;

   //default values in case of the lgr was is not selected (first call after the upgrade)
   if conLecturer.Text='' then conLecturer.Text := dmodule.SingleValue('Select max(id) from lecturers where id in (select lec_id from lec_pla where pla_id = '+UserID+')');
   if conGroup.Text=''    then conGroup.Text    := dmodule.SingleValue('Select max(id) from groups where id in (select gro_id from gro_pla where pla_id = '+UserID+')');
   if conResCat0.Text=''  then conResCat0.Text  := dmodule.SingleValue('Select max(id) from rooms where rescat_id='+dmodule.pResCatId0+' and id in (select rom_id from rom_pla where pla_id = '+UserID+')');
   if conResCat1.Text=''  then conResCat1.Text  := dmodule.SingleValue('Select max(id) from rooms where rescat_id='+dmodule.pResCatId1+' and id in (select rom_id from rom_pla where pla_id = '+UserID+')');
   if conPeriod.Text=''   then conPeriod.Text   := dmodule.SingleValue('Select max(id) from periods');

   //2026-07: setPeriod already performs a full refresh (SetVisibles + DeepRefreshImmediate -> BuildCalendar -> RefreshGrid);
   //calling RefreshGrid again right after made the grid visibly rebuild/flicker twice on first login. Only fall back
   //to a plain RefreshGrid when there is no period at all (setPeriod would have been skipped, e.g. brand-new/empty DB).
   if not userLogged then freezeGridPaint;
   If Not isBlank(conPeriod.Text) Then setPeriod else RefreshGrid;
   loginStep('rozk³ad zajêæ', 100);
   loginDone;
   //BIMP.Enabled := False;
   //BEXP.Enabled := False;
 End
 Else Begin
   // 2026-08: login failed or was cancelled after the retry loop in Logon already gave the user
   // every chance to fix their credentials - a locked, unusable FMain behind the login dialog is a dead end,
   // so close the application instead.
   loginDone;
   Application.Terminate;
 End;
 fmain.wlog('BLoginClick: Stop');
end;

procedure TFMain.Zamknij1Click(Sender: TObject);
begin
 Close;
end;

procedure TFMain._selectl;
Var KeyValues : String;
    KeyValue  : string;
    t         : integer;
begin
  KeyValue := '';
  If LECTURERSShowModalAsMultiSelect(KeyValues,'','0=0','') = mrOK Then Begin
   canShow := false;
   if clearList then ConLecturer.Text := '';
   for t := 1 to wordCount(KeyValues, [',']) do begin
     KeyValue := extractWord(t,KeyValues, [',']);
     If ExistsValue(ConLecturer.Text, [';'], KeyValue)
     Then SError('Nie wybieraj ponownie tego samego elementu:' + fprogramsettings.profileObjectNameL.Text)
     Else begin
       TabViewType.TabIndex := 0;
       //ConLecturer.Text := getChildsAndParents(KeyValue, ConLecturer.Text, true);
       ConLecturer.Text := Merge(KeyValue, ConLecturer.Text, ';');
     end;
   end;
   canShow := true;
   ConLecturerChange (ConGroup);
  End;
end;

procedure TFMain._selectg;
Var KeyValues : String;
    KeyValue  : string;
    t         : integer;
//    resultString : string;
begin
  KeyValue := '';
  If GROUPSShowModalAsMultiSelect(KeyValues,'','0=0','') = mrOK Then Begin
   canShow := false;
   if clearList then ConGroup.Text := '';
   for t := 1 to wordCount(KeyValues, [',']) do begin
     KeyValue := extractWord(t,KeyValues, [',']);
     If ExistsValue(ConGroup.Text, [';'], KeyValue)
      Then SError('Nie mo¿na wybraæ ponownie tego samego elementu:' + fprogramsettings.profileObjectNameG.Text)
      Else begin
        TabViewType.TabIndex := 1;
        //ConGroup.Text := getChildsAndParents(KeyValue, ConGroup.Text, true);
        ConGroup.Text := Merge(KeyValue, ConGroup.Text, ';');
      end;
   end;
   canShow := true;
   ConGroupChange (ConGroup);
  End;
end;

procedure TFMain._selectr;
Var KeyValues : String;
    KeyValue  : string;
    t         : integer;
begin
  KeyValue := '';
  If ROOMSShowModalAsMultiSelect(dmodule.pResCatId0,'',KeyValues,'0=0','') = mrOK Then  Begin
   canShow := false;
   if clearList then conResCat0.Text := '';
   for t := 1 to wordCount(KeyValues, [',']) do begin
     KeyValue := extractWord(t,KeyValues, [',']);
     If ExistsValue(conResCat0.Text, [';'], KeyValue)
      Then SError('Nie mo¿na wybraæ ponownie tego samego zasobu')
      Else begin
        TabViewType.TabIndex := 2;
        //conResCat0.Text := getChildsAndParents(KeyValue, conResCat0.Text, true);
        conResCat0.Text := Merge(KeyValue, conResCat0.Text, ';');
      end;
   end;
   canShow := true;
   conResCat0Change (conResCat0);
  End;
end;


procedure TFMain._selectResCat1 (clearList : boolean);
Var KeyValues : String;
    KeyValue  : string;
    t         : integer;
begin
  KeyValue := '';
  If ROOMSShowModalAsMultiSelect(dmodule.pResCatId1,'',KeyValues,'0=0','') = mrOK Then  Begin
   canShow := false;
   if clearList then conResCat1.Text := '';
   for t := 1 to wordCount(KeyValues, [',']) do begin
     KeyValue := extractWord(t,KeyValues, [',']);
     If existsValue(conResCat1.Text, [';'], KeyValue)
      Then SError('Nie mo¿na wybraæ ponownie tego samego zasobu')
      Else begin
        TabViewType.TabIndex := 3;
        //conResCat1.Text := getChildsAndParents(KeyValue, conResCat1.Text, true);
        conResCat1.Text := Merge(KeyValue, conResCat1.Text, ';');
      end;
   end;
   canShow := true;
   conResCat1Change (conResCat1);
  End;
end;


procedure TFMain.ValidLClick(Sender: TObject);
Var Values, IDs : String;
begin
 Values := ConLecturer_value.Text;
 ValidValues('LECTURERS',Values,sql_LECNAME,IDs);
 ConLecturer_value.Text := Values;
 ConLecturer.Text := IDs;
end;

procedure TFMain.ValidGClick(Sender: TObject);
Var Values, IDs : String;
begin
 Values := ConGroup_value.Text;
 ValidValues('GROUPS',Values,sql_GRONAME,IDs);
 ConGroup_value.Text := Values;
 ConGroup.Text := IDs;
end;

procedure TFMain.ValidRClick(Sender: TObject);
Var Values, IDs : String;
begin
 Values := conResCat0_value.Text;
 ValidValues('ROOMS',Values,sql_ResCat0NAME,IDs);
 conResCat0_value.Text := Values;
 conResCat0.Text := IDs;
end;

procedure TFMain.CONLECTURER_valueExit(Sender: TObject);
begin
  inherited;
  ValidLClick(nil);
end;

procedure TFMain.CONGROUP_valueExit(Sender: TObject);
begin
  inherited;
  ValidGClick(nil);
end;

procedure TFMain.conResCat0_valueExit(Sender: TObject);
begin
  inherited;
  ValidRClick(nil);
end;

procedure TFMain.ShowFreeTermsLClick(Sender: TObject);
var busyCond : string;
begin
  if (Sender <> nil) then
  if (Sender is  TComboBox) then 
    if (Sender as TComboBox).ItemIndex = 2 then begin
      busyCond := Copy((Sender as TComboBox).Items[2],10,20);
      busyCond := InputBox('Pytanie', 'Ile zajêtych zasobów? Mo¿esz wpisaæ kilka liczb np. 6,7,8',busyCond);
      if (busyCond='') then busyCond := '6,7,8';
      (Sender as TComboBox).Items[2] := 'Zajêtych: '+ busyCond;
      (Sender as TComboBox).ItemIndex := 2;
    end;


  ShowAllAnyL.Visible       := ShowFreeTermsL.Checked;
  ShowAllAnyG.Visible       := ShowFreeTermsG.Checked;
  ShowAllAnyResCat0.Visible := ShowFreeTermsR.Checked;
  ShowAllAnyResCat1.Visible := ShowFreeTermsResCat1.Checked;

  RespectCompletions.Visible := ShowFreeTermsL.Checked or ShowFreeTermsG.Checked or ShowFreeTermsR.Checked or ShowFreeTermsResCat1.Checked;
  showbgroups.Visible := ShowFreeTermsL.Checked or ShowFreeTermsG.Checked or ShowFreeTermsR.Checked or ShowFreeTermsResCat1.Checked;

  If not CanShow Then exit;
  BusyClassesCache.ClearCache;
  RefreshGrid;
end;

procedure TFMain.CONLECTURER_valueEnter(Sender: TObject);
begin
  // fokus w kontrolce wewn¹trz pola (poka¿ wolne terminy, przyciski) - bez prze³¹czania widoku: prze³¹czenie
  // przebudowuje siatkê, a kontrolka odœwie¿a j¹ sama (siatka rysowa³a siê dwa razy)
  if ActiveControl <> Sender then exit;
  TabViewType.TabIndex := 0;
end;

procedure TFMain.CONGROUP_valueEnter(Sender: TObject);
begin
  // fokus w kontrolce wewn¹trz pola (poka¿ wolne terminy, przyciski) - bez prze³¹czania widoku: prze³¹czenie
  // przebudowuje siatkê, a kontrolka odœwie¿a j¹ sama (siatka rysowa³a siê dwa razy)
  if ActiveControl <> Sender then exit;
  TabViewType.TabIndex := 1;
end;

procedure TFMain.conResCat0_valueEnter(Sender: TObject);
begin
  // fokus w kontrolce wewn¹trz pola (poka¿ wolne terminy, przyciski) - bez prze³¹czania widoku: prze³¹czenie
  // przebudowuje siatkê, a kontrolka odœwie¿a j¹ sama (siatka rysowa³a siê dwa razy)
  if ActiveControl <> Sender then exit;
  TabViewType.TabIndex := 2;
end;


procedure TFMain.rorLClick(Sender: TObject);
begin
  TabViewType.TabIndex := 0;
  CanShow := False;
  ValidLClick(nil);
  CanShow := True;
  if FListOrganizer.showList('L', Sender, ConLecturer.Text, CONLECTURER_value.Text,';') = mrOK then
    ConLecturer.Text :=  replace(FListOrganizer.lbIds.Items.CommaText,',',';');
   //ConLecturer.Text := LROR(ConLecturer.Text,';')
end;

procedure TFMain.rorGClick(Sender: TObject);
begin
  TabViewType.TabIndex := 1;
  CanShow := False;
  ValidGClick(nil);
  CanShow := True;
  if FListOrganizer.showList('G', Sender, ConGroup.Text, CONGroup_value.Text,';') = mrOK then
    ConGroup.Text :=  replace(FListOrganizer.lbIds.Items.CommaText,',',';');
  //ConGroup.Text := LROR(ConGroup.Text,';')
end;

procedure TFMain.rorRClick(Sender: TObject);
begin
  TabViewType.TabIndex := 2;
  CanShow := False;
  ValidRClick(nil);
  CanShow := True;
  if FListOrganizer.showList('R', Sender, conResCat0.Text, conResCat0_value.Text,';') = mrOK then
    conResCat0.Text :=  replace(FListOrganizer.lbIds.Items.CommaText,',',';');
  //conResCat0.Text := LROR(conResCat0.Text,';')
end;

procedure TFMain.ConFormChange(Sender: TObject);
begin
  BusyClassesCache.ClearCache;
  if canshow then begin
      ConForm_value.Text := FChange(ConForm.text, sql_FORDESC );
      UpsertRecentlyUsed(ExtractWord(1, TEdit(Sender).Text,  [';']),'F');
      BuildCalendar('F');
  End;
end;

procedure TFMain.CONLECTURER_valueKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  inherited;
    if Key = 40 Then ActiveControl := ConGroup_value;
end;

procedure TFMain.CONGROUP_valueKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  inherited;
    if Key = 40 Then ActiveControl := conResCat0_value;
    if Key = 38 Then ActiveControl := ConLecturer_value;
end;

procedure TFMain.conResCat0_valueKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  inherited;
  if Key = 38 Then ActiveControl := ConGroup_value;
  if Key = 40 Then ActiveControl := CONResCat1_value;
end;

procedure TFMain.mmplanLClick(Sender: TObject);
begin
  inherited;
  TabViewType.TabIndex := 0;
end;

procedure TFMain.mmplanGClick(Sender: TObject);
begin
  inherited;
  TabViewType.TabIndex := 0;
end;

procedure TFMain.mmplanRClick(Sender: TObject);
begin
  inherited;
  TabViewType.TabIndex := 2;
end;

procedure TFMain.Czysty1Click(Sender: TObject);
begin
  TabViewType.TabIndex := 4;
end;

procedure TFMain.BViewByWeekClick(Sender: TObject);
begin
  // przycisk WeekUp w uk³adzie tygodniowym: powrót do grafiku semestru (jak klikniêcie nag³ówka siatki)
  if (Sender = WeekUp) and FSettings.WeeklyView.Checked and not isBlank(conPeriod.Text) then
    switchSemesterWeek(-1, false)
  else
    setPeriod;
end;

procedure TFMain.Ustawieniaprogramu2Click(Sender: TObject);
begin
  inherited;
  FProgramSettings.ShowModal;
  plan2TreeModeSync; //2026-11: Plan2 switched on / off
  deepRefreshDelayed;
end;

procedure TFMain.Kategoriezasobw1Click(Sender: TObject);
begin
  RESOURCE_CATEGORIESShowModalAsBrowser;
  buildMenu;
  BuildCalendar('X');
end;

procedure TFMain.RESOURCESClick(Sender: TObject);
begin
  ROOMSShowModalAsBrowser( intToStr(tMenuItem(sender).tag),'' );
  BuildCalendar('X');
end;

procedure TFMain.Pobierzdanezpliku1Click(Sender: TObject);
begin
  CanShow := False;
  GridPanel.Visible := False;
  dmodule.CloseDBConnection(true);
  LockFormComponents(Self,[MainPanel, LeftPanel, BLogin, TopPanel]); Self.Menu := nil;
  if FImp = nil then Application.CreateForm(TFImp, FImp);
  FIMP.ShowModal;
end;

procedure TFMain.Zapiszdanedopliku1Click(Sender: TObject);
begin
   If uppercase(dm.UserName) <> 'PLANNER' Then Begin
    SError('Ten modu³ mo¿e byæ uruchamiany tylko przez u¿ytkownika administracyjnego PLANNER');
    Exit;
   End;

  dmodule.CommitTrans;
  //CanShow := False;
  //GridPanel.Visible := False;
  //dmodule.CloseDBConnection;
  //LockFormComponents(Self,[MainPanel, LeftPanel, BLogin, TopPanel]); Self.Menu := nil;
  if FExp = nil then Application.CreateForm(TFExp, FExp);
  FEXP.ShowModal;
end;

procedure TFMain.Legenda1Click(Sender: TObject);
begin
  Legend.Down := not Legend.Down;
  LegendClick(nil);
end;

procedure TFMain.Statystyki1Click(Sender: TObject);
begin
  Raportowaniezaawansowane1Click(nil);
end;

procedure TFMain.Penyprzegld1Click(Sender: TObject);
begin
  FMain.set_tmp_selected_dates;
  showClasses(true,false, true);
  deepRefreshDelayed;
end;

procedure TFMain.UtwrzwitrynWWW1Click(Sender: TObject);
begin
  GenerateWWW(0);
end;

procedure TFMain.Zalogujponownie1Click(Sender: TObject);
begin
  BLoginClick(nil);
end;

procedure TFMain.Dodaj2Click(Sender: TObject);
begin
  bAddClassClick(nil);
end;

procedure TFMain.Zmie1Click(Sender: TObject);
begin
  bEditClassClick(nil);
end;

procedure TFMain.Usu2Click(Sender: TObject);
begin
  BDeleteClassClick(nil);
end;

procedure TFMain.CONLECTURER_valueDblClick(Sender: TObject);
begin
 CONLECTURER.Text := LROR(CONLECTURER.Text,';');
end;

procedure TFMain.CONGROUP_valueDblClick(Sender: TObject);
begin
 CONGROUP.Text := LROR(CONGROUP.Text,';');
end;

procedure TFMain.conResCat0_valueDblClick(Sender: TObject);
begin
 conResCat0.Text := LROR(conResCat0.Text,';');
end;

procedure TFMain.CONSUBJECT_valueDblClick(Sender: TObject);
begin
  BitBtnSUBClick(nil);
end;

procedure TFMain.ConForm_valueDblClick(Sender: TObject);
begin
  BitBtnFORMClick(nil);
end;

procedure TFMain.conRoleChange(Sender: TObject);
begin
  If CanShow Then Begin
   roleClearSync;
   if isBlank(conRole.Text) then begin conRole_value.Text := ''; exit; end;
   DModule.RefreshLookupEdit(Self, TControl(Sender).Name,'NAME','PLANNERS','');
   setUserOrRoleId;
  End;
end;

procedure TFMain.conPeriod_valueDblClick(Sender: TObject);
begin
  BitBtnPERClick(nil);
end;

procedure  TFMain.conRole_valueDblClick(Sender: TObject);
begin
  BitBtnROLEClick(nil);
end;

// wersja programu w sesji bazy danych: v$session.ACTION = 'ver=YYYY-MM-DD' (VersionOfApplication)
// planner_utils przy inicjalizacji odrzuca sesje planowanie.exe ze starsz¹ wersj¹ ni¿ planner_utils.min_app_version
// (MODULE i CLIENT_INFO s¹ zajête: MODULE wykorzystuje planner_utils.killSessions, CLIENT_INFO jest przez nie nadpisywane)
procedure TFMain.setSessionAppVersion;
begin
  try
    with DModule.QWork do begin
      ParamCheck := true;
      SQL.Clear;
      SQL.Add('begin dbms_application_info.set_action(:ver); end;');
      Parameters.ParamByName('ver').Value := 'ver=' + String(VersionOfApplication);
      ExecSQL;
    end;
  except
    on E:exception do wlog('setSessionAppVersion: ' + E.Message);
  end;
end;

// dziennik logowañ: xxmsztools_eventlog, MODULE_NAME = 'PLANOWANIE.SESSION', MESSAGE_TYPE = LOGON / LOGOFF
// MESSAGE (max 200 znaków): ver=...;user=...;pla=...;os=...;host=...;module=...
// insertIntoEventLog dzia³a w autonomicznej transakcji (commit niezale¿ny od transakcji programu).
// B³¹d zapisu nie przerywa logowania ani zamykania programu.
// odczyt: select created, message_type, message from xxmsztools_eventlog where module_name = 'PLANOWANIE.SESSION' order by id desc
procedure TFMain.logSession(operation : string);
begin
  if not DModule.ADOConnection.Connected then exit;
  try
    with DModule.QWork do begin
      ParamCheck := true;
      SQL.Clear;
      SQL.Add(
        'begin '+cr+
        '  xxmsz_tools.insertIntoEventLog('+cr+
        // po nazwie parametru spacja: parser parametrów ADO (Delphi 7) nie traktuje '|' jako koñca nazwy ("Parameter ver not found")
        '      substr(''ver='' || :ver || '';user='' || user || '';pla='' || :pla '+cr+
        '          ||'';os=''||substr(sys_context(''USERENV'',''OS_USER''),1,40)'+cr+
        '          ||'';host=''||substr(sys_context(''USERENV'',''HOST''),1,50)'+cr+
        '          ||'';module=''||substr(sys_context(''USERENV'',''MODULE''),1,30), 1, 200)'+cr+
        '    , :op, ''PLANOWANIE.SESSION'');'+cr+
        'end;');
      Parameters.ParamByName('ver').Value := String(VersionOfApplication);
      Parameters.ParamByName('pla').Value := UserID;
      Parameters.ParamByName('op').Value  := operation;
      ExecSQL;
    end;
  except
    on E:exception do wlog('logSession ' + operation + ': ' + E.Message);
  end;
end;

function TFMain.getUserOrRoleID : string;
begin
 result := NVL(conRole.text, UserID)
end;

procedure TFMain.MORG_UNITSClick(Sender: TObject);
begin
  ORG_UNITSShowModalAsBrowser;
end;

procedure TFMain.FormFormulasClick(Sender: TObject);
begin
  //FORM_FORMULASShowModalAsBrowser;
end;

procedure TFMain.Ustawieniakonfiguracyjne1Click(Sender: TObject);
begin
  If not isAdmin Then Begin
   SError('Ta funkcja mo¿e byæ uruchamiana tylko przez u¿ytkownika o uprawnieniach administratora');
   Exit;
  End;

  FProgramSettings.ShowModal;
  plan2TreeModeSync; //2026-11: Plan2 switched on / off
  buildMenu;
  deepRefreshDelayed;
end;

procedure TFMain.mmconsolidationClick(Sender: TObject);
begin
  GridPanel.Visible := false;
  CONSOLIDATIONShowModalAsBrowser(-1);
  deepRefreshDelayed;
end;

procedure TFMain.MMDiagramClick(Sender: TObject);
begin
  FDataDiagramShowModalAsBrowser;
end;

procedure TFMain.DostepneMiejsce1Click(Sender: TObject);
begin
  FDBSpace := TFDBSpace.Create(Application);
  FDBSpace.ShowModal;
  FDBSpace.Free;
end;

// tabela XXMSZTOOLS_EVENTLOG nale¿y do PLANNER i nie ma nadanych uprawnieñ dla innych u¿ytkowników
procedure TFMain.mmEventLogClick(Sender: TObject);
begin
  if UpperCase(dm.UserName) <> 'PLANNER' then begin
    SError('Dziennik zdarzeñ systemowych jest dostêpny tylko dla u¿ytkownika PLANNER.');
    exit;
  end;
  FBrowseEVENTLOG := TFBrowseEVENTLOG.Create(Application);
  try
    FBrowseEVENTLOG.ShowModalAsBrowser('');
  finally
    FreeAndNil(FBrowseEVENTLOG);
  end;
end;

procedure TFMain.OczekujaceZadania1Click(Sender: TObject);
begin
  FWaitingTasks := TFWaitingTasks.Create(Application);
  FWaitingTasks.ShowModal;
  FWaitingTasks.Free;
end;

procedure TFMain.AutoSaverTimer(Sender: TObject);
begin
  If AutoSaveCounterDown >= 0 then  AutoSaveCounterDown := AutoSaveCounterDown -1;
  if AutoSaveCounterDown <> 0 then exit;
  If (DModule.ADOConnection.Connected) and (DModule.ADOConnection.InTransaction) Then Begin
    dmodule.CommitTrans;
    StatusBar.Panels[0].Text:=''; //saved
  end;
end;


function TFMain.modifyClass;
	function internalModifyClass : boolean;
	 var newTS : TTimeStamp;
		 newZajecia : Integer;
		 oldclass, newClass : TClass_;
		 pttCombIds         : string;
		 cellStatus         : integer;
		 //calendarSelected   : boolean;
     resType : shortString;
     Status             : Integer;
     t                  : integer;
     KeyValue           : string;
     canInsert          : boolean;
     srcWeekObjectId, dstWeekObjectId : integer; // obiekty kolumn Ÿród³owej/docelowej (convertGrid w trybie ConvWeekObjects)
     siblings           : TClassArray; // synchronizacja tygodni: odpowiedniki oldClass w pozosta³ych tygodniach (prepareSiblings)
     syncTargets        : TDayList;    // synchronizacja tygodni: terminy newClass w pozosta³ych tygodniach (prepareSiblings)

	   // unplugValue('1;2;3;4','4') --> '1;2;3'
	   // unplugValue('1;2;3;4','3') --> '1;2;4'
	   // unplugValue('1;2;3;4','1') --> '2;3;4'
	   function unplugValue ( tokens : string; token : string) : string;
	   begin
		 //unplug specific
		 tokens := replace(tokens,token,'');
		 tokens := replace(tokens,';;',';');
		 //cut last ; is exists
		 if substr(tokens, length(tokens), 1 ) = ';' then
		   tokens := substr(tokens, 1, length(tokens) -1 );
		 //cut first ; is exists
		 if substr(tokens, 1, 1 ) = ';' then
		   tokens := substr(tokens, 2, length(tokens) -1 );
		 result := tokens;
	   end;

	   function copyValue(newVal : string; allowFlag : boolean; desc : string) : string;
	   begin
		 result := desc;
		 if allowFlag then begin
		 if wordCount(desc,[','])=1 then begin
		   result := newVal;
		 end else SError('Przedmiotu lub formy w przypadku zajêæ równoleg³ych nie mo¿na w ten sposób zmieniaæ');
		 end;
	   end;


    // synchronizacja tygodni (tylko zmiany w siatce): komórki zajêcia w pozosta³ych widocznych tygodniach maj¹
    // wygl¹daæ tak jak w bie¿¹cym tygodniu - bez wzglêdu na to, co w nich dot¹d by³o (tak¿e gdy by³y puste albo
    // zawiera³y inne, rêcznie zmienione zajêcia).
    // siblings    = odpowiedniki oldClass (weekSyncCounterparts): przy zmianie zastêpowane, przy przesuniêciu usuwane;
    // syncTargets = terminy, w których powstanie newClass: ten sam termin w ka¿dym pozosta³ym tygodniu (bez dni
    //               wolnych). checkTargets (przesuniêcie/kopia): odpowiednik usuwany tylko wtedy, gdy nowy termin -
    //               przesuniêty o tyle samo co w bie¿¹cym tygodniu - mieœci siê w jego tygodniu.
    // Wynik: syncTargets
    function prepareSiblings(checkTargets : boolean) : TDayList;
      var candidates : TClassArray;
          i, j, targetDay : integer;
          valid, known : boolean;
      begin
        siblings    := nil;
        syncTargets := nil;
        candidates  := nil;
        result      := nil;
        if classId <> 'N/A' then exit;
        syncTargets := weekSyncDays(newClass.day.Date, newClass.hour);
        candidates  := weekSyncCounterparts(oldClass);
        for i := 0 to High(candidates) do begin
          targetDay := candidates[i].day.Date + newClass.day.Date - oldClass.day.Date;
          known := false;
          for j := 0 to High(syncTargets) do
            if syncTargets[j] = targetDay then known := true;
          valid := known or not checkTargets;
          if valid then begin
            SetLength(siblings, Length(siblings) + 1);
            siblings[High(siblings)] := candidates[i];
            // zmiana w miejscu: odpowiednik w dniu wolnym, w którym zajêcia jednak s¹ - zast¹p go jak dot¹d
            if not known then addDay(syncTargets, targetDay);
          end;
        end;
        result := syncTargets;
      end;

    // synchronizacja tygodni: powtarza w pozosta³ych tygodniach zmianê bie¿¹cego tygodnia (oldClass -> newClass).
    // deleteSibling = false dla kopii; asMove: odpowiednik usuwany jak przy przesuniêciu (wymaga prawa usuwania
    // zajêæ), inaczej jak przy edycji. Potem newClass w ka¿dym terminie syncTargets - z kontrol¹ konfliktów
    function commitSiblings(deleteSibling, asMove : boolean) : boolean;
      var i : integer;
          target : TClass_;
      begin
        result := false;
        if deleteSibling then
          for i := 0 to High(siblings) do
            if asMove then begin if not deleteClass(siblings[i], -1) then exit; end
                      else begin if not deleteClass(siblings[i], siblings[i].id) then exit; end;
        for i := 0 to High(syncTargets) do begin
          target     := newClass;
          target.day := dayToTimeStamp(syncTargets[i]);
          if not canInsertClass(target, target.id, dummy) then begin SError(dummy); exit; end;
          if not planner_utils_insert_classes(target, pttCombIds, target.id, true) then exit;
        end;
        result := true;
      end;

	function CommitClassChange : boolean;
	   begin
		 result := false;
		 prepareSiblings(false);
		 if not deleteClass ( oldClass, oldClass.id ) then exit;
		 if not canInsertClass ( newClass, newClass.id, dummy ) then begin SError(dummy); exit; end;
		 if not planner_utils_insert_classes ( newClass, pttCombIds, newClass.id, true ) then exit; //true=skip redundant 2nd canInsertClass, already checked above
		 result := commitSiblings(true, false);
	   end;

    // 2026-08: clMove/clCopy (mouse drag AND keyboard/toolbar cut-copy-paste all end up here via
    // modifyClasses->modifyClass) used to skip the conflicts+preferred-times confirmation that
    // InsertClasses shows when adding a class normally. This mirrors that exact same sequence
    // (QuickPreCheck+ConflictsReport+fShowConflicts) for a single class being moved/copied, so the
    // user gets the identical warning-and-continue prompt regardless of how the class got here.
    // Result=false means the user cancelled - the caller must abort the move/copy.
    // syncDays: synchronizacja tygodni - nowe terminy odpowiedników (jedno okno konfliktów dla wszystkich tygodni)
    function checkMoveCopyConflicts(pClass : TClass_; pExcludeClassId : integer; syncDays : TDayList) : Boolean;
      var PLecturers, PGroups, PRooms : TPointers;
          PLecturersWithChilds, PGroupsWithChilds, PRoomsWithChilds : TPointers;
          LWithChildsAndParents, GWithChildsAndParents, RWithChildsAndParents : string;
          ct : integer;
          cvalue : string;
          hintsFound : boolean;
          capacityOverflowVal : integer;
          hasConflictFlag : boolean;
          answer : integer;
      begin
        result := true; // true = no conflicts, or user chose to continue anyway

        IdsToPointers(pClass.calc_lec_ids, PLecturers);
        IdsToPointers(pClass.calc_gro_ids, PGroups);
        IdsToPointers(pClass.calc_rom_ids, PRooms);

        LWithChildsAndParents := pClass.calc_lec_ids;
        For ct := 1 To WordCount(pClass.calc_lec_ids,[';']) Do Begin
          cvalue := ExtractWord(ct, pClass.calc_lec_ids, [';']);
          LWithChildsAndParents := getChildsAndParents(cvalue, LWithChildsAndParents, false, false, true);
        End;
        IdsToPointers(LWithChildsAndParents, PLecturersWithChilds);

        GWithChildsAndParents := pClass.calc_gro_ids;
        For ct := 1 To WordCount(pClass.calc_gro_ids,[';']) Do Begin
          cvalue := ExtractWord(ct, pClass.calc_gro_ids, [';']);
          GWithChildsAndParents := getChildsAndParents(cvalue, GWithChildsAndParents, false, false, true);
        End;
        IdsToPointers(GWithChildsAndParents, PGroupsWithChilds);

        RWithChildsAndParents := pClass.calc_rom_ids;
        For ct := 1 To WordCount(pClass.calc_rom_ids,[';']) Do Begin
          cvalue := ExtractWord(ct, pClass.calc_rom_ids, [';']);
          RWithChildsAndParents := getChildsAndParents(cvalue, RWithChildsAndParents, false, false, true);
        End;
        IdsToPointers(RWithChildsAndParents, PRoomsWithChilds);

        hintsFound := checkConflicts.QuickPreCheck(
          pClass.day, pClass.hour,
          PLecturers, PGroups, PRooms,
          PLecturersWithChilds, PGroupsWithChilds, PRoomsWithChilds,
          true, capacityOverflowVal, hasConflictFlag);

        checkConflicts.ConflictsReport(
          pClass.day, pClass.hour, pExcludeClassId,
          PLecturers, PGroups, PRooms,
          PLecturersWithChilds, PGroupsWithChilds, PRoomsWithChilds,
          pClass.sub_id, pClass.for_id, 0, pClass.fill, pClass.class_colour,
          pClass.created_by, pClass.owner, pClass.desc1, pClass.desc2, pClass.desc3, pClass.desc4,
          (not hasConflictFlag) and (Length(syncDays) = 0), // QuickPreCheck sprawdza tylko bie¿¹cy termin
          syncDays);
        if Length(syncDays) > 0 then
          if checkConflicts.addSyncHints(pClass.hour, PLecturers, PGroups, PRooms) then hintsFound := true;

        if (Not checkConflicts.Empty) or hintsFound then begin
          checkConflicts.GetDesc(fShowConflicts.SGNewClass, fShowConflicts.SGConflicts, fShowConflicts.infoDeleteForbiden, fShowConflicts.dataStamp);
          checkConflicts.GetHintsDesc(fShowConflicts.SGHints, fShowConflicts.dataStamp);
          fShowConflicts.SetSectionsVisible(Not checkConflicts.Empty, hintsFound);
          if checkConflicts.Empty then
            fShowConflicts.BDelete.Caption := 'Kontynuuj'
          else
            fShowConflicts.BDelete.Caption := format('Kontynuuj - usuñ istniej¹ce %s', [fprogramsettings.profileObjectNameClasses.Text]);
          fShowConflicts.BDelete.Enabled := not checkConflicts.Truncated; // za du¿o konfliktów w innych tygodniach

          answer := fShowConflicts.ShowModal;
          result := (answer <> mrCancel);
        end;
        // tylko usuñ koliduj¹ce zajêcia (tak¿e zawarte w nowym - Completion, np. to samo zajêcie ju¿ zaplanowane
        // w innym tygodniu) - przesuwane/kopiowane zajêcie (i jego odpowiedniki) wstawia wywo³uj¹cy;
        // checkConflictsInsert wstawi³by je drugi raz, a kolejne canInsertClass zg³osi³oby konflikt z t¹ kopi¹
        if result then
          result := checkConflicts.deleteConflicts;
      end;

    // Copy/move (Ctrl+C/Ctrl+X + Ctrl+V, drag, arrows) reuses the resources of an existing class, so the
    // user could clone a class onto a lecturer/group/room he has no *_PLA permission for. Same rule as
    // FDetails.FormCloseQuery (HasPermissionL/G/R): every resource of the class must be granted.
    function hasResourcePermissions(pClass : TClass_) : Boolean;
      var plaId, errors : string;
          okL, okG, okR : boolean;
      function idsOrNone(ids : string) : string;
      begin
        if ids = '' then result := '-1' else result := replace(ids, ';', ',');
      end;
      //called only when the permission check fails: names of the resources without *_PLA grant
      function missingNames(pTable, pColumn, pIds : string) : string;
      begin
        result := '';
        dmodule.openSQL('select name from resources r where r.id in ('+idsOrNone(pIds)+')'+
                        ' and not exists (select 1 from '+pTable+' p where p.pla_id = '+plaId+' and p.'+pColumn+' = r.id) order by name');
        while not dmodule.QWork.Eof do begin
          result := merge(result, dmodule.QWork.Fields[0].AsString, ', ');
          dmodule.QWork.Next;
        end;
      end;
      begin
        result := false;
        plaId  := getUserOrRoleID;
        dmodule.SingleValue(
          'select (select count(1) from lec_pla where pla_id = '+plaId+' and lec_id in ('+idsOrNone(pClass.calc_lec_ids)+'))'+
          '     , (select count(1) from gro_pla where pla_id = '+plaId+' and gro_id in ('+idsOrNone(pClass.calc_gro_ids)+'))'+
          '     , (select count(1) from rom_pla where pla_id = '+plaId+' and rom_id in ('+idsOrNone(pClass.calc_rom_ids)+'))'+
          '  from dual');
        //read all counts first - missingNames reuses QWork; then report all failures at once
        okL := dmodule.QWork.Fields[0].AsInteger = WordCount(pClass.calc_lec_ids,[';']);
        okG := dmodule.QWork.Fields[1].AsInteger = WordCount(pClass.calc_gro_ids,[';']);
        okR := dmodule.QWork.Fields[2].AsInteger = WordCount(pClass.calc_rom_ids,[';']);
        errors := '';
        if not okL then errors := merge(errors, 'Nie masz uprawnieñ do planowania dla '+fprogramsettings.profileObjectNameLgen.Text+': '+missingNames('lec_pla', 'lec_id', pClass.calc_lec_ids), cr);
        if not okG then errors := merge(errors, 'Nie masz uprawnieñ do planowania dla '+fprogramsettings.profileObjectNameGgen.Text+': '+missingNames('gro_pla', 'gro_id', pClass.calc_gro_ids), cr);
        if not okR then errors := merge(errors, 'Nie masz uprawnieñ do planowania dla tego zasobu: '+missingNames('rom_pla', 'rom_id', pClass.calc_rom_ids), cr);
        if errors <> '' then begin SError(errors); exit; end;
        result := true;
      end;

    // okres tygodniowy z obiektami w kolumnach: przeniesienie/kopia do kolumny innego wyk³adowcy/grupy/sali
    // zastêpuje w liœcie ids obiekt kolumny Ÿród³owej obiektem kolumny docelowej (pozosta³e bez zmian)
    function weekColumnObjects(ids : string) : string;
      var gt : integer;
          gvalue : string;
      begin
        result := ids;
        if (convertGrid.convertMode <> ConvWeekObjects) or (srcWeekObjectId = -1) or (dstWeekObjectId = -1)
           or (srcWeekObjectId = dstWeekObjectId) then exit;
        if Pos(';'+IntToStr(srcWeekObjectId)+';', ';'+ids+';') = 0 then exit;
        result := '';
        For gt := 1 To WordCount(ids,[';']) Do Begin
          gvalue := ExtractWord(gt, ids, [';']);
          if gvalue = IntToStr(srcWeekObjectId) then gvalue := IntToStr(dstWeekObjectId);
          if Pos(';'+gvalue+';', ';'+result+';') = 0 then result := merge(result, gvalue, ';');
        End;
      end;

	begin //internalModifyClass
	  result := false;
	  srcWeekObjectId := -1;
	  dstWeekObjectId := -1;

    //find class by col/row (used by FMain)
    if classId = 'N/A' then begin
	    If convertGrid.ColRowToDate(AObjectId, newTS, newZajecia, Col, Row) <> ConvClass Then
	    begin
	     // nothing to do, exit
	     result := true;
	     exit;
	    end;

	    If GetClassByRowCol(Col, Row, oldClass) <> ClassFound Then
	    begin
	     // nothing to do, exit
	     result := true;
	     exit;
	    end;
	    srcWeekObjectId := AObjectId;
	    dstWeekObjectId := AObjectId;
    //find class by classId (used by FBrowseClasses)
    end else begin
       DBGetClassByClassId(classId, Status, oldClass);
    end;

	  //do not check combinations. just use old ones
	  pttCombIds := dmodule.SingleValue('select tt_planner.get_tt_cla ( :id ) from dual', 'id=' + intToStr(oldClass.id) );

    if ( deltaX <> 0) or (deltaY <> 0) then begin
		  repeat
			  col := col + deltaX;
			  row := row + deltaY;
			  cellStatus := convertGrid.ColRowToDate(AObjectId, newTS,newZajecia,Col,Row);
		  until  (cellStatus = ConvClass) or (cellStatus = convOutOfRange);

		  If (cellStatus = convOutOfRange) or (newZajecia < 0) //bug in convertGrid.ColRowToDate
		  Then
		  begin
		   SError('Nie mo¿na przesun¹æ tej komórki poza obszar planowania');
		   exit;
		  end;
		  if classId = 'N/A' then dstWeekObjectId := AObjectId;
    end;

	  newClass      := oldClass;

	  //calendarSelected := fdetails.CALID.Text<>'-1';
	  //if calendarSelected then
    if classId = 'N/A' then begin
      resType := ReservationsCache.IsReserved(newTS, newZajecia);
      canInsert := (resType='') or (Copy(resType,1,1)='+');
      If canInsert=false Then begin
        SError('W tym terminie nie mo¿na planowaæ zajêæ');
        exit;
      End;
    end;

	  // 2026-12 (exclusions): a class of an excluded resource (shown in the column of a resource it does not belong to)
	  // can be moved / copied in its column only - replacing the group of the column would not change anything
	  if (TabViewType.TabIndex <= 3) and (srcWeekObjectId <> -1) and (dstWeekObjectId <> -1) and (srcWeekObjectId <> dstWeekObjectId)
	     and (Pos(';'+IntToStr(srcWeekObjectId)+';', ';'+iif(TabViewType.TabIndex = 0, oldClass.calc_lec_ids,
	                                                   iif(TabViewType.TabIndex = 1, oldClass.calc_gro_ids, oldClass.calc_rom_ids))+';') = 0) then begin
	    SError('To s¹ zajêcia obiektu zale¿nego - mo¿na je przesun¹æ lub skopiowaæ tylko w tej samej kolumnie.');
	    exit;
	  end;

	  succesFlag := false;
	  case operation of
	   //move, copy is in mode: all or nothing
	   clMove: begin
				 newClass.hour := newZajecia;
				 newClass.day  := newTS;
				 Case TabViewType.TabIndex Of
				   0: newClass.calc_lec_ids := weekColumnObjects(newClass.calc_lec_ids);
				   1: newClass.calc_gro_ids := weekColumnObjects(newClass.calc_gro_ids);
				   2: newClass.calc_rom_ids := weekColumnObjects(newClass.calc_rom_ids);
				   3: newClass.calc_rom_ids := weekColumnObjects(newClass.calc_rom_ids);
				 end;
				 if uutilities.isOwnerSupervisor(newClass.owner) then
					 //leave original owner if current user is his supervisor (this will save edit permissions for original owner)
					 else newClass.owner := upperCase(dm.UserName);
         if not hasResourcePermissions(newClass) then exit;
         if not checkMoveCopyConflicts(newClass, oldClass.id, prepareSiblings(true)) then exit;
				 if not canInsertClass ( newClass, newClass.id, dummy ) then begin SError(dummy); exit; end;
         if not deleteClass ( oldClass, -1 ) then exit;
				 if not planner_utils_insert_classes ( newClass, pttCombIds, newClass.id, true ) then exit; //true=skip redundant 2nd canInsertClass, already checked above
         if not commitSiblings(true, true) then exit;
			   end;
	   clCopy: begin
				 newClass.hour := newZajecia;
				 newClass.day  := newTS;
				 Case TabViewType.TabIndex Of
				   0: newClass.calc_lec_ids := weekColumnObjects(newClass.calc_lec_ids);
				   1: newClass.calc_gro_ids := weekColumnObjects(newClass.calc_gro_ids);
				   2: newClass.calc_rom_ids := weekColumnObjects(newClass.calc_rom_ids);
				   3: newClass.calc_rom_ids := weekColumnObjects(newClass.calc_rom_ids);
				 end;
				 if uutilities.isOwnerSupervisor(newClass.owner) then
					 //leave original owner if current user is his supervisor (this will save edit permissions for original owner)
					 else newClass.owner := upperCase(dm.UserName);
         if not hasResourcePermissions(newClass) then exit;
         if not checkMoveCopyConflicts(newClass, -1, prepareSiblings(true)) then exit;
				 if not canInsertClass ( newClass,newClass.id, dummy ) then begin SError(dummy); exit; end;
				 if not planner_utils_insert_classes ( newClass, pttCombIds, -1, true ) then exit; //true=skip redundant 2nd canInsertClass, already checked above
         if not commitSiblings(false, false) then exit;
			   end;
	   //following operations are in mode: single class level
	   clDeleteLec:
			   begin
				 if keyValues = '' then
				   //unplug all
				   newClass.calc_lec_ids := ''
				 else
				 begin
				   //unplug specific
           for t := 1 to wordCount(KeyValues, [',']) do begin
            KeyValue := extractWord(t,KeyValues, [',']);
            newClass.calc_lec_ids := unplugValue(newClass.calc_lec_ids,keyValue);
           end;
				 end;
				 // omit cell if operation is not allowed
				 if not CommitClassChange then exit;
				 succesFlag := true;
			   end;
	   clDeleteOwner:
			   begin
				 if keyValues = '' then
				   //unplug all
				   newClass.owner := newClass.created_by
				 else
				 begin
				   //unplug specific
           for t := 1 to wordCount(KeyValues, [',']) do begin
            KeyValue := extractWord(t,KeyValues, [',']);
				    newClass.owner := unplugValue(newClass.owner,keyValue);
           end;
           if newClass.owner = '' then newClass.owner := newClass.created_by;
				 end;
				 // omit cell if operation is not allowed
				 if not CommitClassChange then exit;
				 succesFlag := true;
			   end;
	   clDeleteGro:
			   begin
				 if keyValues = '' then
				   //unplug all
				   newClass.calc_gro_ids := ''
				 else
				 begin
				   //unplug specific
           for t := 1 to wordCount(KeyValues, [',']) do begin
             KeyValue := extractWord(t,KeyValues, [',']);
   				   newClass.calc_gro_ids := unplugValue(newClass.calc_gro_ids,keyValue);
           end;
				 end;
				 // omit cell if operation is not allowed
				 if not CommitClassChange then exit;
				 succesFlag := true;
			   end;
	   clDeleteRes:
			   begin
				 if keyValues = '' then
				   //unplug all
				   newClass.calc_rom_ids := ''
				 else
				 begin
				   //unplug specific
           for t := 1 to wordCount(KeyValues, [',']) do begin
             KeyValue := extractWord(t,KeyValues, [',']);
             newClass.calc_rom_ids := unplugValue(newClass.calc_rom_ids,keyValue);
           end;
				 end;
				 // omit cell if operation is not allowed
				   if not CommitClassChange then exit;
				   succesFlag := true;
			   end;
	   clDeleteSub:
			   begin
				 if keyValues = '' then
				   //unplug all
				   newClass.sub_id := 0;
				 //else
				 //begin
				 //  //unplug specific
				 //  newClass.calc_lec_ids := unplugValue(newClass.calc_lec_ids,keyValue);
				 //end;
				 // omit cell if operation is not allowed
				   if not CommitClassChange then exit;
				   succesFlag := true;
			   end;
	   clDeleteDesc1:
			   begin
				 if keyValues = '' then
				   //unplug all
				   newClass.desc1 := '';
				 //else
				 //begin
				 //  //unplug specific
				 //  newClass.calc_lec_ids := unplugValue(newClass.calc_lec_ids,keyValue);
				 //end;
				 // omit cell if operation is not allowed
				   if not CommitClassChange then exit;
				   succesFlag := true;
			   end;
	   clDeleteDesc2:
			   begin
				 if keyValues = '' then
				   //unplug all
				   newClass.desc2 := '';
				 //else
				 //begin
				 //  //unplug specific
				 //  newClass.calc_lec_ids := unplugValue(newClass.calc_lec_ids,keyValue);
				 //end;
				 // omit cell if operation is not allowed
				   if not CommitClassChange then exit;
				   succesFlag := true;
			   end;
	   clDeleteDesc3:
			   begin
				 if keyValues = '' then
				   //unplug all
				   newClass.desc3 := '';
				 //else
				 //begin
				 //  //unplug specific
				 //  newClass.calc_lec_ids := unplugValue(newClass.calc_lec_ids,keyValue);
				 //end;
				 // omit cell if operation is not allowed
				   if not CommitClassChange then exit;
				   succesFlag := true;
			   end;
	   clDeleteDesc4:
			   begin
				 if keyValues = '' then
				   //unplug all
				   newClass.desc4 := '';
				 //else
				 //begin
				 //  //unplug specific
				 //  newClass.calc_lec_ids := unplugValue(newClass.calc_lec_ids,keyValue);
				 //end;
				 // omit cell if operation is not allowed
				   if not CommitClassChange then exit;
				   succesFlag := true;
			   end;
	   clAttachLec:
			   begin
				 // nie dodawaj obiektu jezeli inny obiekt juz jest
				 if exitIfAnyExists then
				   if newClass.calc_lec_ids <> '' then begin result := true; exit; end;
				 //nie dodawaj obiektu jezeli ten obiekt juz jest
				 If not existsValue(newClass.calc_lec_ids, [';'], keyValues) then
				 begin
				   newClass.calc_lec_ids := merge(newClass.calc_lec_ids, keyValues,';');
				   // omit cell if operation is not allowed
					 if not CommitClassChange then exit;
					 succesFlag := true;
				 end;
			   end;
	   clAttachGro:
			   begin
				 // nie dodawaj obiektu jezeli inny obiekt juz jest
				 if exitIfAnyExists then
				   if newClass.calc_gro_ids <> '' then begin result := true; exit; end;
				 //nie dodawaj obiektu jezeli ten obiekt juz jest
				 if not existsValue(newClass.calc_gro_ids, [';'], keyValues) then
				 begin
				   newClass.calc_gro_ids := merge(newClass.calc_gro_ids,keyValues,';');
				   // omit cell if operation is not allowed
					 if not CommitClassChange then exit;
					 succesFlag := true;
				 end;
			   end;
	   clAttachRes:
			   begin
				 // nie dodawaj obiektu jezeli inny obiekt juz jest
				 if exitIfAnyExists then
				   if newClass.calc_rom_ids <> '' then begin result := true; exit; end;
				 //nie dodawaj obiektu jezeli ten obiekt juz jest
				 if not existsValue(newClass.calc_rom_ids, [';'], keyValues) then
				 begin
				   newClass.calc_rom_ids := merge(newClass.calc_rom_ids,keyValues,';');
				   // omit cell if operation is not allowed
					 if not CommitClassChange then exit;
					 succesFlag := true;
				 end;
			   end;
	   clAttachOwner:
			   begin
				 If not existsValue(newClass.owner, [';'], keyValues) then
				 begin
				   newClass.owner := merge(newClass.owner, keyValues,';');
				   // omit cell if operation is not allowed
					 if not CommitClassChange then exit;
					 succesFlag := true;
				 end;
			   end;
	   clChangeSub:
			   begin
				 //nie zmieniaj obiektu jezeli juz jest
				 if not (newClass.sub_id = strtoint(keyValues)) then
				 begin
				   newClass.sub_id := strtoint(keyValues);
				   newClass.desc1 := copyValue(keyValueDsp, Fprogramsettings.CopyField1.itemindex=2 {2=subject}, newClass.desc1);
				   newClass.desc2 := copyValue(keyValueDsp, Fprogramsettings.CopyField2.itemindex=2            , newClass.desc2);
				   newClass.desc3 := copyValue(keyValueDsp, Fprogramsettings.CopyField3.itemindex=2            , newClass.desc3);
				   newClass.desc4 := copyValue(keyValueDsp, Fprogramsettings.CopyField4.itemindex=2            , newClass.desc4);
				   // omit cell if operation is not allowed
					 if not CommitClassChange then exit;
					 succesFlag := true;
				 end;
			   end;
	   clChangeFor:
			   begin
				 //nie zmieniaj obiektu jezeli juz jest
				 if not (newClass.for_id = strtoint(keyValues)) then
				 begin
				   newClass.for_id := strtoint(keyValues);
				   newClass.desc1 := copyValue(keyValueDsp, Fprogramsettings.CopyField1.itemindex=3 {3=form}, newClass.desc1);
				   newClass.desc2 := copyValue(keyValueDsp, Fprogramsettings.CopyField2.itemindex=3         , newClass.desc2);
				   newClass.desc3 := copyValue(keyValueDsp, Fprogramsettings.CopyField3.itemindex=3         , newClass.desc3);
				   newClass.desc4 := copyValue(keyValueDsp, Fprogramsettings.CopyField4.itemindex=3         , newClass.desc4);
				   // omit cell if operation is not allowed
					 if not CommitClassChange then exit;
					 succesFlag := true;
				 end;
			   end;
	   clChangeOwner:
			   begin
				 //nie zmieniaj obiektu jezeli juz jest
				 if not (newClass.owner =  keyValues) then
				 begin
				   newClass.owner := keyValues;
				   // omit cell if operation is not allowed
					 if not CommitClassChange then exit;
					 succesFlag := true;
				 end;
			   end;
	   clChangeCColor:
			   begin
				 //nie zmieniaj obiektu jezeli juz jest
				 if not (newClass.class_colour =  StrToInt(keyValues) ) then
				 begin
				   newClass.class_colour := strToInt(keyValues);
				   // omit cell if operation is not allowed
					 if not CommitClassChange then exit;
					 succesFlag := true;
				 end;
			   end;
	   clChangeDesc1:
			   begin
				 //nie zmieniaj obiektu jezeli juz jest
				 if not (newClass.desc1 =  keyValues) then
				 begin
				   newClass.desc1 := keyValues;
				   // omit cell if operation is not allowed
					 if not CommitClassChange then exit;
					 succesFlag := true;
				 end;
			   end;
	   clChangeDesc2:
			   begin
				 //nie zmieniaj obiektu jezeli juz jest
				 if not (newClass.desc2 =  keyValues) then
				 begin
				   newClass.desc2 := keyValues;
				   // omit cell if operation is not allowed
					 if not CommitClassChange then exit;
					 succesFlag := true;
				 end;
			   end;
	   clChangeDesc3:
			   begin
				 //nie zmieniaj obiektu jezeli juz jest
				 if not (newClass.desc3 =  keyValues) then
				 begin
				   newClass.desc3 := keyValues;
				   // omit cell if operation is not allowed
					 if not CommitClassChange then exit;
					 succesFlag := true;
				 end;
			   end;
	   clChangeDesc4:
			   begin
				 //nie zmieniaj obiektu jezeli juz jest
				 if not (newClass.desc4 =  keyValues) then
				 begin
				   newClass.desc4 := keyValues;
				   // omit cell if operation is not allowed
					 if not CommitClassChange then exit;
					 succesFlag := true;
				 end;
			   end;
	  end;

	  //sprawdzenie, czy mozna zaplanowac zajecie  - niepotrzebne, bo ewentualny komunikat o bledzie zwroci procedura insertClass
	  //if not canInsertClass ( newClass ) then
	  //begin
	  //  SError('Nie mo¿na przesun¹æ rekordu za wzglêdu na konflikt z innymi zaplanowanymi rekordami');
	  //  exit;
	  //end;

	  //grid.Col :=  grid.Col + deltaX;
	  //grid.row :=  grid.row + deltaY;
	  result := true;
	end;

begin
 if not internalModifyClass then begin
   result := false;
   Cofnij1Click(nil);
 end else begin
   result := true;
 end;
end;


procedure TFMain.modifyClasses;
  procedure moveSelection ( deltaX, deltaY : integer );
  var myRect: TGridRect;
  begin
    myRect         := Grid.Selection;
    myRect.Left    := myRect.Left + deltaX;
    myRect.Top     := myRect.Top + deltaY;
    myRect.Right   := myRect.Right + deltaX;
    myRect.Bottom  := myRect.Bottom + deltaY;
    Grid.Selection := myRect;
  end;

  var xp, yp : integer;
      xstart, xend, ystart, yend, dx, dy : integer;
      cellsSucceed    : integer;
      cellsNotSucceed : integer;
      cellsTotal      : integer;
      successFlag     : boolean;
      autoSaverWasEnabled : boolean;

begin
  cellsSucceed := 0;
  cellsNotSucceed := 0;
  uutilities.suppressedDeleteClassOwners := ''; //fresh batch: show each owner's 'cannot change' message at most once

  dmodule.CommitTrans;

  With grid do begin
   if deltaX > 0 then dx := -1 else dx := 1;
   if deltaY > 0 then dy := -1 else dy := 1;

   if dx > 0 then begin
     xstart := Selection.Left;
     xend   := Selection.right;
   end else begin
     xstart := Selection.right;
     xend   := Selection.left;
   end;

   if dy > 0 then begin
     ystart := Selection.Top;
     yend   := Selection.bottom;
   end else begin
     ystart := Selection.bottom;
     yend   := Selection.top;
   end;

  end;

  xstart := xstart - dx;
  ystart := ystart - dy;

  yp := ystart;

  autoSaverWasEnabled := weekSyncBatchBegin;
  try
  FProgress.ShowInfo(iif(operation = clMove, 'Przenoszenie zajêæ', iif(operation = clCopy, 'Kopiowanie zajêæ', 'Zmiana zaznaczonych zajêæ')));
  cellsTotal := abs(xend-xstart)*abs(yend-ystart);

  repeat
    yp := yp + dy;
    xp := xstart;
    repeat
     xp := xp + dx;
     if not modifyClass ('N/A', xp , yp , deltaX, deltaY, operation, keyValue, keyValueDsp, successFlag,exitIfAnyExists ) then begin FProgress.Hide; exit; end;
     if successFlag then cellsSucceed    := cellsSucceed +1
                    else cellsNotSucceed := cellsNotSucceed +1;
     //FProgress.Refresh;
     FProgress.ProgressBar.Position := Round((cellsSucceed+cellsNotSucceed)*FProgress.ProgressBar.Max / cellsTotal);
    until xp = xend;
  until yp = yend;
  FProgress.Hide;
  finally
    weekSyncBatchEnd(autoSaverWasEnabled);
  end;

  moveSelection ( deltaX, deltaY);

  {
  case operation of
    clDeleteLec    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clDeleteGro    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clDeleteRes    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clDeleteSub    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clDeleteDesc1    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clDeleteDesc2    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clDeleteDesc3    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clDeleteDesc4    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clAttachLec    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clAttachGro    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clAttachRes    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clChangeSub    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clChangeFor    : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clChangeOwner  : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clChangeCColor : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clChangeDesc1 : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clChangeDesc2 : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clChangeDesc3 : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
    clChangeDesc4 : SError('Zrobione. '+cr+'Zmian: ' + inttostr(cellsSucceed) + cr +cr + 'Komórki bez zmian: ' + inttostr(cellsNotSucceed) );
  end;
  }
end;

procedure TFMain.bmoveUpClick(Sender: TObject);
begin
  modifyClasses ( 0, -1, clMove,'','' );
  refreshGridAndLegend;
end;

procedure TFMain.bmoveDownClick(Sender: TObject);
begin
  inherited;
  modifyClasses ( 0, +1, clMove,'','' );
  refreshGridAndLegend;
end;

procedure TFMain.bmoveLeftClick(Sender: TObject);
begin
  modifyClasses ( -1, 0, clMove,'','' );
  refreshGridAndLegend;
end;

procedure TFMain.bmoverightClick(Sender: TObject);
begin
  modifyClasses ( +1, 0, clMove,'','' );
  refreshGridAndLegend;
end;

procedure TFMain.Zestawywarto1Click(Sender: TObject);
begin
  inherited;
  VALUE_SETSShowModalAsBrowser;
end;

procedure TFMain.Listywarto1Click(Sender: TObject);
begin
  inherited;
  LOOKUPSShowModalAsBrowser('');
end;

procedure TFMain.changePassword(WindowLabel : String );
begin
   Application.CreateForm(TFChangePassword, FChangePassword);
   if (WindowLabel <>'') then fchangepassword.Caption := WindowLabel;
   if fchangepassword.showmodal = mrOK then begin
    dmodule.SQL('alter user '+DM.UserName+' identified by "'+fchangepassword.ENewPassword.Text+'"');
    SError('Has³o u¿ytkownika '+DM.UserName+' zosta³o zmienione. Stare has³o utraci³o wa¿noœæ, zapamiêtaj nowe has³o');
   end;
   fchangepassword.Free;
   fchangepassword := nil;
end;


procedure TFMain.Zmiehas1Click(Sender: TObject);
begin
   if isSSOLogin then begin SError('Aby zmieniæ has³o, naciœnij kombinacjê klawiszy Alt+Ctrl+Delete i wybierz polecenie Zmieñ has³o.'); exit; end;
   changePassword('');
end;

procedure TFMain.BAddClassMouseMove(Sender: TObject; Shift: TShiftState; X,
  Y: Integer);
begin
  inherited;
  setActiveShape(1);
end;

// ramki grup przycisków na pasku: 1 = Shape1a (zajêcia), 7 = Shape7a (legenda); inne numery - ¿adna ramka
procedure TFMain.setActiveShape( no : integer);
 procedure paint(s : TShape; active : boolean);
 begin
   if active then begin s.Pen.Style := psDot;   s.Pen.Color := clBlack;  end
             else begin s.Pen.Style := psSolid; s.Pen.Color := clSilver; end;
 end;
begin
 paint(Shape1a, no = 1);
 paint(Shape7a, no = 7);
 timerShapes := 9;
end;


procedure TFMain.TimerShapesEngineTimer(Sender: TObject);
var trace : string;
begin
try
  trace := '';
  If timerShapes > 0 Then timerShapes := timerShapes - 1;
  trace := '1';
  If timerShapes = 1 Then Begin
    trace := '2';
    setActiveShape(0);
    trace := '3';
  end;
except
  SError('B³¹d wewnêtrzny: Shape ' + trace);
end;
end;

procedure TFMain.bconflictspopupMouseMove(Sender: TObject; Shift: TShiftState; X,
  Y: Integer);
begin
  setActiveShape(3);
end;

procedure TFMain.BIMPMouseMove(Sender: TObject; Shift: TShiftState; X,
  Y: Integer);
begin
  setActiveShape(7);
end;

procedure TFMain.GridMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var hdrObj, hdrHour, lastRow, hdrCol : integer;
    hdrTS  : TTimeStamp;
    myRect : TGridRect;
    isHeaderRow : boolean;
begin
 // klikniêcie w szar¹ komórkê z dat¹ (nag³ówek dnia, np. "07 X"): zaznacz wszystkie godziny tego dnia (ca³y s³upek);
 // kilka dat zaznaczonych przeci¹gniêciem myszy w poziomie (jeden wiersz dat): wszystkie godziny zaznaczonych dni
 if (Button = mbLeft) and (Shift * [ssShift, ssCtrl] = []) then begin
   myRect := Grid.Selection;
   // wiersz dat: któraœ z zaznaczonych komórek jest dat¹ (komórki spoza okresu w tym wierszu nie s¹ datami)
   isHeaderRow := false;
   if (myRect.Top = myRect.Bottom) and (myRect.Left >= Grid.FixedCols) then
     for hdrCol := myRect.Left to myRect.Right do begin
       hdrObj := AObjectId;
       if convertGrid.ColRowToDate(hdrObj, hdrTS, hdrHour, hdrCol, myRect.Top) = ConvHeader then begin isHeaderRow := true; break; end;
     end;
   if isHeaderRow then begin
     lastRow := myRect.Top + convertGrid.convertSingleObject.MaxIloscGodzin;
     if lastRow > Grid.RowCount - 1 then lastRow := Grid.RowCount - 1;
     myRect.Top    := myRect.Top + 1;
     myRect.Bottom := lastRow;
     if myRect.Top <= myRect.Bottom then Grid.Selection := myRect;
   end;
 end;

 refreshLegend;

 with grid.Selection  Do
 // at least 2 cells selected
 if (Left <> Right) or (Top <> Bottom) or (mbRight = Button) then begin
   ftoolwindow.showtoolwindow;
 end;

 autoExpandSelection;
end;

procedure TFMain.FormShow(Sender: TObject);

 procedure x;
 var
   lf : TLogFont;
   tf : TFont;
 begin
   with FcellLayout.Image1.Canvas do begin
     Font.Name := 'Arial';
     Font.Size := 8;
     tf := TFont.Create;
     try
       tf.Assign(Font);
       GetObject(tf.Handle, sizeof(lf), @lf);
       lf.lfEscapement := 900;
       lf.lfOrientation := 450;
       tf.Handle := CreateFontIndirect(lf);
       Font.Assign(tf);
     finally
       tf.Free;
     end;
     TextOut(0, FcellLayout.image1.Height, 'Chcê ustaliæ wysokoœæ');
   end;
 end;

begin
  FProgress.Hide;
  // przeci¹ganie zajêæ myszk¹: w³asna obs³uga komunikatów siatki (raz, przed pierwszym klikniêciem)
  if not Assigned(OldGridWndProc) then begin
    OldGridWndProc  := Grid.WindowProc;
    Grid.WindowProc := GridWndProc;
  end;
  // "Gdzie mogê przenieœæ zajêcia?": przycisk dwustanowy (stan w seeAvailOn), w³¹czony - ca³y przycisk czerwony,
  // subtelnie mruga. Czerwone jest t³o glifu przycisku (ikona na czerwonym tle prawie na ca³¹ powierzchniê przycisku):
  // przy motywach XP p³aski TSpeedButton maluje t³o rodzica, wiêc kolorowe t³o pod przyciskiem nie by³oby widoczne
  if not Assigned(seeAvailBlink) then begin
    seeAvailGlyphNormal := TBitmap.Create;
    seeAvailGlyphNormal.Assign(bSeeAvailable.Glyph);
    seeAvailGlyphRed   := seeAvailableGlyph(clRed);
    seeAvailGlyphLight := seeAvailableGlyph($008080FF);   // jasnoczerwony
    seeAvailBlink := TTimer.Create(self);
    seeAvailBlink.Interval := 700;
    seeAvailBlink.Enabled := false;
    seeAvailBlink.OnTimer := seeAvailableBlinkTick;
  end;
  //2026-11: Plan2 - drag & drop of a study plan item from the "Plan studiów" list onto the grid
  if plan2Sel = nil then plan2Sel := TSplNodeInfo.Create;
  Grid.OnDragOver := GridPlan2DragOver;
  Grid.OnDragDrop := GridPlan2DragDrop;
  dockingPanel := strToInt( getSystemParam('FLegend.dockingPanel', inttostr(C_RIGHT) ));
  x;
  embedRorButtons;
  layoutSearchMenu;
  if resizeMode then exit;
  ShowFreeTermsLClick(nil);
  BLoginClick(nil);
  if not DModule.ADOConnection.Connected then exit;

  TreeMode.OnChange := nil;
  TreeMode.ItemIndex := 0;
  TreeMode.OnChange := TreeModeChange;
  plan2TreeModeSync; //2026-11: Plan2

  RefreshAfterOnShow.Enabled := true;
  setupFillButton;
end;

// 2026-11: pierwsze uruchomienie bez mrugniêcia siatki. Siatka jest budowana w FormShow (BLoginClick), a dopiero
// tutaj zmienia siê uk³ad okna (panel menu, zadokowana legenda, pe³ny ekran) - wczeœniej siatka rysowa³a siê przy
// ka¿dej z tych zmian. Teraz rysowanie siatki jest zamro¿one od zalogowania (BLoginClick) do koñca tej procedury
// i siatka jest rysowana raz, w docelowym uk³adzie.
procedure TFMain.RefreshAfterOnShowTimer(Sender: TObject);
var i : integer;
begin
 RefreshAfterOnShow.Enabled := false;
 SwitchMenu.Down  := (getSystemParam('SwitchMenu.Down')='+') or (getSystemParam('SwitchMenu.Down')='');
 Legend.Down      := (getSystemParam('Legend.Down')='+') or (getSystemParam('Legend.Down')='');
 BFullScreen.down := (getSystemParam('BFullScreen.down')='+') or (getSystemParam('BFullScreen.down')='');

 try
   // pe³ny ekran tworzy okno na nowo (nowe uchwyty siatki) - dlatego najpierw, a potem ponowne zamro¿enie
   Penyekran1Click(nil);
   if gridPaintFrozen then begin
     gridPaintFrozen := false;
     freezeGridPaint;
   end;
   SwitchMenuClick(nil);
   LegendClick(nil);
   updateLeftPanel;
   userLogged := true;
 finally
   unfreezeGridPaint;
 end;
 //2026-11: TreeMode as at the closing of the program (by the name - "Plan studiów" is added to the list at the start)
 i := TreeMode.Items.IndexOf(getSystemParam('TreeMode.Text'));
 if (i > 0) and (i <> TreeMode.ItemIndex) then begin
   TreeMode.ItemIndex := i;
   TreeModeChange(nil);
 end;
end;

// siatka i nag³ówek nie s¹ rysowane (WM_SETREDRAW) - zachowuj¹ rozmiar i wyrównanie, w odró¿nieniu od Visible := false
procedure TFMain.freezeGridPaint;
begin
  if gridPaintFrozen then exit;
  SendMessage(Grid.Handle, WM_SETREDRAW, 0, 0);
  SendMessage(HeaderGrid.Handle, WM_SETREDRAW, 0, 0);
  gridPaintFrozen := true;
end;

procedure TFMain.unfreezeGridPaint;
begin
  if not gridPaintFrozen then exit;
  gridPaintFrozen := false;
  SendMessage(Grid.Handle, WM_SETREDRAW, 1, 0);
  SendMessage(HeaderGrid.Handle, WM_SETREDRAW, 1, 0);
  RedrawWindow(HeaderGrid.Handle, nil, 0, RDW_ERASE or RDW_FRAME or RDW_INVALIDATE or RDW_ALLCHILDREN or RDW_UPDATENOW);
  RedrawWindow(Grid.Handle, nil, 0, RDW_ERASE or RDW_FRAME or RDW_INVALIDATE or RDW_ALLCHILDREN or RDW_UPDATENOW);
end;

procedure TFMain.BFullScreenClick(Sender: TObject);
begin
 if BFullScreen.Down then
 begin
   resizeMode := true;
   fmain.BorderStyle := bsNone;
   fmain.WindowState := wsMaximized;
   resizeMode := false;
   BCloseApp.Visible := true;
 end
 else
 begin
   resizeMode := true;
   fmain.BorderStyle := bsSizeable;
   //fmain.WindowState := wsNormal;
   resizeMode := false;
   BCloseApp.Visible := false;
 end;
 embedRorButtons; // zmiana stylu okna tworzy pola od nowa - margines pola trzeba ustawiæ ponownie
end;

// przyciski wewn¹trz pól wyboru, przy prawej krawêdzi - jak w wersji WEB; od prawej:
//   wyk³adowca / grupa / sala / zasób: ShowFreeTermsL (poka¿ wolne terminy - przy liœcie trybu ShowAllAnyL za polem),
//     rorL (organizer), selectl (wybór), Rotuj (jak dwuklik pola) - pierwszy od lewej,
//     widoczny tylko przy co najmniej dwóch obiektach w polu (ukryty nie zostawia przerwy),
//   przedmiot / forma: BClearSx / BClearF (wyczyœæ), DrawSuppressionS / DrawSuppressionF (wyró¿niaj).
// Pole dostaje prawy margines na szerokoœæ przycisków (EM_SETMARGINS), ¿eby tekst nie wchodzi³ pod przyciski.
// Wywo³ywane wielokrotnie (FormShow, pe³ny ekran): po odtworzeniu uchwytu pola margines jest tracony.
procedure TFMain.embedRorButtons;
  const W = 20;
  // kolejne kontrolki od prawej krawêdzi pola; niewidoczne nie zajmuj¹ miejsca
  procedure embed(ed : TEdit; const ctrls : array of TControl);
  var t, x : integer;
  begin
    x := ed.ClientWidth;
    for t := 0 to High(ctrls) do begin
      if ctrls[t].Parent <> ed then begin
        ctrls[t].Parent  := ed;
        ctrls[t].Anchors := [akTop, akRight];
      end;
      if not ctrls[t].Visible then continue;
      if ctrls[t] is TCheckBox then begin
        x := x - 17;                // 1 piksel odstêpu z lewej - pole wyboru nie przylega do przycisku obok
        ctrls[t].SetBounds(x + 1, (ed.ClientHeight - 16) div 2, 15, 16);
      end else begin
        x := x - W;
        ctrls[t].SetBounds(x, 0, W, ed.ClientHeight);
      end;
    end;
    SendMessage(ed.Handle, EM_SETMARGINS, EC_RIGHTMARGIN, MakeLong(0, ed.ClientWidth - x + 2));
  end;
  // przycisk "Rotuj": pierwszy na koniec listy (LROR) - to samo co dwuklik pola; ikona: strza³ka w kó³ku
  // (BMP 16x16, 24 bity, t³o - fuksja = kolor przezroczysty)
  function rotateButton(ed : TEdit) : TBitBtn;
  const
  RotateGlyphHex =
    '424D360300000000000036000000280000001000000010000000010018000000000000030000130B0000130B00000000000000000000FF00FFFF00FF' +
    'FF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FF' +
    'DFD8D3D1C6BEDFD8D3FF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFBAAA9E5F3A1E5F3A1E5F3A1E5F3A1E5F3A1E' +
    'BAAA9EFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FF98806D5F3A1E5F3A1E6C4A318C715D6C4A315F3A1E5F3A1E98806DFF00FFFF00FF' +
    'FF00FFFF00FFFF00FFFF00FFC3B5AA5F3A1E5F3A1ED1C6BEFF00FFFF00FFFF00FFD1C6BE5F3A1E5F3A1EC3B5AAFF00FFFF00FFFF00FFFF00FFFF00FF' +
    '6A472D5F3A1ECBBFB6FF00FFFF00FFFF00FFFF00FFFF00FFCBBFB65F3A1E6A472DFF00FFFF00FFFF00FFFF00FFF1EDEB5F3A1E5F3A1EFF00FFFF00FF' +
    'FF00FFFF00FFFF00FFFF00FFFF00FF5F3A1E5F3A1EF1EDEBFF00FFFF00FFFF00FFE8E3DF5F3A1E75553DFF00FFFF00FFFF00FFFF00FFFF00FFFF00FF' +
    'FF00FF75553D5F3A1EE8E3DFFF00FFFF00FFFF00FFFF00FF5F3A1E5F3A1EFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FF7252395F3A1EFF00FF' +
    'FF00FFFF00FFFF00FFFF00FF7859415F3A1EB4A396FF00FF98806DDCD5CEFF00FFFF00FFFF00FFFF00FFDFD8D3FF00FFFF00FFFF00FFFF00FFFF00FF' +
    'D7CDC65F3A1E5F3A1EAC988A5F3A1E644025FF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFB7A79A5F3A1E5F3A1E' +
    '5F3A1E5F3A1E927865FF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFDCD5CE5F3A1E5F3A1E5F3A1E5F3A1EC8BCB2' +
    'FF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FF5F3A1E5F3A1E613C21927865CBBFB6FF00FFFF00FFFF00FFFF00FF' +
    'FF00FFFF00FFFF00FFFF00FFFF00FFFF00FFDFD8D3BAAA9EE8E3DFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FF' +
    'FF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FFFF00FF';
  var bmp : TBitmap;
      ms  : TMemoryStream;
      buf : array of byte;
  begin
    result := TBitBtn(ed.FindComponent('rot_' + ed.Name));
    if result <> nil then exit;
    result := TBitBtn.Create(ed);
    result.Name     := 'rot_' + ed.Name;
    result.Caption  := '';
    result.Hint     := 'Rotuj: pierwszy na koniec listy, kolejny staje siê pierwszym (to samo co dwuklik pola)';
    result.ShowHint := true;
    result.OnClick  := rotateClick;
    bmp := TBitmap.Create;
    ms  := TMemoryStream.Create;
    try
      SetLength(buf, Length(RotateGlyphHex) div 2);
      HexToBin(PChar(RotateGlyphHex), PChar(@buf[0]), Length(buf));
      ms.WriteBuffer(buf[0], Length(buf));
      ms.Position := 0;
      bmp.LoadFromStream(ms);
      result.Glyph.Assign(bmp);
    finally
      ms.Free;
      bmp.Free;
    end;
  end;
  // "Rotuj" ma sens tylko przy kilku obiektach w polu (identyfikatory oddzielone œrednikiem)
  function rotate(ed : TEdit; ids : TEdit) : TBitBtn;
  begin
    result := rotateButton(ed);
    result.Visible := WordCount(ids.Text, [';']) > 1;
  end;
begin
  // wywo³anie z OnChange pól w trakcie wczytywania formularza - kontrolki mog¹ jeszcze nie istnieæ
  if (csLoading in ComponentState) or (CONPERIOD_VALUE = nil) or (conResCat1_value = nil) or (BClearF = nil) or (BitBtnCLEARROLE = nil) then exit;
  embed(CONLECTURER_value, [ShowFreeTermsL,       rorL,       selectl,       rotate(CONLECTURER_value, CONLECTURER)]);
  embed(CONGROUP_value,    [ShowFreeTermsG,       rorG,       selectg,       rotate(CONGROUP_value,    CONGROUP)]);
  embed(conResCat0_value,  [ShowFreeTermsR,       rorR,       selectr,       rotate(conResCat0_value,  conResCat0)]);
  embed(conResCat1_value,  [ShowFreeTermsResCat1, rorResCat1, selectResCat1, rotate(conResCat1_value,  conResCat1)]);
  embed(CONSUBJECT_value,  [BClearSx, DrawSuppressionS]);
  embed(CONFORM_VALUE,     [BClearF,  DrawSuppressionF]);
  embed(CONROLE_VALUE,     [BitBtnCLEARROLE]);
  if Assigned(FSettings) then layoutPeriodButtons;
end;

// 2026-12: "Wyczyœæ autoryzacjê" (X) wewn¹trz pola Autoryzacja - widoczny, gdy autoryzacja jest wybrana.
// Dawniej TSpeedButton obok pola: po poszerzeniu pola znalaz³ siê pod nim (kontrolka graficzna jest zawsze
// rysowana pod polem edycyjnym), wiêc znikn¹³.
procedure TFMain.roleClearSync;
begin
  if BitBtnCLEARROLE = nil then exit;
  BitBtnCLEARROLE.Visible := not isBlank(conRole.Text) and ((TabViewType.TabIndex <4) or (TabViewType.TabIndex=5));
  embedRorButtons;
end;

// "Rotuj" wewn¹trz pola - to samo co podwójne klikniêcie pola
procedure TFMain.rotateClick(Sender: TObject);
var ed : TControl;
begin
  ed := (Sender as TControl).Parent;
  if ed = CONLECTURER_value then CONLECTURER_valueDblClick(ed) else
  if ed = CONGROUP_value    then CONGROUP_valueDblClick(ed)    else
  if ed = conResCat0_value  then conResCat0_valueDblClick(ed)  else
  if ed = conResCat1_value  then conResCat1_valueDblClick(ed);
end;

// ---- przeci¹ganie zajêæ myszk¹ (drag and drop) -------------------------------------------------------
// Ponowne klikniêcie komórki, która JU¯ jest zaznaczona, i przeci¹gniêcie przenosi zajêcia ca³ego
// zaznaczonego obszaru o tyle samo kolumn i wierszy - dok³adnie jak Wytnij + Wklej (modifyClasses clMove:
// te same kontrole uprawnieñ, konfliktów, w³aœciciela, synchronizacji tygodni). Klikniêcie bez ruchu myszy
// dzia³a jak dotychczas (komunikaty s¹ odtwarzane siatce), klikniêcie niezaznaczonej komórki - bez zmian.

function TFMain.gridDragCanStart(X, Y : integer; keys : integer) : boolean;
var c, r, obj, h : integer;
    ts_ : TTimeStamp;
begin
  result := false;
  if not mmAllowGridDrag.Checked then exit;                  // wy³¹czone w menu
  if (keys and (MK_SHIFT or MK_CONTROL)) <> 0 then exit;    // Shift/Ctrl - zwyk³e zaznaczanie
  if TabViewType.TabIndex >= 4 then exit;                    // kalendarz rezerwacji, przedmiot - bez przenoszenia
  if not (UUtilityParent.CanInsert and UUtilityParent.CanDelete) then exit;   // jak Wytnij (usuwanie) + Wklej (wstawianie)
  Grid.MouseToCell(X, Y, c, r);
  if (c < Grid.FixedCols) or (r < Grid.FixedRows) then exit;
  with Grid.Selection do
    if (c < Left) or (c > Right) or (r < Top) or (r > Bottom) then exit;   // tylko ju¿ zaznaczona komórka
  obj := AObjectId;
  if convertGrid.ColRowToDate(obj, ts_, h, c, r) <> ConvClass then exit;   // komórka godziny (nie nag³ówek)
  result := true;
end;

procedure TFMain.GridWndProc(var Message: Messages.TMessage);
var pt : TPoint;
begin
  case Message.Msg of
    WM_LBUTTONDOWN:
      if (not gridDragPending) and
         gridDragCanStart(SmallInt(LoWord(Message.LParam)), SmallInt(HiWord(Message.LParam)), Message.WParam) then begin
        gridDragPending := true;
        gridDragActive  := false;
        gridDragDownMsg := Message;
        gridDragStartPt := Point(SmallInt(LoWord(Message.LParam)), SmallInt(HiWord(Message.LParam)));
        gridDragRect    := Grid.Selection;
        Grid.MouseToCell(gridDragStartPt.X, gridDragStartPt.Y, gridDragCol, gridDragRow);
        FToolWindow.Hide;
        if Grid.CanFocus and (not Grid.Focused) then Grid.SetFocus;
        SetCapture(Grid.Handle);
        exit;
      end;
    WM_MOUSEMOVE:
      if gridDragPending then begin
        pt := Point(SmallInt(LoWord(Message.LParam)), SmallInt(HiWord(Message.LParam)));
        if (not gridDragActive) and ((abs(pt.X - gridDragStartPt.X) > 4) or (abs(pt.Y - gridDragStartPt.Y) > 4)) then begin
          gridDragActive := true;
          Screen.Cursor  := crDrag;
        end;
        if gridDragActive then gridDragPreview(pt.X, pt.Y);
        exit;
      end;
    WM_LBUTTONUP:
      if gridDragPending then begin
        pt := Point(SmallInt(LoWord(Message.LParam)), SmallInt(HiWord(Message.LParam)));
        gridDragPending := false;
        ReleaseCapture;
        Screen.Cursor := crDefault;
        if gridDragActive then begin
          gridDragActive := false;
          gridDragFinish(pt.X, pt.Y);
        end else begin
          // zwyk³e klikniêcie bez ruchu myszy: odtwórz je - siatka zachowuje siê jak dotychczas
          OldGridWndProc(gridDragDownMsg);
          OldGridWndProc(Message);
        end;
        exit;
      end;
    WM_KEYDOWN:
      if gridDragPending and (Message.WParam = VK_ESCAPE) then begin
        gridDragCancel;
        exit;
      end;
    WM_CANCELMODE, WM_CAPTURECHANGED:
      if gridDragPending then gridDragCancel;
  end;
  OldGridWndProc(Message);
end;

// podgl¹d: zaznaczenie przesuniête w miejsce upuszczenia; przy krawêdzi siatka siê przewija
procedure TFMain.gridDragPreview(X, Y : integer);
var c, r, dx, dy : integer;
    myRect : TGridRect;
begin
  if (X > Grid.ClientWidth - 12) and (Grid.LeftCol + Grid.VisibleColCount < Grid.ColCount) then Grid.LeftCol := Grid.LeftCol + 1;
  if (Y > Grid.ClientHeight - 12) and (Grid.TopRow + Grid.VisibleRowCount < Grid.RowCount) then Grid.TopRow := Grid.TopRow + 1;
  Grid.MouseToCell(X, Y, c, r);
  if (c >= 0) and (c < Grid.FixedCols) and (Grid.LeftCol > Grid.FixedCols) then Grid.LeftCol := Grid.LeftCol - 1;
  if (r >= 0) and (r < Grid.FixedRows) and (Grid.TopRow > Grid.FixedRows) then Grid.TopRow := Grid.TopRow - 1;
  if (c < Grid.FixedCols) or (r < Grid.FixedRows) then exit;
  dx := c - gridDragCol;
  dy := r - gridDragRow;
  myRect.Left   := gridDragRect.Left   + dx;
  myRect.Right  := gridDragRect.Right  + dx;
  myRect.Top    := gridDragRect.Top    + dy;
  myRect.Bottom := gridDragRect.Bottom + dy;
  if (myRect.Left < Grid.FixedCols) or (myRect.Top < Grid.FixedRows) or
     (myRect.Right > Grid.ColCount - 1) or (myRect.Bottom > Grid.RowCount - 1) then exit;
  Grid.Selection := myRect;
end;

// upuszczenie: jak pasteArea po cutArea - przeniesienie zajêæ przeci¹ganego obszaru o (dx, dy)
procedure TFMain.gridDragFinish(X, Y : integer);
var c, r, dx, dy, xp, yp, obj, h : integer;
    ts_ : TTimeStamp;
begin
  Grid.MouseToCell(X, Y, c, r);
  Grid.Selection := gridDragRect;   // modifyClasses przenosi zajêcia z bie¿¹cego zaznaczenia
  if (c < Grid.FixedCols) or (r < Grid.FixedRows) then exit;   // upuszczono poza siatk¹ - bez zmian
  dx := c - gridDragCol;
  dy := r - gridDragRow;
  if (dx = 0) and (dy = 0) then exit;
  // the target cells: hours only (not a header of a day / a week, not outside the grid) - otherwise nothing moved
  obj := AObjectId;
  for xp := gridDragRect.Left to gridDragRect.Right do
    for yp := gridDragRect.Top to gridDragRect.Bottom do
      if convertGrid.ColRowToDate(obj, ts_, h, xp, yp) = ConvClass then
        if (xp + dx < Grid.FixedCols) or (xp + dx > Grid.ColCount - 1) or
           (yp + dy < Grid.FixedRows) or (yp + dy > Grid.RowCount - 1) or
           (convertGrid.ColRowToDate(obj, ts_, h, xp + dx, yp + dy) <> ConvClass) then begin
          FFloatingMessage.showModal('Nie mo¿na przenieœæ zajêæ w to miejsce - to nie jest komórka godziny (np. nag³ówek dnia)');
          exit;
        end;
  modifyClasses(dx, dy, clMove, '', '');
  refreshGridAndLegend;
end;

procedure TFMain.gridDragCancel;
begin
  gridDragPending := false;
  gridDragActive  := false;
  if GetCapture = Grid.Handle then ReleaseCapture;
  Screen.Cursor  := crDefault;
  Grid.Selection := gridDragRect;
end;

procedure TFMain.GridMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  FToolWindow.hide;
end;

procedure TFMain.Timer1Timer(Sender: TObject);
var offset : integer;
    trace : string;
    cursorPos       : TPoint;
begin
     //“A call to an OS function failed” problem
     //Use cursorPos.Y instead of Mouse.CursorPos.Y
     //more: http://stackoverflow.com/questions/983738/call-to-tmouse-getcursorpos-sometimes-fails-with-a-call-to-an-os-function-faile
     GetCursorPos(cursorPos);
try
  if disableFurtherActivities then exit;
  // hide toolbar and ballon when application is not active or main form is not active
  trace := '1.';
  if (not application.Active) or ( (application.Active) and (not application.MainForm.Active ) )  then begin
    trace := '2.';
    hideBaloonHint;
    trace := '3.';
    if not ftoolWindow.Active then
      ftoolWindow.Hide;
    trace := '4.';
    if not fCellLayout.Active then
      fCellLayout.Hide;
    trace := '5.';
  end;

  trace := '6.';
  if BFullScreen.Down then offset := 0 else offset := 20;
  trace := '7.';
except
 on e:exception do begin
  disableFurtherActivities := true;
  SError('B³¹d wewnêtrzny: Ballon hint ' + trace + e.message);
 end;
end;
end;

procedure TFMain.bSeeAvailableClick(Sender: TObject);
var changed : boolean;
begin
  // 2026-11: przycisk dwustanowy - wciœniêty: kropki zajêtoœci pokazuj¹ terminy, do których nie mo¿na przenieœæ
  // zaznaczonych zajêæ; pola wyk³adowcy, grupy, zasobu i "poka¿ wolne terminy" pozostaj¹ bez zmian
  seeAvailOn := not seeAvailOn;
  if seeAvailOn then
    if not seeAvailableCollect(changed) then begin
      seeAvailOn := false;
      seeAvailableLook;
      SError( format('Zaznacz %s',[fprogramsettings.profileObjectNameClassacc.text]) );
      exit;
    end;
  seeAvailableLook;
  seeAvailableReload;
end;

// wygl¹d przycisku: tryb w³¹czony - ca³y przycisk czerwony i subtelnie mruga (czerwony / jasnoczerwony)
procedure TFMain.seeAvailableLook;
begin
  if not Assigned(seeAvailBlink) then exit;
  seeAvailBlinkRed := true;
  if seeAvailOn then bSeeAvailable.Glyph.Assign(seeAvailGlyphRed)
                else bSeeAvailable.Glyph.Assign(seeAvailGlyphNormal);
  seeAvailBlink.Enabled := seeAvailOn and bSeeAvailable.Visible;
  seeAvailableHint;
end;

// podpowiedŸ przycisku: tryb w³¹czony - obiekty, dla których sprawdzana jest dostêpnoœæ (ka¿dy w osobnej linii)
procedure TFMain.seeAvailableHint;
  function lines(ids, sqlDesc : string) : string;
  var names : string;
      n : integer;
  begin
    result := '';
    if ids = '' then exit;
    names := FChange(ids, sqlDesc);
    for n := 1 to WordCount(names, [';']) do
      result := result + cr + '   ' + Trim(ExtractWord(n, names, [';']));
  end;
var s : string;
begin
  if not seeAvailOn then begin
    bSeeAvailable.Hint := 'Gdzie mogê przenieœæ zajêcie?';
    exit;
  end;
  s := 'Gdzie mogê przenieœæ zajêcie? - W£¥CZONE (kliknij, aby wy³¹czyæ)' + cr +
       iif(seeAvailCla = '', 'Zaznacz zajêcie, aby zobaczyæ, gdzie mo¿na je przenieœæ.',
                             'Kropki pokazuj¹ terminy, w których zajête s¹ obiekty zaznaczonych zajêæ:');
  if seeAvailLec <> '' then s := s + cr + fprogramsettings.profileObjectNameLs.Text + ':' + lines(seeAvailLec, sql_LECDESC);
  if seeAvailGro <> '' then s := s + cr + fprogramsettings.profileObjectNameGs.Text + ':' + lines(seeAvailGro, sql_GRODESC);
  if seeAvailRom <> '' then s := s + cr + 'Zasoby:' + lines(seeAvailRom, sql_ResCat0DESC);
  // '|' rozdziela w podpowiedzi czêœæ krótk¹ i d³ug¹
  bSeeAvailable.Hint := StringReplace(s, '|', '/', [rfReplaceAll]);
end;

procedure TFMain.seeAvailableBlinkTick(Sender: TObject);
begin
  if not (seeAvailOn and bSeeAvailable.Visible) then begin seeAvailBlink.Enabled := false; exit; end;
  seeAvailBlinkRed := not seeAvailBlinkRed;
  if seeAvailBlinkRed then bSeeAvailable.Glyph.Assign(seeAvailGlyphRed)
                      else bSeeAvailable.Glyph.Assign(seeAvailGlyphLight);
end;

// glif przycisku bSeeAvailable na tle aColor: t³o prawie na ca³¹ powierzchniê przycisku, oryginalna ikona poœrodku.
// Lewy dolny piksel glifu TSpeedButton jest kolorem przezroczystym - ustawiony na kolor, którego nie ma w reszcie glifu,
// ¿eby t³o pozosta³o nieprzezroczyste (przezroczysty jest tylko ten jeden piksel w rogu)
function TFMain.seeAvailableGlyph(aColor : TColor) : TBitmap;
var w, h, x, y, ox, oy, a, cr, cg, cb, sw, sh, i : integer;
    hasAlpha : boolean;
    tc : integer;
    bi : TBitmapInfo;
    buf : array of Byte;
    dc : HDC;
begin
  w := bSeeAvailable.Width - 4;
  h := bSeeAvailable.Height - 4;
  result := TBitmap.Create;
  result.PixelFormat := pf24bit;
  result.Width  := w;
  result.Height := h;
  result.Canvas.Brush.Color := aColor;
  result.Canvas.FillRect(Rect(0, 0, w, h));
  // ikona nak³adana piksel po pikselu: glif ma kana³ alfa (32 bity), którego Delphi 7 nie uwzglêdnia przy rysowaniu;
  // piksele czytane przez GetDIBits (kopia 32-bitowej bitmapy w Delphi 7 traci treœæ); bez kana³u alfa - przezroczysty
  // jest kolor lewego dolnego piksela (jak w TSpeedButton)
  sw := seeAvailGlyphNormal.Width;
  sh := seeAvailGlyphNormal.Height;
  if (sw > 0) and (sh > 0) then begin
    SetLength(buf, sw * sh * 4);
    FillChar(bi, SizeOf(bi), 0);
    bi.bmiHeader.biSize        := SizeOf(TBitmapInfoHeader);
    bi.bmiHeader.biWidth       := sw;
    bi.bmiHeader.biHeight      := -sh;   // od góry
    bi.bmiHeader.biPlanes      := 1;
    bi.bmiHeader.biBitCount    := 32;
    bi.bmiHeader.biCompression := BI_RGB;
    dc := GetDC(0);
    try
      GetDIBits(dc, seeAvailGlyphNormal.Handle, 0, sh, @buf[0], bi, DIB_RGB_COLORS);
    finally
      ReleaseDC(0, dc);
    end;
    cr := GetRValue(ColorToRGB(aColor)); cg := GetGValue(ColorToRGB(aColor)); cb := GetBValue(ColorToRGB(aColor));
    ox := (w - sw) div 2;
    oy := (h - sh) div 2;
    hasAlpha := false;
    for i := 0 to sw * sh - 1 do if buf[i*4+3] <> 0 then hasAlpha := true;
    i := (sh - 1) * sw * 4;   // lewy dolny piksel
    tc := buf[i] or (buf[i+1] shl 8) or (buf[i+2] shl 16);
    for y := 0 to sh - 1 do
      for x := 0 to sw - 1 do
        if (x + ox >= 0) and (x + ox < w) and (y + oy >= 0) and (y + oy < h) then begin
          i := (y * sw + x) * 4;
          if hasAlpha then a := buf[i+3]
          else if (buf[i] or (buf[i+1] shl 8) or (buf[i+2] shl 16)) = tc then a := 0
          else a := 255;
          if a > 0 then
            result.Canvas.Pixels[x + ox, y + oy] := RGB( (buf[i+2] * a + cr * (255 - a)) div 255,
                                                         (buf[i+1] * a + cg * (255 - a)) div 255,
                                                         (buf[i]   * a + cb * (255 - a)) div 255 );
        end;
  end;
  result.Canvas.Pixels[0, h - 1] := $00010203;
end;

// zasoby (wyk³adowcy, grupy, zasoby) i identyfikatory wszystkich zajêæ z zaznaczonych komórek;
// wynik false - w zaznaczeniu nie ma zajêæ (listy s¹ czyszczone - kropki znikaj¹), changed - listy siê zmieni³y
function TFMain.seeAvailableCollect(var changed : boolean) : boolean;
var col, row, k : integer;
    cl : TClass_;
    L, G, R, C : string;
    colObjs : string;   // grafik tygodniowy: obiekty kolumn, w których s¹ zaznaczone zajêcia
  procedure addIds(var list : string; ids : string);
  var n : integer;
      id : string;
  begin
    for n := 1 to WordCount(ids, [';']) do begin
      id := Trim(ExtractWord(n, ids, [';']));
      if (id <> '') and (Pos(';'+id+';', ';'+list+';') = 0) then list := Merge(list, id, ';');
    end;
  end;
  // lista bez identyfikatorów z ids
  function withoutIds(list, ids : string) : string;
  var n : integer;
      id : string;
  begin
    result := '';
    for n := 1 to WordCount(list, [';']) do begin
      id := ExtractWord(n, list, [';']);
      if Pos(';'+id+';', ';'+ids+';') = 0 then result := Merge(result, id, ';');
    end;
  end;
begin
  result  := false;
  changed := false;
  if TabViewType.TabIndex >= 4 then exit; // kalendarz rezerwacji i widok przedmiotu - bez zajêæ pojedynczych obiektów
  L := ''; G := ''; R := ''; C := ''; colObjs := '';
  with Grid.Selection do
    for col := Left to Right do
      for row := Top to Bottom do
        if GetClassByRowCol(col, row, cl) = ClassFound then begin
          addIds(L, cl.calc_lec_ids);
          addIds(G, cl.calc_gro_ids);
          addIds(R, cl.calc_rom_ids);
          addIds(C, intToStr(cl.id));
          if AObjectId <> -1 then addIds(colObjs, intToStr(AObjectId));   // GetClassByRowCol ustawia obiekt kolumny
          result := true;
        end;
  if not result then begin
    changed := (seeAvailLec <> '') or (seeAvailGro <> '') or (seeAvailRom <> '') or (seeAvailCla <> '');
    seeAvailLec := ''; seeAvailGro := ''; seeAvailRom := ''; seeAvailCla := '';
    exit;
  end;
  // grafik tygodniowy z obiektami w kolumnach: zajêcie przeniesione do innej kolumny dostaje obiekt tej kolumny
  // (wyk³adowcê / grupê / salê), wiêc zajêtoœæ obiektu kolumny, z której pochodzi, nie jest konfliktem - nie jest sprawdzana
  if (convertGrid.convertMode = ConvWeekObjects) and (colObjs <> '') then
    Case TabViewType.TabIndex Of
      0: L := withoutIds(L, colObjs);
      1: G := withoutIds(G, colObjs);
      2, 3: R := withoutIds(R, colObjs);
    end;
  k := 0;
  if (L <> seeAvailLec) or (G <> seeAvailGro) or (R <> seeAvailRom) or (C <> seeAvailCla) then k := 1;
  changed := k = 1;
  seeAvailLec := L; seeAvailGro := G; seeAvailRom := R; seeAvailCla := C;
end;

// zajêtoœæ od nowa (wczytana przed rysowaniem, jak w BuildCalendar) i przerysowanie siatki
procedure TFMain.seeAvailableReload;
begin
  BusyClassesCache.ClearCache;
  if not CanShow then exit;
  if isBlank(conPeriod.Text) then exit;
  if TabViewType.TabIndex < 4 then
    if seeAvailOn or plan2Selected or ShowFreeTermsL.Checked or ShowFreeTermsG.Checked or ShowFreeTermsR.Checked or ShowFreeTermsResCat1.Checked or (FavSelected.Checked) or (FavAll.Checked) then
      BusyClassesCache._LoadPeriod( StrToInt(NVL(conPeriod.text,'-1')) );
  Grid.Invalidate;
end;

procedure TFMain.ppDeleteClick(Sender: TObject);
begin
  BDeleteClassClick(nil);
end;

procedure TFMain.bdelpopupClick(Sender: TObject);
var point : tpoint;
    btn   : tcontrol;
begin
 btn     := sender as tcontrol;
 Point.x := 0;
 Point.y := btn.Height;
 Point   := btn.ClientToScreen(Point);
 if btn.Name = 'bdelpopup'       then fmain.DelPopup.Popup(Point.X,Point.Y);
 if btn.Name = 'beditpopup'      then fmain.EditPopup.Popup(Point.X,Point.Y);
 if btn.Name = 'bfavpopup'       then fmain.FavouritePopup.Popup(Point.X,Point.Y);
 if btn.Name = 'bReports'        then fmain.reportsPopup.Popup(Point.X,Point.Y);
 if btn.Name = 'bwww'            then fmain.wwwPopup.Popup(Point.X,Point.Y);

 if btn.Name = 'selectl'       then fmain.lecpopup.Popup(Point.X,Point.Y);
 if btn.Name = 'selectg'       then fmain.gropopup.Popup(Point.X,Point.Y);
 if btn.Name = 'selectr'       then fmain.respopup.Popup(Point.X,Point.Y);
 if btn.Name = 'selectResCat1' then fmain.ResCat1popup.Popup(Point.X,Point.Y);
 if btn.Name = 'selectFill'    then fmain.FillPopup.Popup(Point.X,Point.Y); 
 if btn.Name = 'Preview'       then fmain.PPreview.Popup(Point.X,Point.Y);
 if btn.Name = 'CopyDays'       then PPCopyDays.Popup(Point.X,Point.Y);

end;

procedure TFMain.MenuItem1Click(Sender: TObject);
begin
 bEditClassClick(nil);
end;

procedure TFMain.ppchangeSClick(Sender: TObject);
begin
  changeSub;
end;

procedure TFMain.ppchangeFClick(Sender: TObject);
begin
  changeFor;
end;

procedure TFMain.ppChangeOClick(Sender: TObject);
begin
  changeOwner;
end;

procedure TFMain.ppchangeClassClick(Sender: TObject);
begin
  changeCColor;
end;

procedure TFMain.N21Click(Sender: TObject);
begin
  attachLec(false);
end;

procedure TFMain.N22Click(Sender: TObject);
begin
  attachGro(false);
end;

procedure TFMain.N23Click(Sender: TObject);
begin
  attachRes(false);
end;

procedure TFMain.cmdattachLecClick(Sender: TObject);
begin
  inherited;
  attachLec(true);
end;

procedure TFMain.N19Click(Sender: TObject);
begin
  inherited;
  attachGro(true);
end;

procedure TFMain.N110Click(Sender: TObject);
begin
  attachRes(true);
end;

procedure TFMain.Wszystkich1Click(Sender: TObject);
begin
  deleteLecFromSelection(true);
end;

procedure TFMain.Wybranego1Click(Sender: TObject);
begin
  deleteLecFromSelection(false);
end;

procedure TFMain.Wszystkie1Click(Sender: TObject);
begin
  deleteGroFromSelection(true);
end;

procedure TFMain.Wybran1Click(Sender: TObject);
begin
  deleteGroFromSelection(false);
end;

procedure TFMain.Wszystkir1Click(Sender: TObject);
begin
  deleteResFromSelection(true);
end;

procedure TFMain.Wybrany1Click(Sender: TObject);
begin
  deleteResFromSelection(false);
end;

procedure TFMain.ppminusSClick(Sender: TObject);
begin
  deleteSubFromSelection;
end;

procedure tfmain.showAvailableTerms;
begin
  // 2026-11: tryb "Gdzie mogê przenieœæ zajêcia?" - jak wciœniêcie przycisku bSeeAvailable (tak¿e z okna narzêdzi FToolWindow);
  // pola wyk³adowcy, grupy, zasobu i "poka¿ wolne terminy" pozostaj¹ bez zmian
  seeAvailOn := false;   // klikniêcie w³¹cza tryb (i zbiera zasoby z zaznaczonych zajêæ)
  bSeeAvailableClick(bSeeAvailable);
end;

procedure TFMain.Kopiowaniegrupowe1Click(Sender: TObject);
begin
  if FCopyClasses = nil then Application.CreateForm(TFCopyClasses, FCopyClasses);
  if FCopyClasses.showModal = mrOK then deepRefreshDelayed;
end;

procedure TFMain.mmpurgeClick(Sender: TObject);
begin
 if FPurgeData = nil then Application.CreateForm(TFPurgeData, FPurgeData);
 fpurgedata.Pages.ActivePage := fpurgedata.main;
 if fpurgedata.showmodal = mrOK then deepRefreshDelayed;
end;

procedure TFMain.Atrybuty1Click(Sender: TObject);
begin
  FLEX_COL_USAGEShowModalAsBrowser;
end;

procedure TFMain.LegendMouseMove(Sender: TObject; Shift: TShiftState; X,
  Y: Integer);
begin
  inherited;
  setActiveShape(7);
end;

// withSyncWeeks: synchronizacja tygodni - tak¿e ten sam termin w pozosta³ych widocznych tygodniach
procedure TFMain.set_tmp_selected_dates(const withSyncWeeks : boolean);
Var xp, yp  : Integer;
    TS      : TTimeStamp;
    Zajecia : Integer;
    sqlText : string;
    syncDays : TDayList;
    d        : Integer;
    cellDays, cellHours : array of Integer;
    n, i, minDay : Integer;
    cellText : string;
    function getSelectedAreaDesc : string;
    begin
      with grid do
        result := inttoStr(Selection.Left)+'-'+inttoStr(Selection.Right)+':'+inttoStr(Selection.Top)+'-'+inttoStr(Selection.Bottom)
                  + iif(withSyncWeeks, '+S', '');
    end;
    procedure addCell(day, hour : Integer);
    begin
      if n > High(cellDays) then begin
        SetLength(cellDays, 2 * n + 64);
        SetLength(cellHours, 2 * n + 64);
      end;
      cellDays[n]  := day;
      cellHours[n] := hour;
      inc(n);
    end;
begin
    syncDays := nil;
    if currSelectedArea = getSelectedAreaDesc then exit;

    // 2026-12: the selected cells (and the days of the synchronized weeks)
    n := 0;
    With grid Do
    For xp:=Selection.Left To Selection.Right Do
     For yp:=Selection.Top To Selection.Bottom Do
      If convertGrid.ColRowToDate(AObjectId, TS,Zajecia,xp,yp)=ConvClass Then begin
        addCell(TS.Date, Zajecia);
        if withSyncWeeks then begin
          syncDays := weekSyncDays(TS.Date, Zajecia);
          for d := 0 to High(syncDays) do addCell(syncDays[d], Zajecia);
        end;
      end;

    // 2026-12: was one INSERT per cell in the block - for a selection of a semester (thousands of cells) Oracle compiled
    // a huge block every time (the text differs for every selection): ~5 s. Now a small block, the cells packed in
    // a text "DDDDHH" (days from the first selected day, hour), unpacked by the database: ~0.1 s. The same rows.
    minDay := DateTimeToTimeStamp(Date).Date;
    for i := 0 to n - 1 do
      if (i = 0) or (cellDays[i] < minDay) then minDay := cellDays[i];

    sqlText :=
     'declare' + cr +
     '  base date default ' + uutilityParent.DateTimeToOracle(TimeStampToDateTime(dayToTimeStamp(minDay))) + ';' + cr +
     '  procedure ins(p varchar2) is' + cr +
     '  begin' + cr +
     '    for i in 0 .. length(p) / 6 - 1 loop' + cr +
     '      insert into tmp_selected_dates (day,hour) values (base + to_number(substr(p, i*6+1, 4)), to_number(substr(p, i*6+5, 2)));' + cr +
     '    end loop;' + cr +
     '  end;' + cr +
     'begin ' + cr +
     '  delete from tmp_selected_dates where sessionid = userenv(''SESSIONID'') or created < sysdate - 7; '  + cr;
    cellText := '';
    for i := 0 to n - 1 do begin
      cellText := cellText + FormatFloat('0000', cellDays[i] - minDay) + FormatFloat('00', cellHours[i]);
      if (Length(cellText) >= 6000) or (i = n - 1) then begin  // a literal of PL/SQL - max 32767 characters
        sqlText := sqlText + '  ins(''' + cellText + ''');' + cr;
        cellText := '';
      end;
    end;
    sqlText := sqlText +  '  select count(1) into planner_utils.classes_selected_count from tmp_selected_dates where sessionid = userenv(''SESSIONID'');' + cr;
    sqlText := sqlText +  'end;';
    //SError( sqlText );
    Dmodule.QWork.ParamCheck := false; // no parameters of the program in the block (DModule.SQL sets it back)
    dmodule.SQL( sqlText );
    currSelectedArea := getSelectedAreaDesc;
end;


procedure TFMain.GridKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  HighLightGrid;
  refreshLegendDelayed; //2026-11: was refreshLegend - with Shift+arrows it ran after every keystroke and the application hung
  autoExpandSelection;
end;

procedure TFMain.N100Zdecydowanienieplanujwtymterminie1Click(
  Sender: TObject);
begin
  setRatio(-300);
end;

procedure TFMain.N100Zdecydowanieplanujwtymterminie1Click(Sender: TObject);
begin
  setRatio(+750);
end;

procedure TFMain.N000Terminneutrealny1Click(Sender: TObject);
begin
  setRatio(0);
end;

procedure TFMain.N050Raczejnieplanujwtymterminie1Click(Sender: TObject);
begin
  setRatio(-500);
end;

procedure TFMain.N050Planujwtymterminie1Click(Sender: TObject);
begin
  setRatio(+500);
end;

procedure TFMain.Zdecydowanienieplanuj1Click(Sender: TObject);
begin
  setRatio(-999);
end;

procedure TFMain.Nieplanuj1Click(Sender: TObject);
begin
  setRatio(-750);
end;

procedure TFMain.Lepiejplanuj1Click(Sender: TObject);
begin
  setRatio(+300);
end;

procedure TFMain.Zdecydowanieplanuj1Click(Sender: TObject);
begin
  setRatio(+999);
end;

procedure TFMain.FavSelectedClick(
  Sender: TObject);
begin
  FavSelected.Checked := true;
  deepRefreshDelayed;
end;

procedure TFMain.FavOffClick(Sender: TObject);
begin
  FavOff.Checked := true;
  deepRefreshDelayed;
end;

procedure TFMain.FavAllClick(Sender: TObject);
begin
  inherited;
  FavAll.Checked := true;
  deepRefreshDelayed;
end;

function TFMain.getCurrentObjectId : integer;
 var res : integer;
begin
  res := -1;
  Case TabViewType.TabIndex Of
   0: res := strtoint(nvl(ExtractWord(1,ConLecturer.Text,[';']),'-1'));
   1: res := strtoint(nvl(ExtractWord(1,ConGroup.Text   ,[';']),'-1'));
   2: res := strtoint(nvl(ExtractWord(1,conResCat0.Text ,[';']),'-1'));
   3: res := strtoint(nvl(ExtractWord(1,CONResCat1.Text ,[';']),'-1'));
  end;
  result := res;
end;

function TFMain.getCurrentObjectType : string;
 var res : string;
begin
  res := '**none**';
  Case TabViewType.TabIndex Of
   0: res := 'lecturers';
   1: res := 'groups';
   2: res := 'rooms';
   3: res := 'rooms';
  end;
  result := res;
end;


procedure TFMain.Przej1Click(Sender: TObject);
begin
  inherited;
  webBrowser('https://www.plansoft.org');
end;

procedure TFMain.Sprawddostpneaktualizacje1Click(Sender: TObject);
begin
  inherited;
  webBrowser('https://www.plansoft.org');
end;

procedure TFMain.Wybierz1Click(Sender: TObject);
begin
  inherited;
  _selectL (true);
end;

procedure TFMain.Dodaj1Click(Sender: TObject);
begin
  _selectL (false);
end;

procedure TFMain.MenuItem5Click(Sender: TObject);
begin
  _selectG (true);
end;

procedure TFMain.MenuItem6Click(Sender: TObject);
begin
  _selectG (false);
end;

procedure TFMain.MenuItem7Click(Sender: TObject);
begin
  _selectR (true);
end;

procedure TFMain.MenuItem8Click(Sender: TObject);
begin
  _selectR (false);
end;


procedure TFMain.conResCat1Change(Sender: TObject);
begin
  embedRorButtons; // "Rotuj" tylko przy kilku obiektach w polu
  BusyClassesCache.ClearCache;
  If CanShow Then Begin
   conResCat1_value.Text:= FChange(conResCat1.text, sql_ResCat1DESC);
   ClassByResCat1Caches.reset(StringToInt(conPeriod.Text), bool_NOTreloadFromDatbase);
   BuildCalendar('R');
   if TabViewType.TabIndex = 3 then refreshPanels; // 2026-12: the object of the active tab changed (double click / Rotuj / list organizer / choice) - Podsumowanie godzin must follow it (BuildCalendar suppresses its requery, as for a tab switch)
  End;
  ShowAllAnyResCat1.Visible := ShowFreeTermsResCat1.Checked;
end;

procedure TFMain.conResCat1_valueDblClick(Sender: TObject);
begin
 conResCat1.Text := LROR(conResCat1.Text,';');
end;

procedure TFMain.conResCat1_valueEnter(Sender: TObject);
begin
  // fokus w kontrolce wewn¹trz pola (poka¿ wolne terminy, przyciski) - bez prze³¹czania widoku: prze³¹czenie
  // przebudowuje siatkê, a kontrolka odœwie¿a j¹ sama (siatka rysowa³a siê dwa razy)
  if ActiveControl <> Sender then exit;
  TabViewType.TabIndex := 3;
end;

procedure TFMain.conResCat1_valueExit(Sender: TObject);
begin
 ValidResCat1Click(nil);
end;

procedure TFMain.ValidResCat1Click(Sender: TObject);
Var Values, IDs : String;
begin
 Values := CONResCat1_value.Text;
 ValidValues('ROOMS',Values,sql_ResCat1NAME,IDs);
 CONResCat1_value.Text := Values;
 CONResCat1.Text := IDs;
end;

procedure TFMain.conResCat1_valueKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = 38 Then ActiveControl := conResCat0_value;
end;

procedure TFMain.MenuItem9Click(Sender: TObject);
begin
  _selectResCat1 (true);
end;

procedure TFMain.MenuItem10Click(Sender: TObject);
begin
  _selectResCat1 ( false );
end;

procedure TFMain.rorResCat1Click(Sender: TObject);
begin
  TabViewType.TabIndex := 3;
  CanShow := False;
  ValidResCat1Click(nil);
  CanShow := True;
  if FListOrganizer.showList('R2', Sender, CONResCat1.Text, CONResCat1_value.Text,';') = mrOK then
    CONResCat1.Text :=  replace(FListOrganizer.lbIds.Items.CommaText,',',';');
 // CONResCat1.Text := LROR(CONResCat1.Text,';')
end;

procedure TFMain.onpResCatId0Change;
begin
 if dmodule.pResCatId0 <> '' then begin
   dmodule.pResCatName0 := dmodule.SingleValue('select name from resource_categories where id ='+dmodule.pResCatId0);
   BRescat0.Caption := dmodule.pResCatName0;
 end;
end;

procedure TFMain.onpResCatId1Change;
begin
 if dmodule.pResCatId1 <> '' then begin
   dmodule.pResCatName1 := dmodule.SingleValue('select name from resource_categories where id ='+dmodule.pResCatId1);
   BRescat1.Caption := dmodule.pResCatName1;
 end;
end;


procedure SetTextAngle( F:Tfont; angle: Word);
var
  LogRec: TLOGFONT;
begin
  GetObject(f.Handle,SizeOf(LogRec),Addr(LogRec));
  LogRec.lfEscapement := angle;
  f.Handle := CreateFontIndirect(LogRec);
end;


procedure TFMain.BRescat1Click(Sender: TObject);
Var ID : ShortString;
begin
  ID := dmodule.pResCatId1;
  setSystemParam('ResCatSettings:'+dmodule.pResCatId1+':'+dm.UserName, conResCat1.Text);
  If AutoCreate.RESOURCE_CATEGORIESShowModalAsSelect(ID) = mrOK Then begin
    dmodule.pResCatId1 := ID;
    onpResCatId1Change;
  end;
  conResCat1.Text := getSystemParam('ResCatSettings:'+dmodule.pResCatId1+':'+dm.UserName);
end;

procedure TFMain.BRescat0Click(Sender: TObject);
Var ID : ShortString;
begin
  if callExternalURL('externalURL_ROM')
  //sinfe  ExternalURL has been defined, skip default button action
  then exit;

  ID := dmodule.pResCatId0;
  setSystemParam('ResCatSettings:'+dmodule.pResCatId0+':'+dm.UserName, conResCat0.Text);
  If AutoCreate.RESOURCE_CATEGORIESShowModalAsSelect(ID) = mrOK Then begin
    dmodule.pResCatId0 := ID;
    onpResCatId0Change;
  end;
  conResCat0.Text := getSystemParam('ResCatSettings:'+dmodule.pResCatId0+':'+dm.UserName);
end;

procedure TFMain.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  inherited;
  ftoolwindow.Hide;
  fcellLayout.Hide;
  if silentMode then begin
    canClose := true;
    exit;
  end;
  self.AlphaBlend := true;
  self.AlphaBlendValue := 200;
    If Question('Zakoñczyæ dzia³anie Aplikacji?') = ID_NO Then begin
      CanClose := False;
      self.AlphaBlendValue := 255;
    end;

    wlog('Closing');
    //CanClose and form was actually open
    if (CanClose) and (userLogged) then begin
      setSystemParam('SwitchMenu.Down', BoolToStr(SwitchMenu.Down));
      setSystemParam('Legend.Down', BoolToStr(Legend.Down));
      setSystemParam('BFullScreen.down', BoolToStr(BFullScreen.down));
    end;

end;

procedure TFMain.FormClose(Sender: TObject; var Action: TCloseAction);
begin
try
  //do not save data, just exit
  if emergencyExit then exit;

  //2026-11: TreeMode is restored at the next start (RefreshAfterOnShowTimer)
  if userLogged then setSystemParam('TreeMode.Text', TreeMode.Text);
  //save user from long queries
  if TreeMode.ItemIndex > 2 then TreeMode.ItemIndex := 0;

  inherited;

  if DModule.ADOConnection.Connected then
    DModule.dbSetSystemParam(upperCase(username)+'.ACTIVEPULPIT',  IntToStr(activePulpit) );

  SavePulpit;

 if assigned(flegend) then
   if flegend.Visible then FLegend.saveFormSettings;
 FLegend.SaveTimeTableNotes;

 logSession('LOGOFF');
 DModule.CloseDBConnection(true);
 FcellLayout.Close;
 Stop;
except
 //error? closing the dbconnection try closing again
 on e:exception do begin
   emergencyExit :=true
 end;
end;

end;

procedure TFMain.gridFontApply(Sender: TObject; Wnd: HWND);
begin
 refreshGrid;
end;

procedure TFMain.Image1Click(Sender: TObject);
begin
 FcellLayout.ForceCellHeight.Checked := not FcellLayout.ForceCellHeight.Checked;
end;

procedure TFMain.GridMouseWheelDown(Sender: TObject; Shift: TShiftState;
  MousePos: TPoint; var Handled: Boolean);
begin
 //if ssCtrl in Shift then zoomOutClick(self) else inherited;
end;

procedure TFMain.GridMouseWheelUp(Sender: TObject; Shift: TShiftState;
  MousePos: TPoint; var Handled: Boolean);
begin
 //if ssCtrl in Shift then zoomInClick(self) else inherited;
end;

procedure TFMain.pRightDockPanelUnDock(Sender: TObject; Client: TControl;
  NewTarget: TWinControl; var Allow: Boolean);
begin
  (Sender as TPanel).Width := 1;
  fLegend.Status.show;
  fLegend.bClose.show;
  dockingPanel := C_FLOATING;
  setSystemParam('FLegend.dockingPanel', intToStr(dockingPanel) );
end;

procedure TFMain.pRightDockPanelDockDrop(Sender: TObject;
  Source: TDragDockObject; X, Y: Integer);
begin
  (Sender as TPanel).Width := flegend.UndockWidth;
  fLegend.Status.hide;
  fLegend.bClose.Hide;
  dockingPanel := (Sender as TPanel).tag;
  setSystemParam('FLegend.dockingPanel', intToStr(dockingPanel) );
end;

procedure TFMain.pRightDockPanelResize(Sender: TObject);
begin
  //do not save width when panel is hidden
  if (Sender as TPanel).Width > 10 then begin
    setSystemParam('FLegend.Width' ,intToStr (  (Sender as TPanel).Width  ) );
    flegend.UndockWidth := (Sender as TPanel).Width;
  end;
end;

procedure TFMain.Kombinacjezasobw1Click(Sender: TObject);
begin
  //2026-11: Plan2 (SPL_ITEMS) when switched on in Plik | Ustawienia programu
  if FProgramSettings.Plan2Enabled.Checked then begin
    SPL_ITEMSShowModalAsBrowser;
    exit;
  end;
  TT_COMBINATIONSShowModalAsBrowser;
  //FTTCombinations.showModal;
end;

procedure TFMain.Dozwolonekombinacjetypwzasobw1Click(Sender: TObject);
begin
 TT_RESCAT_COMBINATIONSShowModalAsBrowser;
end;

procedure TFMain.setupFillButton;
Var code : string;
begin
  FcellLayout.selectFill.Visible := true;
  code := getCode(FcellLayout.CellColor);
  if code = 'L'          then begin
     FillAddIfEmpty.Visible := true;
     FillAdd.Visible := true;
     FillDelete.Visible := true;
     FillAddIfEmpty.OnClick:=cmdAttachLecClick;
     FillAdd.OnClick :=N21Click;
     FillDelete.OnClick:=Wszystkich1Click;
  end
  else
  if code = 'G'          then  begin
     FillAddIfEmpty.Visible := true;
     FillAdd.Visible := true;
     FillDelete.Visible := true;
     FillAddIfEmpty.OnClick:=N19Click;
     FillAdd.OnClick :=N22Click;
     FillDelete.OnClick:=Wszystkie1Click;
  end
  else
  if code = 'S'          then  begin
     FillAddIfEmpty.Visible := false;
     FillAdd.Visible := true;
     FillDelete.Visible := true;
     FillAddIfEmpty.OnClick:=nil;
     FillAdd.OnClick :=ppchangeSClick;
     FillDelete.OnClick:=ppminusSClick;
  end
  else
  if code = 'F'          then  begin
     FillAddIfEmpty.Visible := false;
     FillAdd.Visible := true;
     FillDelete.Visible := false;
     FillAddIfEmpty.OnClick:=nil;
     FillAdd.OnClick :=ppchangeFClick;
     FillDelete.OnClick:=nil;
  end
  else
  if code = 'OWNER'      then  begin
     FillAddIfEmpty.Visible := false;
     FillAdd.Visible := true;
     FillDelete.Visible := false;
     FillAddIfEmpty.OnClick:=nil;
     FillAdd.OnClick :=ppChangeOClick;
     FillDelete.OnClick:=nil;
  end
  else
  if code = 'CREATED_BY' then  begin
    FcellLayout.selectFill.Visible := false;
  end
  else
  if code = 'CLASS'      then  begin
     FillAddIfEmpty.Visible := false;
     FillAdd.Visible := true;
     FillDelete.Visible := false;
     FillAddIfEmpty.OnClick:=nil;
     FillAdd.OnClick :=ppchangeClassClick;
     FillDelete.OnClick:=nil;
  end
  else
  if code = 'DESC1'      then  begin
     FillAddIfEmpty.Visible := false;
     FillAdd.Visible := true;
     FillDelete.Visible := true;
     FillAddIfEmpty.OnClick:=nil;
     FillAdd.OnClick :=Cdesc1Click;
     FillDelete.OnClick:=Ddesc1Click;
  end
  else
  if code = 'DESC2'      then  begin
     FillAddIfEmpty.Visible := false;
     FillAdd.Visible := true;
     FillDelete.Visible := true;
     FillAddIfEmpty.OnClick:=nil;
     FillAdd.OnClick :=Cdesc2Click;
     FillDelete.OnClick:=Ddesc2Click;
  end
  else
  if code = 'DESC3'      then  begin
     FillAddIfEmpty.Visible := false;
     FillAdd.Visible := true;
     FillDelete.Visible := true;
     FillAddIfEmpty.OnClick:=nil;
     FillAdd.OnClick :=Cdesc3Click;
     FillDelete.OnClick:=Ddesc3Click;
  end
  else
  if code = 'DESC4'      then  begin
     FillAddIfEmpty.Visible := false;
     FillAdd.Visible := true;
     FillDelete.Visible := true;
     FillAddIfEmpty.OnClick:=nil;
     FillAdd.OnClick :=Cdesc4Click;
     FillDelete.OnClick:=Ddesc4Click;
  end
  else
  if code = 'NONE'       then  begin
     FcellLayout.selectFill.Visible := false;
  end
  else
  if code = 'ALL_RES'    then  begin
     FillAddIfEmpty.Visible := true;
     FillAdd.Visible := true;
     FillDelete.Visible := true;
     FillAddIfEmpty.OnClick:=N110Click;
     FillAdd.OnClick :=N23Click;
     FillDelete.OnClick:=Wszystkir1Click;
  end
  else
  if code = '1'    then  begin
     FillAddIfEmpty.Visible := true;
     FillAdd.Visible := true;
     FillDelete.Visible := true;
     FillAddIfEmpty.OnClick:=N110Click;
     FillAdd.OnClick :=N23Click;
     FillDelete.OnClick:=Wszystkir1Click;
  end
  else  begin
     FcellLayout.selectFill.Visible := false;
  end;


end;


procedure TFMain.ColoringChange(Sender: TObject);
begin
  setupFillButton;

  If CanShow Then Begin
   RefreshGrid;
  End;
end;

procedure TFMain.RunMassImport(whatObject : Integer; const closeAfterImport : boolean = false);
begin
  if isIntegrated then begin
    SError('Poniewa¿ uruchomiono funkcje Zasilanie danymi innego systemu, ta funkcja nie jest dostêpna');
    exit;
  end;

  if FMassImport = nil then Application.CreateForm(TFMassImport, FMassImport);

  FMassImport.importType.ItemIndex := whatObject;

  if whatObject =-1 then
    FMassImport.PC.ActivePageIndex := 0
  else
    FMassImport.PC.ActivePageIndex := 1;

  FMassImport.closeAfterImport := closeAfterImport;
  try
    FMassImport.ShowModal;
  finally
    FMassImport.closeAfterImport := false;
  end;
end;


procedure TFMain.massImportClick(Sender: TObject);
begin
 RunMassImport(-1);
end;

// plik w formacie importu "U³o¿ony rozk³ad zajêæ"
procedure TFMain.exportTimetableClick(Sender: TObject);
begin
 dmodule.CommitTrans;
 FExportTimetable := TFExportTimetable.Create(Application);
 try
   FExportTimetable.currentPeriod.Text := conPeriod.Text;
   FExportTimetable.ShowModal;
 finally
   FreeAndNil(FExportTimetable);
 end;
end;

// Edycja | Kopiuj rozk³ad zajêæ: wybór metody (Excel albo formularz kopiowania rozk³adu)
procedure TFMain.mmCopyTimetableClick(Sender: TObject);
begin
 FCopyMethod := TFCopyMethod.Create(Application);
 try
   FCopyMethod.ShowModal;
 finally
   FreeAndNil(FCopyMethod);
 end;
end;

procedure TFMain.Rejestracaus1Click(Sender: TObject);
begin
  if FAbolitionTime = nil then Application.CreateForm(TFAbolitionTime, FAbolitionTime);
  FAbolitionTime.Showmodal;
end;

procedure TFMain.BCopyClick(Sender: TObject);
begin
  uutilityParent.copyToClipBoard(
   fprogramsettings.profileObjectNameLs.Text+':' + ConLecturer_value.Text + cr +
   fprogramsettings.profileObjectNameGs.Text+':' + ConGroup_value.Text + cr +
   dmodule.pResCatName0 + conResCat0_value.Text + cr +
   dmodule.pResCatName1 + conResCat1_value.Text + cr +
   fprogramsettings.profileObjectNameC1.Text+':'  + ConSubject_value.Text + cr +
   fprogramsettings.profileObjectNameC2.Text+':'+ ConForm_value.Text + cr +
   FProgramSettings.getClassDescPlural(1)+':' + ''+ cr +
   FProgramSettings.getClassDescPlural(2)+':' + ''+ cr +
   FProgramSettings.getClassDescPlural(3)+':' + ''+ cr +
   FProgramSettings.getClassDescPlural(4)+':' + ''
  );

  With FDetails Do Begin
   CanPaste            := True;
   Clipboard_L1        := ConLecturer.Text;
   Clipboard_G1        := ConGroup.Text;
   Clipboard_ResCat0_1 := conResCat0.Text;
   Clipboard_ResCat1_1 := conResCat1.Text;
   Clipboard_S1        := ConSubject.Text;
   Clipboard_F1        := ConForm.Text;
   Clipboard_Fill1     := '100';
   Clipboard_Colour1   := 0;
   Clipboard_Colour2   := 0;
   Clipboard_L2        := ConLecturer.Text;
   Clipboard_G2        := ConGroup.Text;
   Clipboard_ResCat0_2 := conResCat0.Text;
   Clipboard_ResCat1_2 := conResCat1.Text;
   Clipboard_F2        := ConForm.Text;
   Clipboard_Desc1     := '';
   Clipboard_Desc2     := '';
   Clipboard_Desc3     := '';
   Clipboard_Desc4     := '';
  End;
end;

procedure TFMain.BPasteClick(Sender: TObject);
begin
  With FDetails Do Begin
   If Not CanPaste Then SError('Brak danych do wklejenia')
   Else Begin
    //Do not use getChildsAndParents here
    ConLecturer.Text := Clipboard_L1;
    ConGroup.Text    := Clipboard_G1;
    conResCat0.Text  := Clipboard_ResCat0_1;
    conResCat1.Text  := Clipboard_ResCat1_1;
    ConSubject.Text  := Clipboard_S1;
    ConForm.Text     := Clipboard_F1;
    //FILL1.ItemIndex := (StrToInt(Clipboard_Fill1) div 10)-1;
    //L2.Text := Clipboard_L2;
    //G2.Text := Clipboard_G2;
    //R2.Text := Clipboard_R2;
    //F2.Text := Clipboard_F2;
   End;
  End;
end;

procedure TFMain.BCellResetClick(Sender: TObject);
begin
  gridFont.Font.Name := 'Arial';
  gridFont.Font.Size := 8;
  FcellLayout.ForceCellWidth.Checked := false;
  FcellLayout.ForceCellHeight.Checked := false;
  refreshGrid;
end;

procedure TFMain.BCellFontClick(Sender: TObject);
begin
  if gridFont.Execute then refreshGrid;
end;

procedure TFMain.Osobyfizyczneiprawne1Click(Sender: TObject);
begin
  FIN_PARTIESShowModalAsBrowser('');
end;

procedure TFMain.Partiedokumentw1Click(Sender: TObject);
begin
  FIN_BATCHESShowModalAsBrowser;
end;

procedure TFMain.Fakturyrachunkip1Click(Sender: TObject);
begin
  FIN_DOCSShowModalAsBrowser('','','');
end;

procedure TFMain.Liniedokumentw1Click(Sender: TObject);
begin
  FIN_LINESShowModalAsBrowser('');
end;

procedure TFMain.Konfiguracja1Click(Sender: TObject);
begin
  FIN_LOOKUP_VALUESShowModalAsBrowser;
end;

procedure TFMain.EksportujdoGoogleKalendarz1Click(Sender: TObject);
begin
  GenerateWWW(1);
end;

procedure TFMain.Siatkagodzinowa1Click(Sender: TObject);
begin
  GRIDSShowModalAsBrowser;
  deepRefreshDelayed;
end;


procedure TFMain.BitBtnPERClick(Sender: TObject);
Var KeyValue : ShortString;
begin
  inherited;
  KeyValue := conPeriod.Text;
  If PERIODSShowModalAsSelect(KeyValue) = mrOK Then Begin
   conPeriod.Text := KeyValue;
   conPeriodChange(conPeriod);
   deepRefreshDelayed;
  End else
    if not isBlank (conPeriod.Text) then setPeriod; //nawet jesli nie zmieniono okresu, to mogly zostac zmienione parametry okresu ( np. liczba godzin ). dlatego odswiezam uklad
  applyPeriodRole;
end;

// domyœlna autoryzacja wybranego okresu (PERIODS.ROL_ID)
procedure TFMain.applyPeriodRole;
Var roleId : shortString;
begin
   if not isBlank (conPeriod.Text) then
   With DModule Do Begin
    Dmodule.SingleValue('SELECT ROL_ID FROM PERIODS WHERE ID='+conPeriod.Text);
    roleId := QWork.Fields[0].AsString;
    if not isBlank(roleId) then begin
     roleId := DModule.SingleValue('SELECT ROL_ID FROM ROL_PLA WHERE PLA_ID = '+UserID+' AND ROL_ID = ' +roleId);
     if isBlank(roleID) then SError('Brak uprawnieñ do korzystania z domyœlnej autoryzacji, przydzielonej do wybranego okresu.')
                        else conRole.Text := roleID;
    end;
   end;
end;

procedure TFMain.BitBtnROLEClick(Sender: TObject);
Var KeyValue : ShortString;
begin
  KeyValue := conRole.Text;
  //If FORMSShowModalAsSelect(KeyValue) = mrOK Then F1.Text := KeyValue;
  If LookupWindow(false, DModule.ADOConnection, 'PLANNERS','','NAME','NAZWA','NAME','(TYPE=''ROLE'' AND ID IN (SELECT ROL_ID FROM ROL_PLA WHERE PLA_ID = '+UserID+'))','',KeyValue) = mrOK Then begin
    conRole.Text := KeyValue;
    setPeriod;
  end;
end;

procedure TFMain.BitBtnSUBClick(Sender: TObject);
Var KeyValue : ShortString;
begin
  inherited;
  KeyValue := ConSubject.Text;
  If SUBJECTSShowModalAsSelect(KeyValue,'') = mrOK Then Begin
   ConSubject.Text := KeyValue;
  End;
end;

procedure TFMain.BitBtnFORMClick(Sender: TObject);
Var KeyValue : ShortString;
begin
  KeyValue := ConForm.Text;
  If FORMSShowModalAsSelect(KeyValue,'') = mrOK Then ConForm.Text := KeyValue;
  //If LookupWindow(DModule.Database, 'FORMS','','NAME','NAZWA','NAME','0=0','',KeyValue) = mrOK Then ConForm.Text := KeyValue;
  // w polu where jest 0=0 (a nie np. (KIND<>''R'' OR KIND IS NULL))
end;

procedure TFMain.BClearSxClick(Sender: TObject);
begin
  inherited;
  ConSubject.Text := '';
end;

procedure TFMain.BClearFClick(Sender: TObject);
begin
  inherited;
  ConForm.Text := '';
end;

procedure TFMain.BitBtnCLEARROLEClick(Sender: TObject);
begin
  conRole.Text := '';
  conRoleChange(nil);
  roleClearSync;
  setUserOrRoleId;
end;

//2026-11: Plan2 - BSelectComb: lecturer, group, subject, form of the classes from the selected study plan items
procedure TFMain.plan2SelectComb;
var ids, lecId, groId : string;
    bf1, bs1, bl1, bg1 : boolean;
  function addValue(values: String; value : string) : string;
  begin
    result := values;
    if (value <> '') and not ExistsValue(values, [';'], value) then result := Merge(values, value, ';');
  end;
begin
  lecId := ''; groId := '';
  if TabViewType.TabIndex = 0 then lecId := ExtractWord(1, ConLecturer.Text, [';']);
  if TabViewType.TabIndex = 1 then groId := ExtractWord(1, ConGroup.Text, [';']);
  if SPL_ITEMSShowModalAsMultiSelect(ids, conPeriod.Text, lecId, groId) <> mrOK then exit;
  if ids = '' then exit;

  CanShow := false;
  bf1 := true; bs1 := true; bl1 := true; bg1 := true;
  with dmodule do begin
    opensql('select lec_id, gro_id, sub_id, for_id from spl_items where id in ('+ids+') order by id');
    qwork.First;
    while not qwork.Eof do begin
      if bf1 then begin conform.Text    := ''; bf1 := false; end; conform.Text    := addValue(conform.Text   , qwork.fieldbyname('for_id').AsString);
      if bs1 then begin consubject.Text := ''; bs1 := false; end; consubject.Text := addValue(consubject.Text, qwork.fieldbyname('sub_id').AsString);
      if bg1 then begin congroup.Text   := ''; bg1 := false; end; congroup.Text   := addValue(congroup.Text  , qwork.fieldbyname('gro_id').AsString);
      //the lecturer is optional - kept when no item has it
      if qwork.fieldbyname('lec_id').AsString <> '' then begin
        if bl1 then begin conlecturer.Text := ''; bl1 := false; end;
        conlecturer.Text := addValue(conlecturer.Text, qwork.fieldbyname('lec_id').AsString);
      end;
      qwork.Next;
    end;
  end;

  if wordCount(conform.Text, [';'])>1 then conform.Text := '';
  if wordCount(consubject.Text, [';'])>1 then consubject.Text := '';

  CanShow := true;
  canBuildCalendar := false;
  ConLecturerChange(conlecturer);
  ConGroupChange   (congroup);
  consubjectChange (consubject);
  conformChange    (conform);
  canBuildCalendar := true;
  deepRefreshDelayed;
end;

procedure TFMain.BSelectCombClick(Sender: TObject);
Var KeyValues  : String;
    KeyValue   : shortString;
    rescat_id : Integer;
    res_id    : String;
    //
    bf1             : boolean;
    bs1             : boolean;
    bl1             : boolean;
    bg1             : boolean;
    brescat0_1      : boolean;
    brescat1_1      : boolean;
    //
    t : integer;
    //
    function addValue(values: String; value : string) : string;
    begin
     result := values;
     If not ExistsValue(values, [';'], value) then begin
       result := Merge(values, value, ';');
     end;
    end;
begin
  if FProgramSettings.Plan2Enabled.Checked then begin plan2SelectComb; exit; end; //2026-11: Plan2
  KeyValues := '';
  If TT_COMBINATIONSShowModalAsMultiSelect(KeyValues) = mrOK Then begin

   CanShow := false;

	 bf1            := true;
	 bs1            := true;
	 bl1            := true;
	 bg1            := true;
	 brescat0_1     := true;
	 brescat1_1     := true;

   for t := 1 to wordCount(KeyValues, [',']) do begin
     KeyValue := extractWord(t,KeyValues, [',']);
	   with dmodule do begin
		 opensql(
		  'select id, res_id, tt_planner.get_rescat_id(res_id) rescat_id from tt_resource_lists where tt_comb_id = '+ KeyValue +cr+
		  'order by 1');
		 qwork.First;

		 while not qwork.Eof do begin
		   rescat_id := qwork.fieldbyname('rescat_id').AsInteger;
		   res_id    := qwork.fieldbyname('res_id').AsString;

		   case rescat_id of
			 g_form      : begin if bf1 then begin conform.Text     := ''; bf1 := false; end; conform.Text     := addValue(conform.Text    , res_id); end;
			 g_subject   : begin if bs1 then begin consubject.Text  := ''; bs1 := false; end; consubject.Text  := addValue(consubject.Text , res_id); end;
			 g_lecturer  : begin if bl1 then begin conlecturer.Text := ''; bl1 := false; end; conlecturer.Text := addValue(conlecturer.Text, res_id); end;
			 g_group     : begin if bg1 then begin congroup.Text    := ''; bg1 := false; end; congroup.Text    := addValue(congroup.Text   , res_id); end;
			 //not valid in this context
			 //g_planner   : conpla.Text := merge(conpla.Text, res_id, ';');
			 //g_period    : conper.Text := merge(conper.Text, res_id, ';');
			 //g_date_hour : forAll.Checked := true
			 else
			   if rescat_id = strToInt(dmodule.pResCatId0) then begin if brescat0_1 then begin conrescat0.Text := ''; brescat0_1 := false; end; conrescat0.Text := addValue(conrescat0.Text, res_id); end else
			   if rescat_id = strToInt(dmodule.pResCatId1) then begin if brescat1_1 then begin conrescat1.Text := ''; brescat1_1 := false; end; conrescat1.Text := addValue(conrescat1.Text, res_id); end;
		   end;
		   qwork.Next;
		 end;
	   end;
   end;

   if wordCount(conform.Text, [';'])>1 then conform.Text := '';
   if wordCount(consubject.Text, [';'])>1 then consubject.Text := '';

   CanShow := true;
   canBuildCalendar := false;
   ConLecturerChange(conlecturer);
   ConGroupChange   (congroup);
   conrescat0Change (conrescat0);
   conrescat1Change (conrescat1);
   consubjectChange (consubject);
   conformChange    (conform);
   canBuildCalendar := true;
   deepRefreshDelayed;
  end;
end;

procedure TFMain.Listazajchistoriazmian1Click(Sender: TObject);
begin
  // s¹ niezapisane zmiany (widoczny przycisk Cofnij): najpierw decyzja cofnij / zapisz, dopiero potem historia
  if BUndo.Visible then BUndoClick(BUndo);
  AutoCreate.CLASSES_HistoryShowModalAsBrowser('','','', '','','','',false, true);
end;

procedure TFMain.setHistoryEnabled;
begin
  try
   trackHistoryInstalled := true;
   logChanges := iif( dmodule.SingleValue('select log_changes from planners where name = user') = '+', true, false);
   if logChanges then dmodule.sql('begin planner_utils.enable_trial; end;')
                 else dmodule.sql('begin planner_utils.disable_trial; end;');
  except
    trackHistoryInstalled := false;
  end;
end;


procedure TFMain.Przedmiotyvswykladowcy1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'SvsL';
  FMatrix.ShowModal;
end;

procedure TFMain.Przedmiotyvsgrupy1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'SvsG';
  FMatrix.ShowModal;
end;

procedure TFMain.Przedmiotyvssale1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'SvsR';
  FMatrix.ShowModal;
end;

procedure TFMain.Wykladowcyvsgrupy1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'LvsG';
  FMatrix.ShowModal;
end;

procedure TFMain.Wykladowcyvssale1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'LvsR';
  FMatrix.ShowModal;
end;

procedure TFMain.Grupyvssale1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'LvsG';
  FMatrix.ShowModal;
end;

procedure TFMain.Kadyprzedmiotwoddzielnejtabeli1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'S';
  FMatrix.ShowModal;
end;

procedure TFMain.Jednatabeladlawszystkich1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'Sall';
  FMatrix.ShowModal;
end;

procedure TFMain.Kadywykadowcawoddzielnejtabeli1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'L';
  FMatrix.ShowModal;
end;

procedure TFMain.Jednatabeladlawszystkich2Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'Lall';
  FMatrix.ShowModal;
end;

procedure TFMain.Kadagrupawoddzielnejtabeli1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'G';
  FMatrix.ShowModal;
end;

procedure TFMain.v1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'Gall';
  FMatrix.ShowModal;
end;

procedure TFMain.Kadyzasbwoddzielnejtabeli1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'R';
  FMatrix.ShowModal;
end;

procedure TFMain.Jednatabeladlawszystkich3Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'Rall';
  FMatrix.ShowModal;
end;

procedure TFMain.Kadaformawoddzielnejtabeli1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'F';
  FMatrix.ShowModal;
end;

procedure TFMain.Jednatabeladlawszystkich4Click(Sender: TObject);
begin
  fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;
  fmatrix.defaultSchema := 'Fall';
  FMatrix.ShowModal;
end;

procedure TFMain.Innatabelaprzestawna1Click(Sender: TObject);
begin
  //fmatrix.Caption := 'Tabela przestawna: ' + treeview1.Selected.Text;

  if assigned(treeview1.Selected) then
      fmatrix.Caption := 'Tabela przestawna: ' + treeview1.Selected.Text
  else
      fmatrix.Caption := 'Tabela przestawna: ' + (sender as tmenuitem).Caption;

  if (fmatrix.Caption='Tabela przestawna: &Tabela przestawna') then fmatrix.Caption := 'Tabela przestawna';

  fmatrix.defaultSchema := 'CUSTOM';
  FMatrix.ShowModal;
end;

procedure TFMain.Wskanikiefektywnoci1Click(Sender: TObject);
begin
  FKPI := TFKPI.Create(Application);
  FKPI.ShowModal;
  FKPI.free;
  FKPI := nil;
end;

procedure TFMain.MenuItem2Click(Sender: TObject);
begin
  Listazajchistoriazmian1Click(nil);
end;

procedure TFMain.CONLECTURER_valueClick(Sender: TObject);
begin
  if (sender as tedit).Text='' then _selectL (false);
end;

procedure TFMain.CONGROUP_valueClick(Sender: TObject);
begin
  if (sender as tedit).Text='' then _selectG (false);
end;

procedure TFMain.conResCat0_valueClick(Sender: TObject);
begin
  if (sender as tedit).Text='' then _selectR (false);
end;

procedure TFMain.conResCat1_valueClick(Sender: TObject);
begin
  if (sender as tedit).Text='' then _selectResCat1 (false);
end;

procedure TFMain.CONSUBJECT_valueClick(Sender: TObject);
begin
  BitBtnSUBClick(nil);
end;

procedure TFMain.CONFORM_VALUEClick(Sender: TObject);
begin
  BitBtnFORMClick(nil);
end;

procedure TFMain.selectlClick(Sender: TObject);
begin
 _selectL (true);
end;

procedure TFMain.selectgClick(Sender: TObject);
begin
  _selectG (true);
end;

procedure TFMain.selectrClick(Sender: TObject);
begin
  _selectR (true);
end;

procedure TFMain.selectResCat1Click(Sender: TObject);
begin
  _selectResCat1 (true);
end;

procedure TFMain.CONPERIOD_VALUEClick(Sender: TObject);
begin
  BitBtnPERClick(nil);
end;

procedure TFMain.CONROLE_VALUEClick(Sender: TObject);
begin
  BitBtnROLEClick(nil);
end;

Procedure CopyMenuToTreeView( aMenu: TMenu; aTreeview: TTreeview);
  //--------------
  Procedure AddItems( anItem: TMenuItem; aParentNode: TTreenode );
  Var
    node: TTreenode;
    i: Integer;
    itemCaption: string;
  Begin
    For i:= 0 To anItem.Count -1 Do Begin
        if (anItem.Items[i].Enabled) and (anItem.Items[i].Visible) then begin
            itemCaption := StringReplace(anItem.Items[i].Caption, '&', '', []);
            if itemCaption = '-' then itemCaption := '_____';
            node:= aTreeview.Items.AddChild(
                 aParentNode,
                 itemCaption
               );
            node.ImageIndex := -1;
            AddItems( anItem.Items[i], node );
        end;
    End;
  End;
//--------------
Begin
  Assert( Assigned( aTreeview ), 'No treeview' );
  Try
    aTreeview.Items.Clear;
    If Assigned( aMenu ) Then
      AddItems( aMenu.Items, nil );
    aTreeview.FullExpand;
  Finally
    aTreeview.Selected := nil;
  End; { Finally }
End;

Procedure TFMain.addDBItemsItemsToTreeView(aTreeview: TTreeview; aFilter1, aFilter2, aFilter3 : string);
  Var
    node : TTreenode;
    nodeSEP: TTreenode;
    nodeMORE: TTreenode;
    nodeL: TTreenode;
    nodeG: TTreenode;
    nodeR: TTreenode;
    nodeS: TTreenode;
    nodeP: TTreenode;
    nodeTT: TTreenode;
    sqlString : string;
    nodeInfo : TNodeInfo;
    procedure addNodeSep;
    begin
      if nodeSEP=nil then
        nodeSEP:= aTreeview.Items.AddChild(nil, 'Baza danych');
    end;
    procedure addNodeL;
    begin
      if nodeL=nil then
        nodeL:= aTreeview.Items.AddChild(nil, fprogramsettings.profileObjectNameLs.Text);
    end;
    procedure addNodeG;
    begin
      if nodeG=nil then
          nodeG:= aTreeview.Items.AddChild(nil, fprogramsettings.profileObjectNameGs.Text);
    end;
    procedure addNodeR;
    begin
      if nodeR=nil then
          nodeR:= aTreeview.Items.AddChild(nil, 'Zasoby');
    end;
    procedure addNodeS;
    begin
      if nodeS=nil then
          nodeS:= aTreeview.Items.AddChild(nil, fprogramsettings.profileObjectNameC1s.Text);
    end;
    procedure addNodeP;
    begin
      if nodeP=nil then
          nodeP:= aTreeview.Items.AddChild(nil, fprogramsettings.profileObjectNamePeriods.Text);
    end;
    procedure addNodeTT;
    begin
      if nodeTT=nil then
          nodeTT:= aTreeview.Items.AddChild(nil, 'Rozk³ady zajêæ');
    end;
    function getNode(nodeType : string) : TTreenode;
    begin
        if nodeType='L' then begin addNodeL; result := nodeL; exit; end;
        if nodeType='G' then begin addNodeG; result := nodeG; exit; end;
        if nodeType='R' then begin addNodeR; result := nodeR; exit; end;
        if nodeType='S' then begin addNodeS; result := nodeS; exit; end;
        if nodeType='P' then begin addNodeP; result := nodeP; exit; end;
        if nodeType='TT' then begin addNodeTT; result := nodeTT; end;
    end;
    function getNodeImage(nodeType : string) : integer;
    begin
        if nodeType='L' then begin result := 15; exit; end;
        if nodeType='G' then begin result := 16; exit; end;
        if nodeType='R' then begin result := 18; exit; end;
        if nodeType='S' then begin result := 17; exit; end;
        if nodeType='P' then begin result := 20; exit; end;
        if nodeType='TT' then begin result := 24; end;
    end;
Begin
    aFilter1 := nvl( replacePolishChars(AnsiUppercase(aFilter1)), '--nosearch--');
    aFilter2 := nvl( replacePolishChars(AnsiUppercase(aFilter2)), '--nosearch--');
    aFilter3 := nvl( replacePolishChars(AnsiUppercase(aFilter3)), '--nosearch--');
    nodeL := nil;
    nodeG := nil;
    nodeR := nil;
    nodeS := nil;
    nodeP := nil;
    nodeTT := nil;
    nodeSEP:= nil;

    sqlString := fastQueryString.Lines.Text;
    sqlString := stringreplace(sqlString, '%A_PERMISSIONS_L', getWhereClause('LECTURERS','m'), []);
    sqlString := stringreplace(sqlString, '%A_PERMISSIONS_G', getWhereClause('GROUPS','m'), []);
    sqlString := stringreplace(sqlString, '%A_PERMISSIONS_R', getWhereClause('ROOMS','m'), []);
    sqlString := stringreplace(sqlString, '%A_PERMISSIONS_S', getWhereClause('SUBJECTS','m'), []);

    sqlString := stringreplace(sqlString, '%B_PERMISSIONS_L', getWhereClause('LECTURERS','m'), []);
    sqlString := stringreplace(sqlString, '%B_PERMISSIONS_G', getWhereClause('GROUPS','m'), []);
    sqlString := stringreplace(sqlString, '%B_PERMISSIONS_R', getWhereClause('ROOMS','m'), []);
    sqlString := stringreplace(sqlString, '%B_PERMISSIONS_S', getWhereClause('SUBJECTS','m'), []);

    sqlString := stringreplace(sqlString, '%C_PERMISSIONS_L', getWhereClause('LECTURERS','m'), []);
    sqlString := stringreplace(sqlString, '%C_PERMISSIONS_G', getWhereClause('GROUPS','m'), []);
    sqlString := stringreplace(sqlString, '%C_PERMISSIONS_R', getWhereClause('ROOMS','m'), []);
    sqlString := stringreplace(sqlString, '%C_PERMISSIONS_S', getWhereClause('SUBJECTS','m'), []);

    //"Kalendarze szczególne" removed - always disable this arm of the search query
    sqlString := stringreplace(sqlString, '%A_PERMISSIONS_C', '0=1', []);
    sqlString := stringreplace(sqlString, '%B_PERMISSIONS_C', '0=1', []);
    sqlString := stringreplace(sqlString, '%C_PERMISSIONS_C', '0=1', []);

    sqlString := stringreplace(sqlString, '%LIMIT', getSystemParam('FastQueryMaxRecords','1000'), []);
    dmodule.openSQL(fastQuery, sqlString ,
     'sa1='+ aFilter1+
     ';sa2='+ aFilter1+
     ';sa3='+ aFilter1+
     ';sa4='+ aFilter1+
     ';sa5='+ aFilter1+
     ';sa6='+ aFilter1+
     ';sb1='+ aFilter2+
     ';sb2='+ aFilter2+
     ';sb3='+ aFilter2+
     ';sb4='+ aFilter2+
     ';sb5='+ aFilter2+
     ';sb6='+ aFilter2+
     ';sc1='+ aFilter3+
     ';sc2='+ aFilter3+
     ';sc3='+ aFilter3+
     ';sc4='+ aFilter3+
     ';sc5='+ aFilter3+
     ';sc6='+ aFilter3
     );
    with fastQuery do begin
        first;
        while not fastQuery.Eof do begin
            addNodeSep;
            node:= aTreeview.Items.AddChild(
                getNode( fastQuery.FieldByName('type').AsString  )
              , fastQuery.FieldByName('Name').AsString
            );
            node.ImageIndex := getNodeImage( fastQuery.FieldByName('type').AsString );
            nodeInfo := TNodeInfo.Create;
            nodeInfo.Id := fastQuery.FieldByName('Id').AsString;
            node.Data := nodeInfo;
            next;
        end;
    end;

    sqlString := tt_notes.Lines.Text;
    sqlString := stringreplace(sqlString, '%PERMISSIONS_L', getWhereClause('LECTURERS','m'), []);
    sqlString := stringreplace(sqlString, '%PERMISSIONS_G', getWhereClause('GROUPS','m'), []);
    sqlString := stringreplace(sqlString, '%PERMISSIONS_R', getWhereClause('ROOMS','m'), []);
    sqlString := stringreplace(sqlString, '%LIMIT', getSystemParam('FastQueryMaxRecords','1000'), []);
    dmodule.openSQL(sqlString,
     'sa='+ aFilter1+
     ';sb='+ aFilter2+
     ';sc='+ aFilter3
    );
    with dmodule.QWork do begin
        first;
        while not dmodule.QWork.Eof do begin
            if nodeSEP<>nil then addNodeSep;
            node:= aTreeview.Items.AddChild(
                getNode( 'TT'  )
              , dmodule.QWork.FieldByName('Name').AsString
            );
            node.ImageIndex := getNodeImage( 'TT' );
            nodeInfo := TNodeInfo.Create;
            nodeInfo.Id := dmodule.QWork.FieldByName('per_id').AsString+','+dmodule.QWork.FieldByName('resource_type').AsString+','+dmodule.QWork.FieldByName('res_id').AsString;
            node.Data := nodeInfo;
            next;
        end;
    end;


    if nodeSEP<>nil then begin
    nodeMORE:= aTreeview.Items.AddChild(
                nil
              , 'Wyœwietlaj rekordów'
            );
    //
    node:= aTreeview.Items.AddChild(
                nodeMORE
              , '100 (szybko)'
            );
    nodeInfo := TNodeInfo.Create;
    nodeInfo.Id := '100';
    node.Data := nodeInfo;
    node.ImageIndex := 19;
    //
    node:= aTreeview.Items.AddChild(
                nodeMORE
              , '1000'
            );
    nodeInfo := TNodeInfo.Create;
    nodeInfo.Id := '1000';
    node.Data := nodeInfo;
    node.ImageIndex := 19;
    //
    node:= aTreeview.Items.AddChild(
                nodeMORE
              , '10000 (wolno)'
            );
    nodeInfo := TNodeInfo.Create;
    nodeInfo.Id := '10000';
    node.Data := nodeInfo;
    node.ImageIndex := 19;
    //
    end;

    aTreeview.FullExpand;
End;

procedure clearNotMatchingItems(aTreeview: TTreeview; aFilter1, aFilter2, aFilter3  : string);
var
  CurItem: TTreeNode;
  NextItem : TTreeNode;
  t : integer;
  canDelete : boolean;
  function trivial ( s : string ) : string;
  begin
      result := replacePolishChars( ansiuppercase(s) );
  end;
begin
  aFilter1 := nvl(aFilter1,'--nosearch--');
  aFilter2 := nvl(aFilter2,'--nosearch--');
  aFilter3 := nvl(aFilter3,'--nosearch--');
  For t := 1 to 5 do begin
    CurItem := aTreeview.Items.GetFirstNode;
    if (aFilter1 <> '--nosearch--') or  (aFilter2 <> '--nosearch--') or (aFilter3 <> '--nosearch--') then
    while CurItem <> nil do
    begin
      //form1.Memo1.lines.add(CurItem.Text +'     '+ inttostr(curitem.level+1));
      NextItem := CurItem.GetNext;
      if (not CurItem.HasChildren) and ( (Pos( trivial(aFilter1), trivial(curItem.text) )=0) and (Pos( trivial(aFilter2), trivial(curItem.text) )=0) and (Pos( trivial(aFilter3), trivial(curItem.text) )=0) ) then begin
        canDelete := true;
        if CurItem.Parent<>nil then begin
          if (Pos( trivial(aFilter1), trivial(CurItem.Parent.Text) )<> 0) or (Pos( trivial(aFilter2), trivial(CurItem.Parent.Text) )<> 0) or (Pos( trivial(aFilter3), trivial(CurItem.Parent.Text) )<> 0)
		      then canDelete := false;

          if CurItem.Parent.Parent<>nil then begin
            if (Pos( trivial(aFilter1), trivial(CurItem.Parent.Parent.Text) )<> 0) or (Pos( trivial(aFilter2), trivial(CurItem.Parent.Parent.Text) )<> 0) or (Pos( trivial(aFilter3), trivial(CurItem.Parent.Parent.Text) )<> 0)
			then canDelete := false;
          end;

        end;
        if canDelete then
            CurItem.Delete;
      end;
      CurItem := NextItem;
    end;
  end;
end;


procedure OnMenuItemClick(aMenu: tmenu; aCaption: string);
    procedure searchItems(anItem: TMenuItem);
    var i : integer;
    begin
        For i:= 0 To anItem.Count -1 Do Begin
          if StringReplace(anItem.Items[i].Caption, '&', '', [])=aCaption then
            if  Assigned(anItem.Items[i].OnClick) then begin
              anItem.Items[i].OnClick(anItem.Items[i]);
              //repeated menu caption? Ignore others
              exit;
            end;
          searchItems( anItem.Items[i]);
        End;
    end;
begin
  searchItems(aMenu.Items);
end;

procedure TFMain.RefreshNavigatorImmediate;
var s1, s2, s3 : string;
begin
  s1 := iif(SearchMenu1.Text = 'Szukaj...', '', SearchMenu1.Text);
  if pos(';',s1)<>0 then s1 :=  searchAndReplace(s1,';','');

  s2 := iif((SearchMenu2.Text = 'Szukaj...') or not SearchMenu2.Visible, '', SearchMenu2.Text);
  if pos(';',s2)<>0 then s2 :=  searchAndReplace(s2,';','');

  s3 := iif((SearchMenu3.Text = 'Szukaj...') or not SearchMenu3.Visible, '', SearchMenu3.Text);
  if pos(';',s3)<>0 then s3 :=  searchAndReplace(s3,';','');

  TreeView1.Items.BeginUpdate;
  CopyMenuToTreeView(mm, TreeView1);
  clearNotMatchingItems(TreeView1, s1, s2, s3);
  if (s1 <> '') or (s2 <> '') or (s3 <> '') then
      addDBItemsItemsToTreeView(TreeView1, s1, s2, s3);
  TreeView1.Items.EndUpdate;
  if TreeView1.Items.Count > 0 then
      TreeView1.Selected := TreeView1.Items[0];
end;

procedure TFMain.SearchMenu1Change(Sender: TObject);
begin
  if not (SearchMenu1.Focused or SearchMenu2.Focused or SearchMenu3.Focused) then compactSearchMenu
                                                                            else layoutSearchMenu;
  NavigatorCnt := 2;
  TTNavigator.Enabled := true;
end;

// pola wyszukiwania menu: SearchMenu2 widoczne, gdy SearchMenu1 ma wartoœæ, SearchMenu3 - gdy SearchMenu2
// (pole z wartoœci¹ jest zawsze widoczne - puste pole wy¿ej jest doci¹gane przy wyjœciu z pola, compactSearchMenu);
// Panel1 ma wysokoœæ do ostatniego widocznego pola
procedure TFMain.layoutSearchMenu;
  function hasValue(ed : TEdit) : boolean;
  begin
    result := (Trim(ed.Text) <> '') and (ed.Text <> 'Szukaj...');
  end;
  procedure setShown(ed : TEdit; shown : boolean);
  begin
    ed.Visible := shown;   // tekst zostaje (po ponownym pokazaniu pola), ukryte pole nie filtruje - searchMenuText
  end;
var bottom : integer;
begin
  if searchMenuLayout then exit;
  searchMenuLayout := true;
  try
    setShown(SearchMenu2, hasValue(SearchMenu1) or hasValue(SearchMenu2) or SearchMenu2.Focused);
    setShown(SearchMenu3, (SearchMenu2.Visible and hasValue(SearchMenu2)) or hasValue(SearchMenu3) or SearchMenu3.Focused);
    bottom := BFastSearchNew.Top + BFastSearchNew.Height;
    if SearchMenu1.Top + SearchMenu1.Height > bottom then bottom := SearchMenu1.Top + SearchMenu1.Height;
    if SearchMenu2.Visible then bottom := SearchMenu2.Top + SearchMenu2.Height;
    if SearchMenu3.Visible then bottom := SearchMenu3.Top + SearchMenu3.Height;
    Panel1.Height := bottom + 7;
  finally
    searchMenuLayout := false;
  end;
end;

procedure TFMain.TreeView1Click(Sender: TObject);
Var perdiodId    : String;
    resourceType : String;
    resourceId   : ShortString;
    tv           : ttreeView;
begin
   tv := (Sender as ttreeview);
   if assigned(tv.Selected) then begin
      if assigned(tv.Selected.data) then begin
        //
        if tv.Selected.ImageIndex=15 then begin
            tv.Visible := false;
            tv.Refresh;
            resourceId := tnodeInfo(tv.Selected.data).id;
            tv.Visible := true;
            FActionTree.showList('L');
            case FActionTree.selectedOption of
             0: begin
                  LECTURERSShowModalAsSingleRecord(aedit,resourceId);
                end;
             1: begin
                  TabViewType.TabIndex := 0;
                  conlecturer.Text := resourceId; // getChildsAndParents(resourceId, '', true, false, true);
                end;
             2: OpenFGrouping('L',resourceId);
            end;
        end;
        //
        if tv.Selected.ImageIndex=16 then begin
            tv.Visible := false;
            tv.Refresh;
            resourceId := tnodeInfo(tv.Selected.data).id;
            tv.Visible := true;
            FActionTree.showList('G');
            case FActionTree.selectedOption of
             0: GROUPSShowModalAsSingleRecord(aedit,resourceId);
             1: begin
                  TabViewType.TabIndex := 1;
                  congroup.Text := resourceId; //getChildsAndParents(resourceId, '', true, false, true);
                end;
             2: OpenFGrouping('G',resourceId);
            end;
        end;
        //
        if tv.Selected.ImageIndex=18 then begin
            tv.Visible := false;
            tv.Refresh;
            resourceId := tnodeInfo(tv.Selected.data).id;
            tv.Visible := true;
            FActionTree.showList('R');
            case FActionTree.selectedOption of
             0: ROOMSShowModalAsSingleRecord(aedit,resourceId);
             1: begin
                  TabViewType.TabIndex := 2;
                  conResCat0.Text := resourceId; //getChildsAndParents(resourceId, '', true, false, true);
                end;
             2: OpenFGrouping('R',resourceId);
            end;
        end;
        //
        if tv.Selected.ImageIndex=24 then begin
            tv.Visible := false;
            tv.Refresh;

            perdiodId    := extractWord(1,tnodeInfo(tv.Selected.data).id,[',']);
            resourceType := extractWord(2,tnodeInfo(tv.Selected.data).id,[',']);
            resourceId   := extractWord(3,tnodeInfo(tv.Selected.data).id,[',']);

            conperiod.Text := perdiodId;
            TabViewType.TabIndex := StrToInt(resourceType);

            Case TabViewType.TabIndex of
             0: conlecturer.Text := getChildsAndParents(resourceId, '', true, false, false); {2026-12: only exclusions with print_exclusion='+', as the grid/WWW/ICS}
             1: congroup.Text := getChildsAndParents(resourceId, '', true, false, false); {2026-12: only exclusions with print_exclusion='+', as the grid/WWW/ICS}
             2: conResCat0.Text := getChildsAndParents(resourceId, '', true, false, false); {2026-12: only exclusions with print_exclusion='+', as the grid/WWW/ICS}
            End;

            tv.Visible := true;
        end;
        //
        if tv.Selected.ImageIndex=17 then begin
            resourceId := tnodeInfo(tv.Selected.data).id;
            FActionTree.showList('S');
            case FActionTree.selectedOption of
             0: SUBJECTSShowModalAsSingleRecord(aedit,resourceId);
             1: begin CONSUBJECT.Text := resourceId; end;
             2: OpenFGrouping('S',resourceId);
            end;
        end;
        //
        if tv.Selected.ImageIndex=25 then begin
            resourceId := tnodeInfo(tv.Selected.data).id;
            FActionTree.showList('F');
            case FActionTree.selectedOption of
             0: FORMSShowModalAsSingleRecord(aedit,resourceId);
             1: begin CONFORM.Text := resourceId; end;
             2: OpenFGrouping('F',resourceId);
            end;
        end;
        //
        if tv.Selected.ImageIndex=26 then begin
            resourceId := tnodeInfo(tv.Selected.data).id;
            PLANNERSShowModalAsSingleRecord(aedit,resourceId);
        end;
        //
        if tv.Selected.ImageIndex=20 then begin
            tv.Visible := false;
            tv.Refresh;
            resourceId := tnodeInfo(tv.Selected.data).id;
            tv.Visible := true;
            FActionTree.showList('P');
            case FActionTree.selectedOption of
             0: PERIODSShowModalAsSingleRecord(aedit,resourceId);
             1: begin conPeriod.Text := resourceId; end;
             2: OpenFGrouping('P',resourceId);
            end;
        end;
        //
        if tv.Selected.ImageIndex=19 then begin
            setSystemParam('FastQueryMaxRecords', tnodeInfo(tv.Selected.data).id);
            SearchMenu1Change(nil);
            exit;
        end;
      end else
        if tv.Name <> 'TreeRecentlyused' then
            OnMenuItemClick(mm,tv.Selected.Text);
   end;
end;

procedure TFMain.SwitchMenuClick(Sender: TObject);
var s1, s2, s3 : string;
begin
  if SwitchMenu.Down then begin
    SearchPanel.width := 255;
    TreeView1.Visible := false;
    CopyMenuToTreeView(mm, TreeView1);
    s1 := iif(SearchMenu1.Text = 'Szukaj...', '', SearchMenu1.Text);
    s2 := iif((SearchMenu2.Text = 'Szukaj...') or not SearchMenu2.Visible, '', SearchMenu2.Text);
    s3 := iif((SearchMenu3.Text = 'Szukaj...') or not SearchMenu3.Visible, '', SearchMenu3.Text);
    clearNotMatchingItems(TreeView1, s1, s2, s3 );
    if (s1 <> '') or (s2 <> '') or (s3 <> '') then
        addDBItemsItemsToTreeView(TreeView1, s1, s2, s3 );
    TreeView1.Visible := true;
    //Self.Menu := nil;
  end else begin
    LeftPanel.visible := true;
    SearchPanel.width := 1;
    //Self.Menu := mm;
  end;
end;

procedure TFMain.Penyekran1Click(Sender: TObject);
begin
  BFullScreenClick(nil);
end;

procedure TFMain.BFastSearchNewClick(Sender: TObject);
var point : tpoint;
    btn   : tcontrol;
begin
 btn     := sender as tcontrol;
 Point.x := 0;
 Point.y := btn.Height;
 Point   := btn.ClientToScreen(Point);
 pSearchMenuadd.Popup(Point.X,Point.Y);
end;

procedure TFMain.Nowywykadowca1Click(Sender: TObject);
var dummy : shortString;
begin
  //LECTURERSShowModalAsBrowser('');
  dummy := '';
  LECTURERSShowModalAsSingleRecord(ainsert,dummy);
  SearchMenu1Change(nil);
end;

procedure TFMain.Nowagrupa1Click(Sender: TObject);
var dummy : shortString;
begin
  //GROUPSShowModalAsBrowser('');
  dummy := '';
  GROUPSShowModalAsSingleRecord(ainsert,dummy);
  SearchMenu1Change(nil);
end;

procedure TFMain.Nowyprzedmiot1Click(Sender: TObject);
var dummy : shortString;
begin
  //SUBJECTSShowModalAsBrowser('');
  dummy := '';
  SUBJECTSShowModalAsSingleRecord(ainsert,dummy);
  SearchMenu1Change(nil);
end;

procedure TFMain.Nowysemestr1Click(Sender: TObject);
var dummy : shortString;
begin
  //PERIODSShowModalAsBrowser;
  dummy := '';
  PERIODSShowModalAsSingleRecord(ainsert,dummy);
  SearchMenu1Change(nil);
end;

procedure TFMain.Nowyzasb1Click(Sender: TObject);
begin
  ROOMSShowModalAsBrowser('1','');
end;

procedure TFMain.SpeedButton1Click(Sender: TObject);
begin
 BitBtnPERClick(nil);
end;

procedure TFMain.SpeedButton2Click(Sender: TObject);
begin
  _selectL (false);
end;

procedure TFMain.SpeedButton3Click(Sender: TObject);
begin
 _selectG (false);
end;

procedure TFMain.SpeedButton4Click(Sender: TObject);
begin
  _selectR (false);
end;

procedure TFMain.BCloseAppClick(Sender: TObject);
begin
  Close;
end;

procedure TFMain.Cdesc1Click(Sender: TObject);
begin
  changeDesc(1);
end;

procedure TFMain.Cdesc2Click(Sender: TObject);
begin
  changeDesc(2);
end;

procedure TFMain.Cdesc3Click(Sender: TObject);
begin
  changeDesc(3);
end;

procedure TFMain.Cdesc4Click(Sender: TObject);
begin
  changeDesc(4);
end;

procedure TFMain.Ddesc1Click(Sender: TObject);
begin
  deleteDescFromSelection(1);
end;

procedure TFMain.Ddesc2Click(Sender: TObject);
begin
  deleteDescFromSelection(2);
end;

procedure TFMain.Ddesc3Click(Sender: TObject);
begin
  deleteDescFromSelection(3);

end;

procedure TFMain.Ddesc4Click(Sender: TObject);
begin
  deleteDescFromSelection(4);

end;

procedure TFMain.abelaprzestawna1Click(Sender: TObject);
begin
  Innatabelaprzestawna1Click(sender);
end;

procedure TFMain.Raportowaniezaawansowane1Click(Sender: TObject);
begin
  FMain.set_tmp_selected_dates;
  FGrouping.ShowModal;
end;

procedure TFMain.Utwrzwitrynwww2Click(Sender: TObject);
begin
 GenerateWWW(0);
end;

procedure TFMain.EksportujdoGoogleKalendarz2Click(Sender: TObject);
begin
EksportujdoGoogleKalendarz1Click(nil);
end;

procedure TFMain.WskanikiefektywnociwykresyGoogle1Click(Sender: TObject);
begin
  Wskanikiefektywnoci1Click(nil);
end;

function TFMain.getWhereFastFilter(filter, tableName : string) : string;
 begin
  if Filter='' then
    result := '0=0'
  else begin
    result := fastQueryGenericString.Lines.Text;
    result := stringreplace(result, 'var1', replacePolishChars( ansiuppercase(Filter) ), []);
    result := stringreplace(result, 'var2', replacePolishChars( ansiuppercase(Filter) ), []);
    result := stringreplace(result, 'var3', replacePolishChars( ansiuppercase(Filter) ), []);
    result := stringreplace(result, 'var4', replacePolishChars( ansiuppercase(Filter) ), []);
    result := stringreplace(result, 'var5', replacePolishChars( ansiuppercase(Filter) ), []);
    result := stringreplace(result, 'var6', replacePolishChars( ansiuppercase(Filter) ), []);
    result := tablename+'.id in'+result;
  end;
end;


procedure TFMain.Preferowaneterminy1Click(Sender: TObject);
begin
  RES_HINTSShowModalAsBrowser;
end;

procedure TFMain.Lista1Click(Sender: TObject);
begin
  RES_HINTSShowModalAsBrowser;
end;

procedure TFMain.DrawSuppressionSClick(Sender: TObject);
begin
  If not CanShow Then exit;
  RefreshGrid;
end;

procedure TFMain.updateLeftPanel;
var parentPanel : Twincontrol;
  procedure setParent (parentPanel : Twincontrol);
  begin
   Preview.Parent := parentPanel;
   BCopy.Parent := parentPanel;
   BPaste.Parent := parentPanel;
   BSelectComb.Parent := parentPanel;
   LprofileObjectNameL.Parent := parentPanel;
   LprofileObjectNameG.Parent := parentPanel;
   BRescat0.Parent := parentPanel;
   BRescat1.Parent := parentPanel;
   LprofileObjectNameC1.Parent := parentPanel;
   LprofileObjectNameC2.Parent := parentPanel;
  end;
begin

 // tab 5 (Przedmiot) is a resource view like 0-3, not a special calendar like 4
 if tabViewType.TabIndex = 4 then begin
   parentPanel := CalViewPanel;
   CalViewPanel.Visible := true;
   CalViewPanel.Align := alClient;
   CalViewPanel.BringToFront;
   BShowCellLayout.Visible := false;
   setParent(nil);
   Legend.Down := false;
   LegendClick(nil);
 end else begin
   BShowCellLayout.Visible := true;
   parentPanel := LeftPanel;
   CalViewPanel.Visible := false;
   setParent(parentPanel);
   //Flegend.Show;
 end;

 L4.Visible := tabViewType.TabIndex = 4;
 ReservationType.Visible := tabViewType.TabIndex = 4;
 LabelReservationType.Visible := tabViewType.TabIndex = 4;

 LprofileObjectNamePeriod.Parent := parentPanel;
 CONPERIOD_VALUE.Parent          := parentPanel;
 BitBtnPER.Parent                := parentPanel;
 LCONROLE_VALUE.Parent           := parentPanel;
 CONROLE_VALUE.Parent            := parentPanel; // BitBtnCLEARROLE - inside the field (embedRorButtons)

 embedRorButtons; // pole okresu zmieni³o rodzica - przyciski w polu i margines od nowa
 LeftPanel.Invalidate;
 CalViewPanel.Invalidate;
end;

procedure TFMain.TabViewTypeChange(Sender: TObject; NewTab: Integer;
  var AllowChange: Boolean);
begin
  Legend.Visible := (NewTab <4) or (NewTab=5);
  gapSugButtonSync(NewTab);
  AllowChange := true;
end;

procedure TFMain.LeftPanelMouseMove(Sender: TObject; Shift: TShiftState; X,
  Y: Integer);
begin
  inherited;
  FCellLayout.hideCellLayout(false);
  MouseOverLeftPanel := true;
end;

procedure TFMain.LeftPanelClick(Sender: TObject);
begin
  FCellLayout.hideCellLayout(true) ;
end;

procedure TFMain.GridClick(Sender: TObject);
begin
 FCellLayout.hideCellLayout(true) ;
 //2026-11: Plan2 - a click in the grid switches off the dots of the study plan item (the item is deselected)
 if plan2Selected then begin
   plan2SelTimer.Enabled := false;
   plan2SelectInfo(nil);
 end;
end;


//2026-11: Plan2 ------------------------------------------------------------------------------------------------
const C_PLAN2_TREEMODE = 'Plan studiów';
      C_PLAN2_COLS : array[0..6] of string = ('Przedmiot', 'Forma', 'Grupa', 'Wyk³adowca', 'Zapl. / plan', 'Okres', 'Rozplanuj');
      C_PLAN2_WIDTHS : array[0..6] of integer = (130, 70, 60, 100, 75, 90, 70);
      C_PLAN2_SCHEDULE_COL = 6;   // "Rozplanuj" - a check box in every row (the button "Rozplanuj": the checked items)
      // "Sortuj": item of the list -> column of plan2List (-1: order of the plan), descending
      C_PLAN2_SORTS : array[0..6] of string = ('Sortuj: kolejnoœæ', 'Sortuj: przedmiot', 'Sortuj: forma', 'Sortuj: grupa',
                                               'Sortuj: wyk³adowca', 'Sortuj: do zaplanowania', 'Sortuj: okres');
      C_PLAN2_SORT_COL  : array[0..6] of integer = (-1, 0, 1, 2, 3, 4, 5);
      C_PLAN2_SORT_DESC : array[0..6] of boolean = (false, false, false, false, false, true, false);

//2026-11: the item is fully scheduled (scheduled hours >= planned) - nothing to schedule ("Rozplanuj" not active)
function plan2Done(info : TSplNodeInfo) : boolean;
begin
  result := Assigned(info) and (info.Scheduled >= info.Planned - 0.0001);
end;

var gPlan2SortCol  : integer = -1;   // plan2CompareRows: column (-1: order of the plan), descending
    gPlan2SortDesc : boolean = false;

//rows of the list "Plan studiów" (TList.Sort): by the column, then in the order of the plan
function plan2CompareRows(Item1, Item2 : Pointer) : Integer;
var a, b : TSplNodeInfo;
    x, y : double;
begin
  a := TSplNodeInfo(Item1);
  b := TSplNodeInfo(Item2);
  result := 0;
  Case gPlan2SortCol of
    0: result := AnsiCompareText(a.SubName, b.SubName);
    1: result := AnsiCompareText(a.ForName, b.ForName);
    2: result := AnsiCompareText(a.GroName, b.GroName);
    3: result := AnsiCompareText(a.LecName, b.LecName);
    4: begin
         // hours still to be planned
         x := a.Planned - a.Scheduled;
         y := b.Planned - b.Scheduled;
         if x < y then result := -1 else if x > y then result := 1;
       end;
    5: result := AnsiCompareText(a.PerName, b.PerName);
  end;
  if gPlan2SortDesc then result := -result;
  if result = 0 then result := a.Pos - b.Pos;
end;

//"Plan studiów" chosen in TreeMode: the left panel wide enough for the columns of the list and the list higher
//(only when smaller - a panel widened by the user stays); another item of TreeMode - the sizes from before
//(when the user has not changed them in the meantime)
procedure TFMain.plan2FitPanel;
const C_W = 620;   // columns of the list (C_PLAN2_WIDTHS) + scroll bar
      C_H = 360;
var w, h : integer;
begin
  if plan2Active then begin
    w := C_W;
    if w > ClientWidth div 2 then w := ClientWidth div 2;
    h := C_H;
    if h > SearchPanel.ClientHeight div 2 then h := SearchPanel.ClientHeight div 2;
    if (SearchPanel.Width < w) or (PanelRecentlyUsed.Height < h) then begin
      if plan2PrevW = 0 then begin plan2PrevW := SearchPanel.Width; plan2PrevH := PanelRecentlyUsed.Height; end;
      if SearchPanel.Width < w then SearchPanel.Width := w;
      if PanelRecentlyUsed.Height < h then PanelRecentlyUsed.Height := h;
    end;
  end else if plan2PrevW > 0 then begin
    SearchPanel.Width := plan2PrevW;
    PanelRecentlyUsed.Height := plan2PrevH;
    plan2PrevW := 0;
    plan2PrevH := 0;
  end;
end;

//"Plan studiów" in the list of TreeMode only when Plan2 is switched on (Plik | Ustawienia programu)
procedure TFMain.plan2TreeModeSync;
var i : integer;
    mi : TMenuItem;
begin
  //2026-11: Raporty i publikowanie | Sugestie: mniej okienek grup (spl_pkg.gap_suggestions) - always (only the classes
  //are used, not the study plan; a database without spl_pkg - a message on click)
  mi := TMenuItem(FindComponent('mmGapSuggestions'));
  if mi = nil then begin
    mi := TMenuItem.Create(self);
    mi.Name    := 'mmGapSuggestions';
    mi.Caption := 'Sugestie: mniej okienek grup';
    mi.OnClick := mmGapSuggestionsClick;
    Narzdzia2.Insert(1, mi);
  end;
  mi.Visible := true;
  //2026-11: Edycja | Uzupe³nij tematy zajêæ (USubTopics) - always
  if FindComponent('mmTopicsFill') = nil then begin
    mi := TMenuItem.Create(self);
    mi.Name    := 'mmTopicsFill';
    mi.Caption := 'Uzupe³nij tematy zajêæ...';
    mi.OnClick := mmTopicsFillClick;
    Edycja1.Add(mi);
  end;
  gapSugButtonSync(TabViewType.TabIndex);
  i := TreeMode.Items.IndexOf(C_PLAN2_TREEMODE);
  if FProgramSettings.Plan2Enabled.Checked then begin
    if i < 0 then TreeMode.Items.Add(C_PLAN2_TREEMODE);
  end else
    if i >= 0 then begin
      if TreeMode.ItemIndex = i then begin
        TreeMode.ItemIndex := 0;
        TreeModeChange(nil);
      end;
      TreeMode.Items.Delete(i);
    end;
end;

function TFMain.plan2Active : boolean;
begin
  result := (TreeMode.ItemIndex > 0) and (TreeMode.Items[TreeMode.ItemIndex] = C_PLAN2_TREEMODE);
end;

function TFMain.plan2Selected : boolean;
begin
  result := plan2Active and Assigned(plan2Sel) and (plan2Sel.Id <> '');
end;

//the item selected in the list (nil - none). The dots of the item (source "Plan") are independent of bSeeAvailable
//and "poka¿ wolne terminy" - the busy cache is loaded again with or without the item
procedure TFMain.plan2SelectInfo(info : TSplNodeInfo);
var oldId : string;
begin
  if plan2Sel = nil then plan2Sel := TSplNodeInfo.Create;
  if Assigned(plan2SelIds) then begin
    plan2SelIds.Clear;
    if Assigned(info) then plan2SelIds.Add(info.Id);
  end;
  oldId := plan2Sel.Id;
  if Assigned(info) then begin
    plan2Sel.Id      := info.Id;
    plan2Sel.LecId   := info.LecId;
    plan2Sel.GroId   := info.GroId;
    plan2Sel.SubId   := info.SubId;
    plan2Sel.ForId   := info.ForId;
    plan2Sel.Caption := info.Caption;
  end else
    plan2Sel.Id := '';
  if Assigned(plan2List) then plan2List.Invalidate;   // the highlighted row
  if plan2Sel.Id <> oldId then seeAvailableReload;
end;

//plan2Sel from plan2SelIds (more items): Id - the ids (comma separated), GroId / LecId - all groups / lecturers
//(semicolon separated, without repetitions), SubId / ForId - of the first item (all items - the same)
procedure TFMain.plan2SelectIds;
var t : integer;
    info : TSplNodeInfo;
    oldId : string;
    function addValue(values, value : string) : string;
    begin
      result := values;
      if (value <> '') and not ExistsValue(values, [';'], value) then result := Merge(values, value, ';');
    end;
begin
  if plan2Sel = nil then plan2Sel := TSplNodeInfo.Create;
  oldId := plan2Sel.Id;
  plan2Sel.Id := ''; plan2Sel.GroId := ''; plan2Sel.LecId := ''; plan2Sel.Caption := '';
  for t := 0 to plan2Rows.Count - 1 do begin
    info := TSplNodeInfo(plan2Rows[t]);
    if plan2SelIds.IndexOf(info.Id) < 0 then continue;
    if plan2Sel.Id = '' then begin
      plan2Sel.SubId   := info.SubId;
      plan2Sel.ForId   := info.ForId;
      plan2Sel.Caption := info.Caption;
    end;
    plan2Sel.Id    := Merge(plan2Sel.Id, info.Id, ',');
    plan2Sel.GroId := addValue(plan2Sel.GroId, info.GroId);
    plan2Sel.LecId := addValue(plan2Sel.LecId, info.LecId);
  end;
  if plan2SelIds.Count > 1 then plan2Sel.Caption := plan2Sel.Caption + ' (+' + IntToStr(plan2SelIds.Count - 1) + ')';
  if Assigned(plan2List) then plan2List.Invalidate;
  if plan2Sel.Id <> oldId then seeAvailableReload;
end;

//Ctrl / Shift + click: the rows fromRow .. toRow added to the selection (aAdd) or removed (Ctrl on a selected row);
//only the items of the same subject and form as the selected ones (one class: one subject, one form)
procedure TFMain.plan2ToggleRows(fromRow, toRow : integer; aAdd : boolean);
var r, k, skipped : integer;
    info, first : TSplNodeInfo;
begin
  if fromRow > toRow then begin r := fromRow; fromRow := toRow; toRow := r; end;
  first := nil;
  for r := 0 to plan2Rows.Count - 1 do
    if plan2SelIds.IndexOf(TSplNodeInfo(plan2Rows[r]).Id) >= 0 then begin first := TSplNodeInfo(plan2Rows[r]); break; end;
  skipped := 0;
  for r := fromRow to toRow do begin
    info := plan2RowInfo(r);
    if info = nil then continue;
    k := plan2SelIds.IndexOf(info.Id);
    if not aAdd then begin
      if k >= 0 then plan2SelIds.Delete(k);
    end else if k < 0 then begin
      if Assigned(first) and ((info.SubId <> first.SubId) or (info.ForId <> first.ForId)) then begin inc(skipped); continue; end;
      if first = nil then first := info;
      plan2SelIds.Add(info.Id);
    end;
  end;
  if skipped > 0 then
    FFloatingMessage.showModal('Razem mo¿na zaznaczyæ tylko pozycje tego samego przedmiotu i formy (pominiêto: ' + IntToStr(skipped) + ')');
  plan2SelectIds;
end;

//controls of the list, created once in the place of TreeRecentlyused
procedure TFMain.plan2CreateControls;
var t : integer;
begin
  if Assigned(plan2List) then exit;
  plan2Rows     := TList.Create;
  plan2Checked  := TStringList.Create;
  plan2SelIds   := TStringList.Create;
  plan2Checked.Sorted     := true;
  plan2Checked.Duplicates := dupIgnore;
  plan2SortCol  := -1;
  plan2SortDesc := false;

  plan2Filter := TPanel.Create(self);
  plan2Filter.Parent     := PanelRecentlyUsed;
  plan2Filter.BevelOuter := bvNone;
  plan2Filter.Height     := 48;
  plan2Filter.Top        := 5000;   // below the panel with TreeMode
  plan2Filter.Align      := alTop;
  plan2Filter.OnResize   := plan2FilterResize;

  plan2Search := TEdit.Create(self);
  plan2Search.Parent   := plan2Filter;
  plan2Search.SetBounds(2, 2, 200, 21);
  plan2Search.Hint     := 'Szukaj: przedmiot, forma, grupa, wyk³adowca, okres (kilka fraz oddziel przecinkiem)';
  plan2Search.ShowHint := true;
  plan2Search.OnChange := plan2FilterChange;

  plan2Scope := TComboBox.Create(self);
  plan2Scope.Parent := plan2Filter;
  plan2Scope.Style  := csDropDownList;
  plan2Scope.SetBounds(2, 25, 100, 21);
  plan2Scope.Items.Add('Obiekt widoku');
  plan2Scope.Items.Add('Wszystkie w okresie');
  plan2Scope.ItemIndex := 0;
  plan2Scope.Hint     := 'Pozycje planu: wyk³adowcy / grupy / zasobu z siatki albo wszystkie w okresie siatki';
  plan2Scope.ShowHint := true;
  plan2Scope.OnChange := plan2ScopeChange;

  plan2Status := TComboBox.Create(self);
  plan2Status.Parent := plan2Filter;
  plan2Status.Style  := csDropDownList;
  plan2Status.SetBounds(104, 25, 100, 21);
  plan2Status.Items.Add('Wszystkie');
  plan2Status.Items.Add('Do zaplanowania');
  plan2Status.Items.Add('Zaplanowane');
  plan2Status.ItemIndex := 0;
  plan2Status.OnChange  := plan2FilterChange;

  plan2Sort := TComboBox.Create(self);
  plan2Sort.Parent := plan2Filter;
  plan2Sort.Style  := csDropDownList;
  plan2Sort.SetBounds(150, 2, 110, 21);
  for t := 0 to High(C_PLAN2_SORTS) do plan2Sort.Items.Add(C_PLAN2_SORTS[t]);
  plan2Sort.ItemIndex := 0;   // default: Kolejnoœæ (SORT_ORDER of the plan)
  plan2Sort.DropDownCount := 10;
  plan2Sort.Hint     := 'Porz¹dek listy (tak¿e klikniêcie nag³ówka kolumny)';
  plan2Sort.ShowHint := true;
  plan2Sort.OnChange := plan2SortChange;

  plan2Edit := TButton.Create(self);
  plan2Edit.Parent   := plan2Filter;
  plan2Edit.SetBounds(206, 24, 55, 23);
  plan2Edit.Caption  := 'Wiêcej';
  plan2Edit.Hint     := 'Okno "Plan studiów": edycja pozycji, filtry, Przelicz, Powi¹zane zajêcia';
  plan2Edit.ShowHint := true;
  plan2Edit.OnClick  := plan2EditClick;

  plan2Export := TButton.Create(self);
  plan2Export.Parent   := plan2Filter;
  plan2Export.SetBounds(262, 24, 55, 23);
  plan2Export.Caption  := 'Export';
  plan2Export.Hint     := 'Zapisz pozycje z listy w pliku Excel (format "Pobierz dane z programu Excel | Plan studiów")';
  plan2Export.ShowHint := true;
  plan2Export.OnClick  := plan2ExportClick;

  plan2Import := TButton.Create(self);
  plan2Import.Parent   := plan2Filter;
  plan2Import.SetBounds(318, 24, 55, 23);
  plan2Import.Caption  := 'Import';
  plan2Import.Hint     := 'Pobierz plan studiów z pliku Excel (to samo co Pobierz dane z programu Excel | Plan studiów)';
  plan2Import.ShowHint := true;
  plan2Import.OnClick  := plan2ImportClick;

  plan2Run := TButton.Create(self);
  plan2Run.Parent   := plan2Filter;
  plan2Run.SetBounds(140, 24, 65, 23);
  plan2Run.Caption  := 'Rozplanuj';
  plan2Run.Hint     := 'Okno "Rozplanuj" po kolei dla pozycji zaznaczonych w kolumnie Rozplanuj, w kolejnoœci planu (Kolejnoœæ)';
  plan2Run.ShowHint := true;
  plan2Run.OnClick  := plan2RunClick;

  plan2Report := TButton.Create(self);
  plan2Report.Parent   := plan2Filter;
  plan2Report.SetBounds(80, 24, 55, 23);
  plan2Report.Caption  := 'Raport';
  plan2Report.Hint     := 'Raport jakoœci planu grup z listy: godziny zaplanowane / w planie, okienka, d³ugie dni, pojedyncze zajêcia, konflikty, za ma³e sale';
  plan2Report.ShowHint := true;
  plan2Report.OnClick  := plan2ReportClick;

  plan2View := TList.Create;
  plan2List := TDrawGrid.Create(self);
  plan2List.Parent           := PanelRecentlyUsed;
  plan2List.Align            := alClient;
  plan2List.ColCount         := Length(C_PLAN2_COLS);
  plan2List.RowCount         := 2;
  plan2List.FixedCols        := 0;
  plan2List.FixedRows        := 1;
  plan2List.DefaultRowHeight := 18;
  plan2List.DefaultDrawing   := false;
  plan2List.Options          := [goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine, goRowSelect, goColSizing, goThumbTracking];
  plan2List.Hint             := 'Kliknij pozycjê: kropki "Plan" w siatce. Przeci¹gnij na siatkê: dodaj zajêcie. Kliknij nag³ówek: sortuj. Rozplanuj: zaznacz pozycje i naciœnij przycisk Rozplanuj (nag³ówek kolumny: zaznacz / odznacz wszystkie)';
  plan2List.ShowHint         := true;
  for t := 0 to High(C_PLAN2_COLS) do plan2List.ColWidths[t] := C_PLAN2_WIDTHS[t];
  plan2List.OnDrawCell   := plan2ListDrawCell;
  plan2List.OnSelectCell := plan2ListSelectCell;
  plan2List.OnMouseDown  := plan2ListMouseDown;
  plan2List.OnMouseMove  := plan2ListMouseMove;
  plan2List.OnMouseUp    := plan2ListMouseUp;
  plan2List.OnDblClick   := plan2ListDblClick;

  plan2SelTimer := TTimer.Create(self);
  plan2SelTimer.Enabled  := false;
  plan2SelTimer.Interval := 60;
  plan2SelTimer.OnTimer  := plan2SelTimerTimer;
  plan2FilterResize(nil);
end;

//search: the whole width; second line: scope, status (halves of the rest) and "Edycja" at the right edge
procedure TFMain.plan2FilterResize(Sender: TObject);
var w, b : integer;
begin
  if not Assigned(plan2Import) then exit;
  w := plan2Filter.ClientWidth - 4;
  if w < 120 then exit;
  //first line: search and "Sortuj"
  plan2Sort.Width   := iif(w > 300, 140, w div 3);
  plan2Sort.Left    := 2 + w - plan2Sort.Width;
  plan2Search.Width := w - plan2Sort.Width - 2;
  // buttons at the right edge: Rozplanuj, Edycja, Export, Import
  plan2Import.Left  := 2 + w - plan2Import.Width;
  plan2Export.Left  := plan2Import.Left - plan2Export.Width - 1;
  plan2Edit.Left    := plan2Export.Left - plan2Edit.Width - 1;
  plan2Run.Left     := plan2Edit.Left - plan2Run.Width - 1;
  plan2Report.Left  := plan2Run.Left - plan2Report.Width - 1;
  b := plan2Report.Width + plan2Run.Width + plan2Edit.Width + plan2Export.Width + plan2Import.Width + 6;
  plan2Scope.Width  := (w - b) div 2 - 1;
  plan2Status.Left  := 2 + (w - b) div 2 + 1;
  plan2Status.Width := (w - b) - (w - b) div 2 - 1;
end;

//"Export": the items of the list (as shown: filters, order) to an Excel file accepted by the import
procedure TFMain.plan2ExportClick(Sender: TObject);
var t : integer;
    ids : string;
begin
  ids := '';
  for t := 0 to plan2View.Count - 1 do ids := Merge(ids, TSplNodeInfo(plan2View[t]).Id, ',');
  SPL_ITEMSExportToExcel(ids);
end;

//"Import": the same as Plik | Pobierz dane z programu Excel | Plan studiów - asks for the file and imports it
procedure TFMain.plan2ImportClick(Sender: TObject);
begin
  if isIntegrated then begin
    SError('Poniewa¿ uruchomiono funkcje Zasilanie danymi innego systemu, ta funkcja nie jest dostêpna');
    exit;
  end;
  if FMassImport = nil then Application.CreateForm(TFMassImport, FMassImport);
  FMassImport.importType.ItemIndex := 5;   // Plan studiów
  FMassImport.DeletePlan.Checked := false;
  FMassImport.BitBtn3Click(nil);          // import (not a test run): file dialog, import, report
  plan2FillTree;
end;

//2026-11: a double click on an item of the list "Plan studiów": a small window - "Edycja rekordu" (the item in the window
//"Plan studiów") or "Rozplanuj" (the window "Rozplanuj" of the item). Not on the header and the column "Rozplanuj"
//(check box)
procedure TFMain.plan2ListDblClick(Sender: TObject);
var c, r : integer;
    pt : TPoint;
    info : TSplNodeInfo;
    id : ShortString;
    dlg : TForm;
    btn : TComponent;
    k, w : integer;
const names : array[0..2] of string = ('Yes', 'No', 'Cancel');
      caps  : array[0..2] of string = ('Edycja rekordu', 'Rozplanuj', 'Anuluj');
begin
  GetCursorPos(pt);
  pt := plan2List.ScreenToClient(pt);
  plan2List.MouseToCell(pt.X, pt.Y, c, r);
  if (r < 1) or (c = C_PLAN2_SCHEDULE_COL) then exit;
  info := plan2RowInfo(r);
  if info = nil then exit;
  dlg := CreateMessageDialog(info.SubName + ', ' + info.ForName + ' - ' + info.GroName +
                             iif(info.LecName <> '', ' (' + info.LecName + ')', '') + cr + cr + 'Co chcesz zrobiæ?',
                             mtConfirmation, [mbYes, mbNo, mbCancel]);
  try
    dlg.Caption := 'Plan studiów';
    for k := 0 to 2 do begin
      btn := dlg.FindComponent(names[k]);
      if btn is TButton then TButton(btn).Caption := caps[k];
    end;
    // "Edycja rekordu" does not fit - the button 10% wider, the next buttons (and the window if needed) moved right
    btn := dlg.FindComponent('Yes');
    if btn is TButton then begin
      w := Round(TButton(btn).Width * 0.1);
      TButton(btn).Width := TButton(btn).Width + w;
      for k := 1 to 2 do
        if dlg.FindComponent(names[k]) is TButton then
          TButton(dlg.FindComponent(names[k])).Left := TButton(dlg.FindComponent(names[k])).Left + w;
      if dlg.FindComponent('Cancel') is TButton then
        with TButton(dlg.FindComponent('Cancel')) do
          if Left + Width + 8 > dlg.ClientWidth then dlg.ClientWidth := Left + Width + 8;
    end;
    // fully scheduled item - "Rozplanuj" not active
    if (dlg.FindComponent('No') is TButton) and plan2Done(info) then TButton(dlg.FindComponent('No')).Enabled := false;
    case dlg.ShowModal of
      mrYes : begin
                id := info.Id;   // the list is filled again after the edit - info is not used then
                if SPL_ITEMSShowModalAsSingleRecord(AEdit, id) = mrOK then begin
                  plan2Dirty := true;
                  plan2FillTree;
                end;
              end;
      mrNo  : plan2Schedule(info);
    end;
  finally
    dlg.Free;
  end;
end;

//"Edycja": the window "Plan studiów" (UFBrowseSPL_ITEMS), then the list again (items may have been changed)
procedure TFMain.plan2EditClick(Sender: TObject);
begin
  SPL_ITEMSShowModalAsBrowser;
  plan2FillTree;
end;

//items of the periods overlapping the period of the grid: for the lecturer / group / room of the view, or all.
//Scheduled hours are calculated from the current classes (the same rules as spl_pkg.recalc, one query), so the list
//follows every change of classes (refreshPanels).
//period, view (tab, objects) and scope of the list
function TFMain.plan2Key : string;
begin
  result := conPeriod.Text+'|'+intToStr(TabViewType.TabIndex)+'|'+ConLecturer.Text+'|'+ConGroup.Text+'|'+
            conResCat0.Text+'|'+conResCat1.Text+'|'+iif(Assigned(plan2Scope), intToStr(plan2Scope.ItemIndex), '');
end;

procedure TFMain.plan2FillTree;
var ids, cond, dp, lec : string;
    info : TSplNodeInfo;
    t : integer;
begin
  if not Assigned(plan2List) then exit;
  plan2Dirty   := false;
  plan2LastKey := plan2Key;
  plan2Filling := true;
  try
    plan2View.Clear;
    plan2DragInfo := nil;
    for t := 0 to plan2Rows.Count - 1 do TSplNodeInfo(plan2Rows[t]).Free;
    plan2Rows.Clear;
  finally
    plan2Filling := false;
  end;
  if isBlank(conPeriod.Text) then begin plan2ShowList; exit; end;

  cond := '';
  if plan2Scope.ItemIndex = 1 then cond := '0=0'
  else
    Case TabViewType.TabIndex of
      0: begin
           ids := replace(ConLecturer.Text, ';', ',');
           //items without the lecturer: linked to the classes of the lecturer (as in the window "Plan studiów")
           if ids <> '' then cond := '(i.lec_id in ('+ids+') or (i.lec_id is null and exists (select 1 from spl_item_cla c, lec_cla lc where c.item_id = i.id and lc.cla_id = c.cla_id and lc.lec_id in ('+ids+'))))';
         end;
      1: begin
           ids := replace(ConGroup.Text, ';', ',');
           if ids <> '' then cond := 'i.gro_id in ('+ids+')';
         end;
      2, 3: begin
           if TabViewType.TabIndex = 2 then ids := replace(conResCat0.Text, ';', ',')
                                       else ids := replace(conResCat1.Text, ';', ',');
           if ids <> '' then cond := 'exists (select 1 from spl_item_cla c, rom_cla rc where c.item_id = i.id and rc.cla_id = c.cla_id and rc.rom_id in ('+ids+'))';
         end;
    end;
  if cond = '' then begin plan2ShowList; exit; end;
  dp := intToStr(StrToIntDef(dmodule.dbgetSystemParam('GRID_DECIMAL_PLACES', '4'), 4));

  Screen.Cursor := crHourGlass;
  try
    try
      dmodule.openSQL(fastQuery,
        'with it as (select i.id, i.per_id, i.gro_id, i.sub_id, i.for_id, i.lec_id, i.planned_hours, i.sort_order'+cr+
        '              from spl_items i, periods per, periods cur'+cr+
        '             where cur.id = '+conPeriod.Text+cr+
        '               and per.id = i.per_id and per.date_from <= cur.date_to and per.date_to >= cur.date_from'+cr+
        '               and '+cond+'),'+cr+
        '     h as (select it.id item_id, sum(round(nvl(cla.fill,100)/100 * nvl(g.duration,1), '+dp+')) hours'+cr+
        '             from it, periods per, classes cla, grids g'+cr+
        '            where per.id = it.per_id'+cr+
        '              and cla.day between per.date_from and per.date_to'+cr+
        '              and cla.hour <= nvl(per.hours_per_day, cla.hour)'+cr+
        '              and g.no = cla.hour'+cr+
        '              and cla.for_id = it.for_id'+cr+
        '              and (cla.sub_id = it.sub_id or exists (select 1 from str_elems se where se.parent_id = cla.sub_id and se.child_id = it.sub_id))'+cr+
        '              and exists (select 1 from gro_cla gc where gc.cla_id = cla.id and gc.gro_id = it.gro_id)'+cr+
        '              and (it.lec_id is null or exists (select 1 from lec_cla lc where lc.cla_id = cla.id and lc.lec_id = it.lec_id))'+cr+
        '            group by it.id)'+cr+
        'select it.id, it.lec_id, it.gro_id, it.sub_id, it.for_id, it.planned_hours, nvl(h.hours, 0) scheduled_now'+cr+
        '     , per.name per_dsp, sub.name sub_dsp, xfor.name for_dsp, gro.abbreviation gro_dsp'+cr+
        '     , trim(lec.last_name||'' ''||lec.first_name) lec_dsp'+cr+
        '  from it, h, periods per, subjects sub, forms xfor, groups gro, lecturers lec'+cr+
        ' where h.item_id (+) = it.id and per.id = it.per_id and sub.id = it.sub_id and xfor.id = it.for_id'+cr+
        '   and gro.id = it.gro_id and lec.id (+) = it.lec_id'+cr+
        '   and '+getWhereClause('groups', 'gro')+cr+
        ' order by it.sort_order, sub.name, xfor.name, gro.abbreviation, lec_dsp');
    except
      on E: Exception do begin SError('Plan studiów: ' + E.Message); exit; end;
    end;
    with fastQuery do begin
      first;
      while not Eof do begin
        info := TSplNodeInfo.Create;
        info.Id        := FieldByName('id').AsString;
        info.LecId     := FieldByName('lec_id').AsString;
        info.GroId     := FieldByName('gro_id').AsString;
        info.SubId     := FieldByName('sub_id').AsString;
        info.ForId     := FieldByName('for_id').AsString;
        info.PerName   := FieldByName('per_dsp').AsString;
        info.SubName   := FieldByName('sub_dsp').AsString;
        info.ForName   := FieldByName('for_dsp').AsString;
        info.GroName   := FieldByName('gro_dsp').AsString;
        info.LecName   := FieldByName('lec_dsp').AsString;
        info.Planned   := FieldByName('planned_hours').AsFloat;
        info.Scheduled := FieldByName('scheduled_now').AsFloat;
        info.Pos       := plan2Rows.Count;
        lec := info.LecName;
        info.Caption   := info.SubName + ', ' + info.ForName + ' - ' + info.GroName + iif(lec <> '', ', ' + lec, '');
        plan2Rows.Add(info);
        next;
      end;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  plan2ShowList;
end;

//rows of plan2Rows matching the search phrase and the status, sorted; the selected item stays selected
procedure TFMain.plan2ShowList;
var t, k, n, selRow : integer;
    info : TSplNodeInfo;
    phrases, txt : string;
    ok : boolean;
begin
  if not Assigned(plan2List) then exit;
  phrases := replacePolishChars(AnsiUppercase(Trim(plan2Search.Text)));
  plan2View.Clear;
  for t := 0 to plan2Rows.Count - 1 do begin
    info := TSplNodeInfo(plan2Rows[t]);
    Case plan2Status.ItemIndex of
      1: if info.Scheduled >= info.Planned then continue;
      2: if info.Scheduled <  info.Planned then continue;
    end;
    if phrases <> '' then begin
      // "Dowolna fraza": phrases separated by commas, any of them
      txt := replacePolishChars(AnsiUppercase(info.SubName+'#'+info.ForName+'#'+info.GroName+'#'+info.LecName+'#'+info.PerName));
      ok := false;
      n := WordCount(phrases, [',']);
      for k := 1 to n do
        if (Trim(ExtractWord(k, phrases, [','])) <> '') and (Pos(Trim(ExtractWord(k, phrases, [','])), txt) > 0) then begin ok := true; break; end;
      if not ok then continue;
    end;
    plan2View.Add(info);
  end;
  gPlan2SortCol  := plan2SortCol;
  gPlan2SortDesc := plan2SortDesc;
  plan2View.Sort(plan2CompareRows);
  selRow := -1;
  for t := 0 to plan2View.Count - 1 do
    if (selRow < 0) and Assigned(plan2SelIds) and (plan2SelIds.IndexOf(TSplNodeInfo(plan2View[t]).Id) >= 0) then selRow := t + 1;
  plan2Filling := true;
  try
    plan2List.RowCount := plan2View.Count + 1 + iif(plan2View.Count = 0, 1, 0);   // at least one row under the header
    if selRow > 0 then plan2List.Row := selRow;   // also scrolls the row into view
  finally
    plan2Filling := false;
  end;
  plan2List.Invalidate;
  if selRow > 0 then plan2SelectIds   // the rows read again - the names, the groups, the lecturers
  else if Assigned(plan2Sel) and (plan2Sel.Id <> '') then plan2SelectInfo(nil);   // not on the list any more
end;

procedure TFMain.plan2FilterChange(Sender: TObject);
begin
  plan2ShowList;
end;

procedure TFMain.plan2ScopeChange(Sender: TObject);
begin
  plan2FillTree;
end;

function TFMain.plan2RowInfo(ARow : integer) : TSplNodeInfo;
begin
  result := nil;
  if Assigned(plan2View) and (ARow >= 1) and (ARow <= plan2View.Count) then result := TSplNodeInfo(plan2View[ARow - 1]);
end;

//selection (keyboard, click): applied after a moment - one reload of the dots for quick changes
procedure TFMain.plan2ListSelectCell(Sender: TObject; ACol, ARow: Integer; var CanSelect: Boolean);
begin
  if plan2Filling then exit;
  if (GetKeyState(VK_CONTROL) < 0) or (GetKeyState(VK_SHIFT) < 0) then exit;   // more rows - plan2ListMouseDown
  if (GetKeyState(VK_LBUTTON) < 0) and (plan2SelIds.Count > 1) and Assigned(plan2RowInfo(ARow)) and
     (plan2SelIds.IndexOf(plan2RowInfo(ARow).Id) >= 0) then exit;   // plan2ListMouseDown / MouseUp
  plan2SelTimer.Enabled := false;
  plan2SelTimer.Enabled := true;
end;

procedure TFMain.plan2SelTimerTimer(Sender: TObject);
begin
  plan2SelTimer.Enabled := false;
  plan2SelectInfo(plan2RowInfo(plan2List.Row));
end;

//header: sort by the column (next click - descending); a row: select (drag after a move); empty space: deselect
procedure TFMain.plan2ListMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var c, r, t, k : integer;
    allChecked : boolean;
begin
  plan2DownRow := -1;
  plan2DownCol := -1;
  if Button <> mbLeft then exit;
  plan2List.MouseToCell(X, Y, c, r);
  if r = 0 then begin
    if c = C_PLAN2_SCHEDULE_COL then begin
      // all shown items checked - uncheck them, otherwise check all shown items
      // only the items to schedule (fully scheduled ones - not active)
      allChecked := true;
      for t := 0 to plan2View.Count - 1 do
        if not plan2Done(TSplNodeInfo(plan2View[t])) and (plan2Checked.IndexOf(TSplNodeInfo(plan2View[t]).Id) < 0) then begin
          allChecked := false; break;
        end;
      for t := 0 to plan2View.Count - 1 do
        if allChecked or plan2Done(TSplNodeInfo(plan2View[t])) then begin
          k := plan2Checked.IndexOf(TSplNodeInfo(plan2View[t]).Id);
          if k >= 0 then plan2Checked.Delete(k);
        end else plan2Checked.Add(TSplNodeInfo(plan2View[t]).Id);
      plan2List.Invalidate;
      exit;
    end;
    if c < 0 then exit;
    if c = plan2SortCol then plan2SortDesc := not plan2SortDesc
    else begin plan2SortCol := c; plan2SortDesc := false; end;
    plan2ApplySort;
    exit;
  end;
  if plan2RowInfo(r) = nil then begin
    plan2SelTimer.Enabled := false;
    plan2SelectInfo(nil);
    exit;
  end;
  plan2DownRow := r;
  plan2DownCol := c;
  plan2DownPt  := Point(X, Y);
  //Ctrl - the row added to / removed from the selection, Shift - the rows from the last clicked one
  if (c <> C_PLAN2_SCHEDULE_COL) and (Shift * [ssCtrl, ssShift] <> []) then begin
    plan2SelTimer.Enabled := false;
    plan2DownRow := -1;   // no drag
    if (ssShift in Shift) and (plan2SelAnchor > 0) then plan2ToggleRows(plan2SelAnchor, r, true)
    else begin
      plan2ToggleRows(r, r, plan2SelIds.IndexOf(plan2RowInfo(r).Id) < 0);
      plan2SelAnchor := r;
    end;
    exit;
  end;
  plan2SelAnchor := r;
  //a row of the selection of more items: the selection kept - dragging moves all of them (like Windows Explorer);
  //released without a drag - only this item (plan2ListMouseUp)
  plan2DownMulti := (c <> C_PLAN2_SCHEDULE_COL) and (plan2SelIds.Count > 1) and (plan2SelIds.IndexOf(plan2RowInfo(r).Id) >= 0);
  if plan2DownMulti then begin
    plan2SelTimer.Enabled := false;
    exit;
  end;
  if c <> C_PLAN2_SCHEDULE_COL then begin
    plan2SelTimer.Enabled := false;
    plan2SelTimer.Enabled := true;   // also a click on the row selected before (OnSelectCell is not fired then)
  end;
end;

procedure TFMain.plan2ListMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
begin
  if (plan2DownRow < 1) or not (ssLeft in Shift) then exit;
  if (Abs(X - plan2DownPt.X) < 5) and (Abs(Y - plan2DownPt.Y) < 5) then exit;
  plan2DragInfo := plan2RowInfo(plan2DownRow);
  plan2DownRow := -1;
  if plan2DragInfo = nil then exit;
  plan2SelTimer.Enabled := false;
  if plan2SelIds.IndexOf(plan2DragInfo.Id) < 0 then plan2SelectInfo(plan2DragInfo);   // a selected row - all selected items
  plan2List.BeginDrag(true);   // GridPlan2DragOver / GridPlan2DragDrop
end;

//"Rozplanuj" - a click (press and release on the same cell) checks / unchecks the item
procedure TFMain.plan2ListMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var c, r, k : integer;
    info : TSplNodeInfo;
begin
  //pressed on a row of the selection of more items and released without a drag (a drag: plan2DownRow = -1) - this item only
  if (Button = mbLeft) and plan2DownMulti then begin
    plan2DownMulti := false;
    plan2List.MouseToCell(X, Y, c, r);
    if (plan2DownRow > 0) and (r = plan2DownRow) then begin
      plan2DownRow := -1;
      plan2SelectInfo(plan2RowInfo(r));
      plan2List.Invalidate;
    end;
    exit;
  end;
  if (Button <> mbLeft) or (plan2DownCol <> C_PLAN2_SCHEDULE_COL) then exit;
  plan2List.MouseToCell(X, Y, c, r);
  if (c <> plan2DownCol) or (r <> plan2DownRow) then exit;
  plan2DownRow := -1;
  plan2DownCol := -1;
  info := plan2RowInfo(r);
  if (info = nil) or plan2Done(info) then exit;   // fully scheduled - the check box not active
  k := plan2Checked.IndexOf(info.Id);
  if k >= 0 then plan2Checked.Delete(k) else plan2Checked.Add(info.Id);
  plan2List.Invalidate;
end;

//"Rozplanuj": the window "Rozplanuj" one after another for the checked items shown in the list, in the order of the plan
//(spl_pkg.order_items: Kolejnosc, ...); the settings of the window are kept for the next item
procedure TFMain.plan2RunClick(Sender: TObject);
var t, n, added : integer;
    ids, viewRom, mode : string;
    items : TStringList;
    dlg : TForm;
    btn : TComponent;

  //more items: in the order of the plan or the most difficult first (spl_pkg.item_difficulty); '' - cancelled
  function askOrder : string;
  var k, w : integer;
  const names : array[0..3] of string = ('Yes', 'No', 'All', 'Cancel');
        caps  : array[0..3] of string = ('Kolejnoœæ planu', 'Najtrudniejsze najpierw', 'Razem (równolegle)', 'Anuluj');
  begin
    result := '';
    dlg := CreateMessageDialog('Rozplanowanie ' + intToStr(n) + ' pozycji - w jakiej kolejnoœci?' + cr + cr +
                               'Kolejnoœæ planu - wed³ug pola Kolejnoœæ.' + cr +
                               'Najtrudniejsze najpierw - pozycje z najmniejsz¹ liczb¹ wolnych terminów grupy i wyk³adowcy' + cr +
                               'w stosunku do godzin do zaplanowania (one maj¹ najmniej mo¿liwoœci).' + cr +
                               'Razem (równolegle) - wszystkie w tych samych terminach, np. laboratoria podgrup: grupy i wyk³adowcy' + cr +
                               'wolni, ka¿da pozycja w innej sali.',
                               mtConfirmation, [mbYes, mbNo, mbAll, mbCancel]);
    try
      dlg.Caption := 'Rozplanuj';
      w := 0;
      for k := 0 to 3 do begin
        btn := dlg.FindComponent(names[k]);
        if btn is TButton then begin
          TButton(btn).Caption := caps[k];
          TButton(btn).Width := iif(k = 3, 80, 150);
          TButton(btn).Left := 12 + w;
          w := w + TButton(btn).Width + 8;
        end;
      end;
      if dlg.ClientWidth < w + 16 then dlg.ClientWidth := w + 16;
      case dlg.ShowModal of
        mrYes : result := 'PLAN';
        mrNo  : result := 'HARD';
        mrAll : result := 'TOGETHER';
      end;
    finally
      dlg.Free;
    end;
  end;

begin
  ids := '';
  for t := 0 to plan2View.Count - 1 do
    if (plan2Checked.IndexOf(TSplNodeInfo(plan2View[t]).Id) >= 0) and not plan2Done(TSplNodeInfo(plan2View[t])) then
      ids := Merge(ids, TSplNodeInfo(plan2View[t]).Id, ',');
  if ids = '' then begin
    SError('Zaznacz pozycje planu w kolumnie "Rozplanuj" (klikniêcie w nag³ówek kolumny zaznacza wszystkie)');
    exit;
  end;
  n := WordCount(ids, [',']);
  mode := 'PLAN';
  if n > 1 then mode := askOrder;
  if mode = '' then exit;
  viewRom := '';
  if TabViewType.TabIndex = 2 then viewRom := ExtractWord(1, conResCat0.Text, [';']);
  items := TStringList.Create;
  try
    Screen.Cursor := crHourGlass;
    try
      items.CommaText := DModule.SingleValue('select spl_pkg.order_items('''+ids+''', '''+iif(mode = 'TOGETHER', 'PLAN', mode)+''') from dual');
    finally
      Screen.Cursor := crDefault;
    end;
    if mode = 'TOGETHER' then added := SPL_ITEMSScheduleTogether(items, ExtractWord(1, ConLecturer.Text, [';']), viewRom)
                         else added := SPL_ITEMSScheduleSeq(items, ExtractWord(1, ConLecturer.Text, [';']), viewRom);
    if added > 0 then begin
      plan2Dirty := true;
      DeepRefreshImmediate('plan2Run');   // new classes in the grid, the list and "Podsumowanie godzin"
    end;
  finally
    items.Free;
  end;
end;

//2026-11: window "Sugestie: mniej okienek grup": "Raport" - spl_pkg.gap_suggestions for the semester (a week - its
//semester) and the groups chosen in the main window or all groups of the period -> HTML in the documents folder (read in
//parts, report_chunk); "Zmieñ rozk³ad zgodnie z sugestiami" - the moves of that report (spl_pkg.gap_moves_prepare), active
//after "Raport" only when the planner may make all of them: the owner of all classes moved (only the owner of a class may
//change it), the permissions to insert / delete classes and to their lecturers, groups, rooms
type
  TGapSugDlg = class(TForm)
  private
    RGroups : TRadioGroup;
    LInfo, LStatus : TLabel;
    BReport, BApply, BClose : TButton;
    perId, groSel : string;
    moves : TStringList;    // 'suggestion;class id;yyyymmdd;row from;row to' (in the order of the report)
    nSug  : integer;
    procedure ReportClick(Sender : TObject);
    procedure ApplyClick(Sender : TObject);
    procedure GroupsClick(Sender : TObject);
    function  groIds : string;
    procedure setStatus(const msg : string; good : boolean);
    function  readChunks(len : integer) : WideString;
    function  moveClass(const cid, day : string; rowFrom, rowTo : integer; var err : string) : boolean;
  public
    constructor CreateDlg(AOwner : TComponent; const aPerId, aGroSel : string);
    destructor Destroy; override;
  end;

constructor TGapSugDlg.CreateDlg(AOwner : TComponent; const aPerId, aGroSel : string);
begin
  inherited CreateNew(AOwner);
  perId  := aPerId;
  groSel := aGroSel;
  moves  := TStringList.Create;
  Caption      := 'Sugestie: mniej okienek grup';
  BorderStyle  := bsDialog;
  Position     := poOwnerFormCenter;
  ClientWidth  := 540;
  ClientHeight := 262;
  LInfo := TLabel.Create(self);
  with LInfo do begin
    Parent := self; Left := 12; Top := 10; Width := 516; Height := 44; AutoSize := false; WordWrap := true;
    Caption := 'Raport wskazuje zajêcia, które mo¿na przenieœæ na wolne kratki tego samego dnia, aby grupy i ich wyk³adowcy ' +
               'mieli mniej okienek. Najpierw utwórz raport i przejrzyj sugestie - potem mo¿esz zmieniæ rozk³ad zgodnie z nimi.';
  end;
  RGroups := TRadioGroup.Create(self);
  with RGroups do begin
    Parent := self; Left := 12; Top := 58; Width := 516; Height := 62; Caption := ' Grupy ';
    if groSel <> '' then Items.Add('Wybrane w oknie g³ównym');
    Items.Add('Wszystkie grupy okresu (mo¿e potrwaæ d³u¿ej)');
    ItemIndex := 0;
    OnClick := GroupsClick;
  end;
  LStatus := TLabel.Create(self);
  with LStatus do begin
    Parent := self; Left := 12; Top := 128; Width := 516; Height := 84; AutoSize := false; WordWrap := true;
  end;
  BReport := TButton.Create(self);
  with BReport do begin
    Parent := self; Left := 12; Top := 224; Width := 110; Height := 27; Caption := 'Raport'; Default := true;
    OnClick := ReportClick;
  end;
  BApply := TButton.Create(self);
  with BApply do begin
    Parent := self; Left := 130; Top := 224; Width := 250; Height := 27; Caption := 'Zmieñ rozk³ad zgodnie z sugestiami';
    Enabled := false; OnClick := ApplyClick;
  end;
  BClose := TButton.Create(self);
  with BClose do begin
    Parent := self; Left := 438; Top := 224; Width := 90; Height := 27; Caption := 'Zamknij';
    Cancel := true; ModalResult := mrCancel;
  end;
  setStatus('Utwórz raport. Przycisk "Zmieñ rozk³ad zgodnie z sugestiami" bêdzie aktywny po utworzeniu raportu, jeœli mo¿esz ' +
            'wprowadziæ wszystkie sugerowane zmiany (tylko w³aœciciel zajêæ mo¿e je zmieniaæ).', true);
end;

destructor TGapSugDlg.Destroy;
begin
  moves.Free;
  inherited;
end;

function TGapSugDlg.groIds : string;
begin
  if (groSel <> '') and (RGroups.ItemIndex = 0) then result := replace(groSel, ';', ',') else result := '';
end;

procedure TGapSugDlg.setStatus(const msg : string; good : boolean);
begin
  LStatus.Caption := msg;
  if good then LStatus.Font.Color := clWindowText else LStatus.Font.Color := clMaroon;
end;

//other groups - the report again (the moves belong to the report)
procedure TGapSugDlg.GroupsClick(Sender : TObject);
begin
  if not BApply.Enabled then exit;
  BApply.Enabled := false;
  moves.Clear;
  setStatus('Zmieniono wybór grup - utwórz raport ponownie.', true);
end;

//the text prepared in the session (spl_pkg.*_prepare) in parts of 1000 characters
function TGapSugDlg.readChunks(len : integer) : WideString;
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

procedure TGapSugDlg.ReportClick(Sender : TObject);
var fileName, txt, owners, o, notOwned, plaId : string;
    len, t, noPerm : integer;
    html : WideString;
    sugs : TStringList;
begin
  fileName := uutilityParent.ApplicationDocumentsPath + 'Sugestie_okienka.html';
  if not CanOverwriteFile(fileName) then exit;
  BApply.Enabled := false;
  moves.Clear;
  nSug := 0;
  Screen.Cursor := crHourGlass;
  progressBegin(10, 'Sugestie: analiza okienek grup');
  try
    len := StrToIntDef(DModule.SingleValue('select spl_pkg.gap_suggestions_prepare('+perId+', '+
             iif(groIds = '', 'null', ''''+groIds+'''')+') from dual'), 0);
    progressSet(70, 'Sugestie: tworzenie raportu');
    html := readChunks(len);
    progressSet(85);
    with TStringList.Create do try Text := UTF8Encode(html); SaveToFile(fileName); finally Free; end;
    // the moves of this report
    len := StrToIntDef(DModule.SingleValue('select spl_pkg.gap_moves_prepare from dual'), 0);
    txt := readChunks(len);
    sugs := TStringList.Create;
    try
      //only the whole moves: 'suggestion;class id;yyyymmdd;row from;row to' (numbers) - the rest of the text (e.g. spaces,
      //an end of line after the last '|') is not a move
      for t := 1 to WordCount(txt, ['|']) do begin
        o := Trim(ExtractWord(t, txt, ['|']));
        if (WordCount(o, [';']) <> 5) or (StrToIntDef(ExtractWord(1, o, [';']), -1) < 0) or
           (StrToIntDef(ExtractWord(4, o, [';']), -1) < 0) or (StrToIntDef(ExtractWord(5, o, [';']), -1) < 0) then continue;
        moves.Add(o);
        if sugs.IndexOf(ExtractWord(1, o, [';'])) < 0 then sugs.Add(ExtractWord(1, o, [';']));
      end;
      nSug := sugs.Count;
    finally
      sugs.Free;
    end;
    // may the planner make all of them
    notOwned := '';
    noPerm := 0;
    if moves.Count > 0 then begin
      owners := DModule.SingleValue('select spl_pkg.gap_moves_owners from dual');
      for t := 1 to WordCount(owners, ['|']) do begin
        o := Trim(ExtractWord(t, owners, ['|']));
        if (o <> '') and (o <> '-') and not isOwner(o) then notOwned := Merge(notOwned, o, ', ');
      end;
      plaId := FMain.getUserOrRoleID;
      noPerm := StrToIntDef(DModule.SingleValue('select spl_pkg.gap_moves_noperm('+NVL(plaId, '-1')+') from dual'), 0);
    end;
  finally
    progressEnd;
    Screen.Cursor := crDefault;
  end;
  ExecuteFile(fileName, '', '', SW_SHOWMAXIMIZED);
  if moves.Count = 0 then begin
    setStatus('Brak sugestii - nie ma czego zmieniaæ.', true);
    exit;
  end;
  txt := 'Sugestii: ' + IntToStr(nSug) + ', zajêæ do przeniesienia: ' + IntToStr(moves.Count) + '.';
  if not (UUtilityParent.CanInsert and UUtilityParent.CanDelete) then
    setStatus(txt + cr + 'Nie mo¿esz zmieniæ rozk³adu automatycznie: nie masz uprawnieñ do dodawania i usuwania zajêæ.', false)
  else if notOwned <> '' then
    setStatus(txt + cr + 'Nie mo¿esz zmieniæ rozk³adu automatycznie: czêœæ przenoszonych zajêæ nale¿y do innych planistów (' +
              notOwned + '). Tylko w³aœciciel zajêæ mo¿e je zmieniaæ. Wybierz grupy, których zajêcia s¹ Twoje, albo przenieœ zajêcia rêcznie.', false)
  else if noPerm > 0 then
    setStatus(txt + cr + 'Nie mo¿esz zmieniæ rozk³adu automatycznie: do ' + IntToStr(noPerm) + ' przenoszonych zajêæ nie masz ' +
              'uprawnieñ do planowania (wyk³adowca, grupa lub sala).', false)
  else begin
    BApply.Enabled := true;
    setStatus(txt + cr + 'Mo¿esz zmieniæ rozk³ad zgodnie z sugestiami z raportu.', true);
  end;
end;

//one class to the row rowTo of its day (like moving it in the grid: delete + insert, the same checks). The class at the
//place of the report, the owner, no conflict (canInsertClass), deleted indeed (planner_utils.delete_class may skip it
//without an error - no permission to the subject), inserted indeed (planner_utils_ext.before_insert_classes may skip it
//without an error - the rules of the school)
function TGapSugDlg.moveClass(const cid, day : string; rowFrom, rowTo : integer; var err : string) : boolean;
var status : integer;
    oldClass, newClass : TClass_;
    pttCombIds, gro1, cntSql, msg : string;
    before : integer;
begin
  result := false;
  DBGetClassByClassId(cid, status, oldClass);
  if status <> ClassFound then begin err := 'zajêcia nie istniej¹ (zmienione po utworzeniu raportu)'; exit; end;
  if (oldClass.hour <> rowFrom) or (FormatDateTime('yyyymmdd', TimeStampToDateTime(oldClass.day)) <> day) then begin
    err := 'zajêcia zmienione po utworzeniu raportu'; exit;
  end;
  if (oldClass.owner <> '') and not isOwner(oldClass.owner) then begin err := 'zajêcia u¿ytkownika ' + oldClass.owner; exit; end;
  newClass := oldClass;
  newClass.hour := rowTo;
  if not isOwnerSupervisor(newClass.owner) then newClass.owner := upperCase(dm.UserName);   // like moving in the grid
  pttCombIds := DModule.SingleValue('select tt_planner.get_tt_cla('+cid+') from dual');
  gro1 := ExtractWord(1, newClass.calc_gro_ids, [';', ',']);
  cntSql := 'select count(*) from gro_cla where gro_id = ' + NVL(gro1, '0') + ' and day = to_date(''' + day +
            ''', ''yyyymmdd'') and hour = ' + IntToStr(rowTo);
  before := StrToIntDef(DModule.SingleValue(cntSql), 0);
  if not canInsertClass(newClass, newClass.id, msg) then begin err := msg; exit; end;
  if not deleteClass(oldClass, -1) then begin err := 'nie mo¿na usun¹æ zajêæ z poprzedniego terminu'; exit; end;
  if StrToIntDef(DModule.SingleValue('select count(*) from classes where id = ' + cid), 0) > 0 then begin
    err := 'nie mo¿na usun¹æ zajêæ z poprzedniego terminu (uprawnienia do przedmiotu)'; exit;
  end;
  if not planner_utils_insert_classes(newClass, pttCombIds, newClass.id, true) then begin err := 'nie mo¿na wstawiæ zajêæ'; exit; end;
  if (gro1 <> '') and (StrToIntDef(DModule.SingleValue(cntSql), 0) <= before) then begin
    err := 'odrzucone przez regu³y uczelni (planner_utils_ext)'; exit;
  end;
  result := true;
end;

//all suggestions one by one (they were found one after another - each on the timetable with the ones before it made).
//Each suggestion (all its classes) saved alone (commit); a suggestion not possible - undone (rollback) and reported, the
//next ones go on (the database checks each class: no conflict is possible)
procedure TGapSugDlg.ApplyClick(Sender : TObject);
var i, j, k, first, last, okSug, okCla, failSug : integer;
    seq, err, errs, day : string;
    ok, autoSaverWasEnabled : boolean;
    function f(row, col : integer) : string; begin result := ExtractWord(col, moves[row], [';']); end;
begin
  if askPL('Przenieœæ ' + IntToStr(moves.Count) + ' zajêæ zgodnie z ' + IntToStr(nSug) + ' sugestiami z raportu?' + cr + cr +
            'Ka¿da sugestia jest zapisywana w bazie danych od razu po wprowadzeniu - tych zmian nie mo¿na cofn¹æ przyciskiem Cofnij. ' +
            'Sugestii, której nie da siê wprowadziæ (np. ktoœ zmieni³ rozk³ad po utworzeniu raportu), program nie wprowadza i podaje j¹ na liœcie.',
            [mbYes, mbNo]) <> mrYes then exit;
  BApply.Enabled := false;
  okSug := 0; okCla := 0; failSug := 0; errs := '';
  dmodule.CommitTrans;
  autoSaverWasEnabled := FMain.AutoSaver.Enabled;
  FMain.AutoSaver.Enabled := false;
  suppressedDeleteClassOwners := '';
  raiseException := true;
  Screen.Cursor := crHourGlass;
  progressBegin(0, 'Sugestie: przenoszenie zajêæ');
  try
    i := 0;
    while i < moves.Count do begin
      progressSet(round(i * 100 / moves.Count));
      seq := f(i, 1);
      first := i;
      while (i < moves.Count) and (f(i, 1) = seq) do inc(i);
      last := i - 1;
      day := f(first, 3);
      ok := true; err := '';
      try
        // the classes moved down - the last one first, moved up - the first one first (the cells of the others free)
        for k := 0 to last - first do begin
          if StrToInt(f(first, 5)) > StrToInt(f(first, 4)) then j := last - k else j := first + k;
          if not moveClass(f(j, 2), day, StrToInt(f(j, 4)), StrToInt(f(j, 5)), err) then begin ok := false; break; end;
        end;
      except
        on E : Exception do begin ok := false; err := Trim(Copy(E.Message, 1, 200)); end;
      end;
      if ok then begin
        dmodule.CommitTrans;
        inc(okSug); inc(okCla, last - first + 1);
      end else begin
        dmodule.RollbackTrans;
        inc(failSug);
        if failSug <= 15 then
          errs := errs + cr + Copy(day, 7, 2) + '.' + Copy(day, 5, 2) + ', kratki ' + f(first, 4) + '-' + f(last, 4) +
                  ' na ' + f(first, 5) + '-' + f(last, 5) + ': ' + err;
      end;
    end;
  finally
    progressEnd;
    raiseException := false;
    FMain.AutoSaver.Enabled := autoSaverWasEnabled;
    Screen.Cursor := crDefault;
  end;
  moves.Clear;
  FMain.DeepRefreshImmediate('gapSuggestions');
  setStatus('Wprowadzono sugestii: ' + IntToStr(okSug) + ' z ' + IntToStr(nSug) + ' (przeniesiono zajêæ: ' + IntToStr(okCla) + ').' +
            iif(failSug > 0, ' Nie wprowadzono: ' + IntToStr(failSug) + '.', '') +
            ' Utwórz raport ponownie, aby zobaczyæ kolejne sugestie.', failSug = 0);
  if failSug = 0 then
    Info('Wprowadzono wszystkie sugestie: ' + IntToStr(okSug) + ' (przeniesiono zajêæ: ' + IntToStr(okCla) + ').')
  else
    SError('Wprowadzono sugestii: ' + IntToStr(okSug) + ' z ' + IntToStr(nSug) + ' (przeniesiono zajêæ: ' + IntToStr(okCla) + ').' + cr +
           'Nie wprowadzono: ' + IntToStr(failSug) + ' (te zajêcia zosta³y w poprzednich terminach):' + errs + iif(failSug > 15, cr + '...', ''));
end;

procedure TFMain.mmGapSuggestionsClick(Sender: TObject);
var perId : string;
    dlg : TGapSugDlg;
begin
  if isBlank(conPeriod.Text) then begin SError('Wybierz okres'); exit; end;
  if not DbObjectsReady('SPL_PKG') then exit;
  perId := NVL(DModule.SingleValue('select sub_period_parent from periods where id = '+conPeriod.Text), conPeriod.Text);
  dlg := TGapSugDlg.CreateDlg(self, perId, iif(TabViewType.TabIndex = 1, Trim(ConGroup.Text), ''));
  try
    dlg.ShowModal;
  finally
    dlg.Free;
  end;
end;

//"Uzupe³nij tematy zajêæ": the semester of the period (a week - its semester); the groups chosen in the main window
//(the timetable of groups) - the list of subjects can be limited to theirs
procedure TFMain.mmTopicsFillClick(Sender: TObject);
var perId : string;
begin
  if isBlank(conPeriod.Text) then begin SError('Wybierz okres'); exit; end;
  if not DbObjectsReady('SPL_PKG,SUB_TOPICS') then exit;
  perId := NVL(DModule.SingleValue('select sub_period_parent from periods where id = '+conPeriod.Text), conPeriod.Text);
  SubTopicsFill(perId, iif(TabViewType.TabIndex = 1, Trim(ConGroup.Text), ''));
end;

//the toolbar buttons after SpeedButton5: "Sugestie: mniej okienek grup" - with the timetable of groups (aTab = 1;
//2026-12: not only with Plan2 - the report uses the classes only); "Uzupe³nij tematy zajêæ" - with a timetable shown (aTab >= 0); BUndo and BCloseApp after them
procedure TFMain.gapSugButtonSync(aTab : integer);
var btn, btnT : TSpeedButton;
    x : integer;
    procedure drawTopicsGlyph(g : TBitmap);
    var i : integer;
    begin
      g.Width := 32; g.Height := 32;
      with g.Canvas do begin
        Brush.Color := clWhite; FillRect(Rect(0, 0, 32, 32));
        // a sheet: numbered topics
        Pen.Color := clGray; Pen.Width := 1; Brush.Color := clWhite;
        Rectangle(2, 2, 30, 30);
        Font.Name := 'Small Fonts'; Font.Size := 6; Font.Style := [fsBold]; Font.Color := $00B5752F;
        Brush.Style := bsClear;
        for i := 0 to 2 do TextOut(5, 4 + i * 8, IntToStr(i + 1));
        Brush.Style := bsSolid;
        Pen.Color := $00808080; Brush.Color := $00A0A0A0;
        for i := 0 to 2 do Rectangle(12, 7 + i * 8, 27 - (i mod 2) * 4, 10 + i * 8);
      end;
    end;
    procedure drawGlyph(g : TBitmap);
    var i : integer;
    begin
      g.Width := 32; g.Height := 32;
      with g.Canvas do begin
        Brush.Color := clWhite; FillRect(Rect(0, 0, 32, 32));
        Pen.Width := 1;
        // a column of cells: classes and a gap
        for i := 0 to 4 do
          if i = 2 then begin
            Pen.Color := clGray; Brush.Style := bsClear; Rectangle(3, 3 + i * 6, 18, 8 + i * 6); Brush.Style := bsSolid;
          end else begin
            Pen.Color := $00B5752F; Brush.Color := $00D9A55C; Rectangle(3, 3 + i * 6, 18, 8 + i * 6);
          end;
        // an arrow: the last class into the gap
        Pen.Color := $0028A745; Pen.Width := 2;
        MoveTo(19, 27); LineTo(27, 27); LineTo(27, 17); LineTo(23, 17);
        Pen.Width := 1; Brush.Color := $0028A745;
        Polygon([Point(19, 17), Point(23, 13), Point(23, 21)]);
      end;
    end;
begin
  btn := TSpeedButton(FindComponent('BGapSug'));
  if btn = nil then begin
    btn := TSpeedButton.Create(self);
    btn.Name     := 'BGapSug';
    btn.Parent   := SpeedButton5.Parent;
    btn.Top      := SpeedButton5.Top;
    btn.Width    := SpeedButton5.Width;
    btn.Height   := SpeedButton5.Height;
    btn.Flat     := true;
    btn.Hint     := 'Sugestie: mniej okienek grup';
    btn.ShowHint := true;
    btn.Visible  := false;
    btn.OnClick  := mmGapSuggestionsClick;
    drawGlyph(btn.Glyph);
  end;
  btn.Visible := aTab = 1;
  btnT := TSpeedButton(FindComponent('BTopicsFill'));
  if btnT = nil then begin
    btnT := TSpeedButton.Create(self);
    btnT.Name     := 'BTopicsFill';
    btnT.Parent   := SpeedButton5.Parent;
    btnT.Top      := SpeedButton5.Top;
    btnT.Width    := SpeedButton5.Width;
    btnT.Height   := SpeedButton5.Height;
    btnT.Flat     := true;
    btnT.Hint     := 'Uzupe³nij tematy zajêæ (z listy tematów przedmiotu do pola opisu zajêæ "Temat zajêæ" - Opis 3)';
    btnT.ShowHint := true;
    btnT.Visible  := false;
    btnT.OnClick  := mmTopicsFillClick;
    drawTopicsGlyph(btnT.Glyph);
  end;
  btnT.Visible := aTab >= 0;
  x := SpeedButton5.Left + SpeedButton5.Width + 2;
  btn.Left := x;
  if btn.Visible then x := x + btn.Width + 2;
  btnT.Left := x;
  if btnT.Visible then x := x + btnT.Width + 2;
  BUndo.Left := x;
  BCloseApp.Left := x + BUndo.Width + 4;
end;

//"Raport": spl_pkg.quality_report of the groups of the items shown in the list -> HTML in the documents folder.
//The report is read in parts of 1000 characters (spl_pkg.quality_report_prepare / report_chunk, varchar2) - reading
//the CLOB through ADO raised "Multiple-step operation generated errors"
procedure TFMain.plan2ReportClick(Sender: TObject);
var t, len, off : integer;
    ids, fileName : string;
    html : WideString;
begin
  ids := '';
  for t := 0 to plan2View.Count - 1 do ids := Merge(ids, TSplNodeInfo(plan2View[t]).Id, ',');
  if ids = '' then begin SError('Lista planu jest pusta'); exit; end;
  if Length(ids) > 3900 then begin SError('Za du¿o pozycji na liœcie - zawêŸ listê (wyszukiwanie, filtry) i spróbuj ponownie'); exit; end;
  fileName := uutilityParent.ApplicationDocumentsPath + 'Plan_studiow_raport.html';
  if not CanOverwriteFile(fileName) then exit;
  Screen.Cursor := crHourGlass;
  try
    len := StrToIntDef(DModule.SingleValue('select spl_pkg.quality_report_prepare('''+ids+''') from dual'), 0);
    html := '';
    off := 1;
    while off <= len do begin
      DModule.SingleValue('select spl_pkg.report_chunk('+intToStr(off)+') from dual');
      if not DModule.QWork.Fields[0].IsNull then html := html + DModule.QWork.Fields[0].Value;
      off := off + 1000;
    end;
    with TStringList.Create do try Text := UTF8Encode(html); SaveToFile(fileName); finally Free; end;
  finally
    Screen.Cursor := crDefault;
  end;
  ExecuteFile(fileName, '', '', SW_SHOWMAXIMIZED);
end;

//the window "Rozplanuj" for the item (every row; a planned item - the window says so)
procedure TFMain.plan2Schedule(info : TSplNodeInfo);
var viewRom : string;
begin
  if info = nil then exit;
  viewRom := '';
  if TabViewType.TabIndex = 2 then viewRom := ExtractWord(1, conResCat0.Text, [';']);
  if SPL_ITEMSSchedule(info.Id, ExtractWord(1, ConLecturer.Text, [';']), viewRom) > 0 then begin
    plan2Dirty := true;
    DeepRefreshImmediate('plan2Schedule');   // new classes in the grid, the list and "Podsumowanie godzin"
  end;
end;

//"Sortuj" list
procedure TFMain.plan2SortChange(Sender: TObject);
begin
  if plan2Sort.ItemIndex < 0 then exit;
  plan2SortCol  := C_PLAN2_SORT_COL[plan2Sort.ItemIndex];
  plan2SortDesc := C_PLAN2_SORT_DESC[plan2Sort.ItemIndex];
  plan2ApplySort;
end;

//sorts the list; the header of the sorted column and the "Sortuj" list show the order
procedure TFMain.plan2ApplySort;
var t : integer;
    ev : TNotifyEvent;
begin
  for t := 0 to High(C_PLAN2_SORT_COL) do
    if C_PLAN2_SORT_COL[t] = plan2SortCol then begin
      ev := plan2Sort.OnChange;
      plan2Sort.OnChange := nil;
      plan2Sort.ItemIndex := t;
      plan2Sort.OnChange := ev;
      break;
    end;
  plan2ShowList;   // sorted (plan2SortCol = -1: order of the plan)
end;

//cells: header (sorted column: (A-Z) / (Z-A)), planned: normal, scheduled: grey, more than planned: red,
//the selected item: highlighted, "Rozplanuj" - a check box
procedure TFMain.plan2ListDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect; State: TGridDrawState);
var cv : TCanvas;
    cb : TRect;
    info : TSplNodeInfo;
    txt : string;
    sel : boolean;
    st : TFontStyles;
    x : integer;
begin
  cv := plan2List.Canvas;
  info := nil;
  if ARow = 0 then begin
    cv.Brush.Color := clBtnFace;
    cv.Font.Color  := clBtnText;
    st := [];
    txt := C_PLAN2_COLS[ACol] + iif(ACol = plan2SortCol, iif(plan2SortDesc, ' (Z-A)', ' (A-Z)'), '');
  end else begin
    info := plan2RowInfo(ARow);
    sel  := Assigned(info) and Assigned(plan2SelIds) and (plan2SelIds.IndexOf(info.Id) >= 0);
    if sel then cv.Brush.Color := clHighlight else cv.Brush.Color := clWindow;
    st := [];
    txt := '';
    if Assigned(info) then begin
      Case ACol of
        0: txt := info.SubName;
        1: txt := info.ForName;
        2: txt := info.GroName;
        3: txt := info.LecName;
        4: txt := FormatFloat('0.##', info.Scheduled) + ' / ' + FormatFloat('0.##', info.Planned);
        5: txt := info.PerName;
      end;
      if sel then cv.Font.Color := clHighlightText
      else if info.Scheduled > info.Planned then cv.Font.Color := clRed
      else if info.Scheduled >= info.Planned then cv.Font.Color := clGray
      else cv.Font.Color := clWindowText;
    end;
  end;
  if cv.Font.Style <> st then cv.Font.Style := st;   // a new font only when the style changes
  cv.FillRect(Rect);
  // "Rozplanuj": a check box in the middle of the cell
  if (ACol = C_PLAN2_SCHEDULE_COL) and (ARow > 0) then begin
    if info = nil then exit;
    cb.Left   := (Rect.Left + Rect.Right) div 2 - 7;
    cb.Top    := (Rect.Top + Rect.Bottom) div 2 - 7;
    cb.Right  := cb.Left + 14;
    cb.Bottom := cb.Top + 14;
    if plan2Done(info) then DrawFrameControl(cv.Handle, cb, DFC_BUTTON, DFCS_BUTTONCHECK or DFCS_FLAT or DFCS_INACTIVE)
    else if plan2Checked.IndexOf(info.Id) >= 0 then DrawFrameControl(cv.Handle, cb, DFC_BUTTON, DFCS_BUTTONCHECK or DFCS_FLAT or DFCS_CHECKED)
    else DrawFrameControl(cv.Handle, cb, DFC_BUTTON, DFCS_BUTTONCHECK or DFCS_FLAT);
    exit;
  end;
  x := Rect.Left + 3;
  if (ACol = 4) and (ARow > 0) then x := Rect.Right - 3 - cv.TextWidth(txt);
  cv.TextRect(Rect, x, Rect.Top + 2, txt);
end;

procedure TFMain.GridPlan2DragOver(Sender, Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean);
var c, r : integer;
begin
  Accept := false;
  if (not Assigned(plan2List)) or (Source <> plan2List) or (not plan2Active) or (plan2DragInfo = nil) then exit;
  if TabViewType.TabIndex >= 4 then exit;
  Grid.MouseToCell(X, Y, c, r);
  Accept := (c >= Grid.FixedCols) and (r >= Grid.FixedRows);
end;

//drop onto a cell: new class of the item in this cell (onto the selected area - in all selected cells)
procedure TFMain.GridPlan2DragDrop(Sender, Source: TObject; X, Y: Integer);
var c, r : integer;
    sel : TGridRect;
begin
  if (not Assigned(plan2List)) or (Source <> plan2List) or (not plan2Active) or (plan2DragInfo = nil) then exit;
  Grid.MouseToCell(X, Y, c, r);
  if (c < Grid.FixedCols) or (r < Grid.FixedRows) then exit;
  plan2SelTimer.Enabled := false;
  if plan2SelIds.IndexOf(plan2DragInfo.Id) < 0 then plan2SelectInfo(plan2DragInfo);
  if not plan2Selected then exit;
  if not canInsert then begin SError('Brak uprawnieñ do dodawania zajêæ'); exit; end;
  with Grid.Selection do
    if not ((c >= Left) and (c <= Right) and (r >= Top) and (r <= Bottom)) then begin
      sel.Left := c; sel.Right := c; sel.Top := r; sel.Bottom := r;
      Grid.Selection := sel;
    end;
  if Grid.CanFocus then Grid.SetFocus;
  plan2Drop := true;
  try
    AddClassToGrid(gFirstResourceFlag);
  finally
    plan2Drop := false;
  end;
end;
//2026-11: Plan2 end ---------------------------------------------------------------------------------------------

Procedure TFMain.refreshRecentlyUsed(aFilter : string);
  Var
    node : TTreenode;
    nodeL: TTreenode;
    nodeG: TTreenode;
    nodeR: TTreenode;
    nodeS: TTreenode;
    nodeF: TTreenode;
    nodeP: TTreenode;
    nodeB: TTreenode;
    sqlString : string;
    nodeInfo : TNodeInfo;
    startDate, endDate, durationInSeconds, lastRefreshTime : tdatetime;
    panelName : string;
    lastRefreshTimeDsp : string;
    procedure addNodeL;
    begin
      if nodeL=nil then
        nodeL:= TreeRecentlyused.Items.AddChild(nil, fprogramsettings.profileObjectNameLs.Text);
    end;
    procedure addNodeG;
    begin
      if nodeG=nil then
          nodeG:= TreeRecentlyused.Items.AddChild(nil, fprogramsettings.profileObjectNameGs.Text);
    end;
    procedure addNodeR;
    begin
      if nodeR=nil then
          nodeR:= TreeRecentlyused.Items.AddChild(nil, 'Zasoby');
    end;
    procedure addNodeS;
    begin
      if nodeS=nil then
          nodeS:= TreeRecentlyused.Items.AddChild(nil, fprogramsettings.profileObjectNameC1s.Text);
    end;
    procedure addNodeF;
    begin
      if nodeF=nil then
          nodeF:= TreeRecentlyused.Items.AddChild(nil, fprogramsettings.profileObjectNameC2s.Text);
    end;
    procedure addNodeP;
    begin
      if nodeP=nil then
          nodeP:= TreeRecentlyused.Items.AddChild(nil, fprogramsettings.profileObjectNamePeriods.Text);
    end;
    procedure addNodeB;
    begin
      if nodeB=nil then
          nodeB:= TreeRecentlyused.Items.AddChild(nil, 'Planiœci');
    end;
    function getNode(nodeType : string) : TTreenode;
    begin
        if nodeType='L' then begin addNodeL; result := nodeL; exit; end;
        if nodeType='G' then begin addNodeG; result := nodeG; exit; end;
        if nodeType='R' then begin addNodeR; result := nodeR; exit; end;
        if nodeType='S' then begin addNodeS; result := nodeS; exit; end;
        if nodeType='F' then begin addNodeF; result := nodeF; exit; end;
        if nodeType='P' then begin addNodeP; result := nodeP; exit; end;
        if nodeType='B' then begin addNodeB; result := nodeB; exit; end;
    end;
    function getNodeImage(nodeType : string) : integer;
    begin
        if nodeType='L' then begin result := 15; exit; end;
        if nodeType='G' then begin result := 16; exit; end;
        if nodeType='R' then begin result := 18; exit; end;
        if nodeType='S' then begin result := 17; exit; end;
        if nodeType='F' then begin result := 25; exit; end;
        if nodeType='P' then begin result := 20; exit; end;
        if nodeType='TT' then begin result := 24;  end;
        if nodeType='B' then begin result := 26;  end;
    end;
Begin
  PanelRecentlyUsed.Visible := elementEnabled('"Ostatnio u¿ywane"','2016.09.12', true);
  //2026-11: Plan2 - the list "Plan studiów" (filters, sorting, drag & drop onto the grid) instead of the tree
  if plan2Active then plan2CreateControls;
  if Assigned(plan2List) then begin
    plan2Filter.Visible := plan2Active;
    plan2List.Visible   := plan2Active;
  end;
  TreeRecentlyused.Visible := not plan2Active;

  if TreeMode.ItemIndex <= 0 then begin
    TreeRecentlyused.Items.Clear;
    Exit;
  end;

  if plan2Active then begin
    //the list is read again when the period, the view or the scope changed, or after a change of classes
    if plan2Dirty or (plan2Key <> plan2LastKey) then plan2FillTree;
    Exit;
  end;

  panelName := TreeMode.Items[TreeMode.ItemIndex];
  startDate := now;
  //tree is refreshed and panel was not changed
  if (TreeRecentlyused.Items.Count > 1) and (getSystemParam('Tree:LastRefreshPanel','') = panelName) then
    //do not refresh more frequently than 120 seconds
    if getSystemParam('Tree:DelayedRefFlag:'+panelName,'N') = 'Y' then begin
        lastRefreshTimeDsp := getSystemParam('Tree:LastRefreshTime:'+panelName,'');
        lastRefreshTime := strToDateTime (lastRefreshTimeDsp);
        durationInSeconds := (startDate - lastRefreshTime )*60*60*24;
        if (durationInSeconds<120) then exit;
    end;

  TreeRecentlyused.Items.BeginUpdate;
  Try
    TreeRecentlyused.Items.Clear;

    aFilter := replacePolishChars(AnsiUppercase(aFilter));
    nodeL := nil;
    nodeG := nil;
    nodeR := nil;
    nodeS := nil;
    nodeF := nil;
    nodeP := nil;
    nodeB := nil;

    if TreeMode.ItemIndex = 1 then begin
        sqlString := recentlyUsedQuery.Lines.Text;
        dmodule.openSQL(fastQuery, sqlString ,
         'LIMIT='+ getSystemParam('FastQueryMaxRecords','1000')+
         ';PLA_ID='+ getUserOrRoleID
         );
    end;
    if TreeMode.ItemIndex = 2 then begin
        sqlString := mostlyUsedQuery.Lines.Text;
        dmodule.openSQL(fastQuery, sqlString ,
         'LIMIT='+ getSystemParam('FastQueryMaxRecords','1000')+
         ';PLA_ID='+ getUserOrRoleID
         );
    end;
    if TreeMode.ItemIndex = 3 then begin
        sqlString := topCntQuery.Lines.Text;
        sqlString := stringreplace(sqlString, '%PERMISSIONS_L', getWhereClause('LECTURERS','LEC_CLA','LEC_ID'), []);
        sqlString := stringreplace(sqlString, '%PERMISSIONS_G', getWhereClause('GROUPS','GRO_CLA','GRO_ID'), []);
        sqlString := stringreplace(sqlString, '%PERMISSIONS_R', getWhereClause('ROOMS','ROM_CLA','ROM_ID'), []);
        sqlString := stringreplace(sqlString, '%PERMISSIONS_S', getWhereClause('SUBJECTS','CLASSES','SUB_ID'), []);
        sqlString := stringreplace(sqlString, '%PERMISSIONS_F', getWhereClause('FORMS','CLASSES','FOR_ID'), []);
        sqlString := stringreplace(sqlString, '%LIMIT', getSystemParam('FastQueryMaxRecords','1000'), [rfReplaceAll]);
        dmodule.openSQL(fastQuery, sqlString );
    end;
    if TreeMode.ItemIndex = 4 then begin
        if conPeriod.Text = '' then exit;
        sqlString := topCntPeriodQuery.Lines.Text;
        sqlString := stringreplace(sqlString, '%PERMISSIONS_L', getWhereClause('LECTURERS','LEC_CLA','LEC_ID'), []);
        sqlString := stringreplace(sqlString, '%PERMISSIONS_G', getWhereClause('GROUPS','GRO_CLA','GRO_ID'), []);
        sqlString := stringreplace(sqlString, '%PERMISSIONS_R', getWhereClause('ROOMS','ROM_CLA','ROM_ID'), []);
        sqlString := stringreplace(sqlString, '%PERMISSIONS_S', getWhereClause('SUBJECTS','CLASSES','SUB_ID'), []);
        sqlString := stringreplace(sqlString, '%PERMISSIONS_F', getWhereClause('FORMS','CLASSES','FOR_ID'), []);
        sqlString := stringreplace(sqlString, '%LIMIT', getSystemParam('FastQueryMaxRecords','1000'), [rfReplaceAll]);
        sqlString := stringreplace(sqlString, '%PERIOD_CLAUSE',  getWhereClausefromPeriod('ID='+conPeriod.text,'')   , [rfReplaceAll]);
        dmodule.openSQL(fastQuery, sqlString );
        //copytoclipboard(  sqlString); SError('debug');
    end;

    progressSet(60); //2026-12: TreeModeChange shows the bar (without it - nothing)
    with fastQuery do begin
        first;
        while not fastQuery.Eof do begin
            node:= TreeRecentlyused.Items.AddChild(
                getNode( fastQuery.FieldByName('type').AsString  )
              , fastQuery.FieldByName('Name').AsString
            );
            node.ImageIndex := getNodeImage( fastQuery.FieldByName('type').AsString );
            nodeInfo := TNodeInfo.Create;
            nodeInfo.Id := fastQuery.FieldByName('Id').AsString;
            node.Data := nodeInfo;
            next;
        end;
    end;

    TreeRecentlyused.FullExpand;
  Finally
    TreeRecentlyused.Items.EndUpdate;
    if TreeRecentlyused.Items.Count > 0 then
        TreeRecentlyused.Selected := TreeRecentlyused.Items[0];
  End; { Finally }

  endDate := now;
  durationInSeconds:= (endDate - startDate )*60*60*24;
  //Str(durationInSeconds:1:2,durationDsp);
  //SError( durationDsp );

  //2026-12: no message - a slow panel (> 2 s) is refreshed silently not more often than every 2 minutes;
  //the panel shown last is always remembered (before: A (slow) -> B -> A within 2 minutes kept the list of B)
  SetSystemParam('Tree:LastRefreshPanel',panelName);
  if durationInSeconds>2 then begin
      SetSystemParam('Tree:DelayedRefFlag:'+panelName,'Y');
      SetSystemParam('Tree:LastRefreshTime:'+panelName,DateTimeToStr(endDate));
  end else SetSystemParam('Tree:DelayedRefFlag:'+panelName,'N');
End;

//----------------------------------------------------------------
procedure TFMain.UpsertRecentlyUsed(presId : String; presType : String);
begin
  if presId = '' then exit;
	dmodule.sql(
		  'begin '+
		  '	Upsert_Recently_Used (:pla_id,:res_id,:res_type);'+
		  'end;'
		, 'pla_id='+fmain.getUserOrRoleId+';res_id='+presId+';res_type='+presType
	);
end;

procedure TFMain.TreeModeChange(Sender: TObject);
var bar : boolean;
begin
 //2026-12: the progress bar - "Najwiêcej zajêæ", "Plan studiów" etc. take a few seconds in a large database
 bar := TreeMode.ItemIndex > 0;
 if bar then progressBegin(10, 'Wczytywanie: ' + TreeMode.Text);
 try
   if (not plan2Active) and Assigned(plan2Sel) and (plan2Sel.Id <> '') then plan2SelectInfo(nil); //2026-11: Plan2
   plan2FitPanel; //2026-11: "Plan studiów" - a wider left panel and a higher list
   progressSet(20);
   refreshRecentlyUsed('');
   TreeModeCleanup.Visible := TreeMode.ItemIndex<=2;
 finally
   if bar then progressEnd;
 end;
end;

procedure TFMain.SearchMenu1Click(Sender: TObject);
begin
 if (Sender as TEdit).Text = 'Szukaj...' then  (Sender as TEdit).Text := '';
end;

procedure TFMain.SearchMenu1Exit(Sender: TObject);
begin
 if (Sender as TEdit).Text = '' then  (Sender as TEdit).Text := 'Szukaj...';
 compactSearchMenu;
end;

// pola wyszukiwania menu: wartoœci bez przerw - puste pole jest zastêpowane nastêpnym (3 -> 2, 2 -> 1);
// nie w trakcie pisania w polu (wtedy pole bywa chwilowo puste) - przy wyjœciu z pól wyszukiwania
procedure TFMain.compactSearchMenu;
var v : array[1..3] of string;
    n, t : integer;
    eds : array[1..3] of TEdit;
begin
  if searchMenuLayout then exit;
  // fokus w którymœ z pól (np. przejœcie z pola 1 do pola 2) - doci¹gniêcie dopiero po wyjœciu z pól,
  // inaczej wartoœæ pola z fokusem zosta³aby zdublowana
  if SearchMenu1.Focused or SearchMenu2.Focused or SearchMenu3.Focused then begin layoutSearchMenu; exit; end;
  eds[1] := SearchMenu1; eds[2] := SearchMenu2; eds[3] := SearchMenu3;
  n := 0;
  for t := 1 to 3 do
    if (Trim(eds[t].Text) <> '') and (eds[t].Text <> 'Szukaj...') then begin
      inc(n);
      v[n] := eds[t].Text;
    end;
  for t := n + 1 to 3 do v[t] := 'Szukaj...';
  searchMenuLayout := true;
  try
    for t := 1 to 3 do
      if eds[t].Text <> v[t] then eds[t].Text := v[t];
  finally
    searchMenuLayout := false;
  end;
  layoutSearchMenu;
end;

procedure TFMain.TreeModeCleanupClick(Sender: TObject);
begin
  if question('Czy skasowaæ historiê ostatnio u¿ywanych/najczêœciej u¿ywanych?')<>id_yes then exit;
	dmodule.sql(
		  'begin '+
		  '	delete from Recently_Used where pla_id = :pla_id;'+
		  'end;'
		, 'pla_id='+fmain.getUserOrRoleId
	);
  refreshRecentlyUsed('');
end;

procedure TFMain.BShowCellLayoutClick(Sender: TObject);
begin
  if (FCellLayout.displayFlag) and (FCellLayout.AlphaBlendValue=255) then FCellLayout.hideCellLayout(true) else FCellLayout.displayCellLayout(true);
end;

procedure TFMain.BShowCellLayoutMouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: Integer);
begin
  exit; //disabled on user request on 2017.10.28
  if MouseOverLeftPanel then begin
     MouseOverLeftPanel := false;
     FCellLayout.displayCellLayout(false);
  end;
  //FCellLayout.showMe;
end;

procedure TFMain.BAddClassDblClick(Sender: TObject);
begin
  AddClassToGrid(gFirstResourceFlag);
end;

procedure TFMain.OpenFGrouping(resourceType : String; resourceId : String);
begin
  FMain.set_tmp_selected_dates;
  With FGrouping Do begin
    ignoreIni:=true;
    //clear
    CONL.Text := '';
    CONG.Text := '';
    conResCat0.Text := '';
    CONS.Text := '';
    CONF_VALUE.Text := '';
    CONPERIOD.Text := '';
    //
    CONPERIOD.Text := conPeriod.Text;
    if resourceType = 'L' then CONL.Text := resourceId;
    if resourceType = 'G' then CONG.Text := resourceId;
    if resourceType = 'R' then CONResCat0.Text := resourceId;
    if resourceType = 'S' then CONS.Text := resourceId;
    if resourceType = 'F' then CONF_VALUE.Text := resourceId;
    if resourceType = 'P' then CONPERIOD.Text := resourceId;
    ShowModal;
    ignoreIni:=false;
  End;
end;

procedure TFMain.ppAddOClick(Sender: TObject);
begin
  if not elementEnabled('"Kilku w³aœcicieli zajêcia"','2017.10.01', false) then exit;
  attachOwner;
end;

procedure TFMain.Przywr1Click(Sender: TObject);
begin
  if not elementEnabled('"Kilku w³aœcicieli zajêcia"','2017.10.01', false) then exit;
  deleteOwnerFromSelection(true);
end;

procedure TFMain.Odczwybranego1Click(Sender: TObject);
begin
  if not elementEnabled('"Kilku w³aœcicieli zajêcia"','2017.10.01', false) then exit;
  deleteOwnerFromSelection(false);
end;

procedure TFMain.Przywrckomunikaty1Click(Sender: TObject);
begin
  SetSystemParam('MESSAGE.SkipCapacityOverflow','-');
  SError('Ostrze¿enia o przekroczonej zajêtoœci sal zosta³y przywrócone');
end;

procedure TFMain.mmAllowGridDragClick(Sender: TObject);
begin
  mmAllowGridDrag.Checked := not mmAllowGridDrag.Checked;
  SetSystemParam(allowGridDragParam, iif(mmAllowGridDrag.Checked, '+', '-'));
end;

procedure TFMain.recreateDependenciesClick(Sender: TObject);
begin
  recreateDependencies.Checked := not recreateDependencies.Checked;
end;

procedure TFMain.propagateDependencyChanges(parentId, res_type: String);
begin
    with dmodule.QWork do begin
      SQL.Clear;
      SQL.Add(
	    'begin '+ cr+
	    ' planner_utils.insert_dependency_classes (:pres_id, :pres_type, :pper_id, :pcleanUpMode); '+ cr+
	    'end;'
	    );
      parameters.ParamByName('pres_id').value    := parentId;
      parameters.ParamByName('pres_type').value  := res_type;
      parameters.ParamByName('pper_id').value    := Fmain.conPeriod.Text; //this parameter is ignored
      parameters.ParamByName('pcleanUpMode').value:= '+'; //recreate dependencies

      execSQL;
    end;
end;

procedure TFMain.USOSIntegracja1Click(Sender: TObject);
begin
  if isUSOSInstalled=false then begin SError('Po³¹czenie z systemem USOS nie zosta³o jeszcze skonfigurowane'); exit; end;
  if not CanRunIntegration then begin SError('Nie posiadasz uprawnieñ do uruchomienia integracji'); exit; end;
  FUSOS.ShowModal;
end;

procedure TFMain.Listaobecno1Click(Sender: TObject);
var tmpFile : textfile;
    sqlstmt : string;
    query : tadoquery;
    dateFrom : string;
    dateTo : string;
begin

  if FDatesSelector = nil then Application.CreateForm(TFDatesSelector, FDatesSelector);
  With FDatesSelector do begin
    FDatesSelector.Caption := 'Lista obecnoœci';
    source_date_from.DateTime := today()-1;
    source_date_to.DateTime := EncodeDate(3000,01,01);
    if FDatesSelector.showModal <> mrOK then begin
      exit;
    end;
    dateFrom := DateToYYYYMMDD(source_date_from.Datetime);
    dateTo   := DateToYYYYMMDD(source_date_to.Datetime);
  end;

  query := tadoquery.Create(self);
  dmodule.resetConnection ( query );
  sqlstmt := format('begin attendance_list.prepare(''%s'', ''%s'' ); end;',
                 [dateFrom
                , dateTo
                ]);
  try
   query.SQL.clear;
   query.SQL.Add(sqlstmt);
   query.execSQL;
   query.Free;
  except
   on e:exception do begin
       copyToClipboard( sqlstmt );
       raise;
   end;
  end;


  AssignFile(tmpFile,  uutilityParent.ApplicationDocumentsPath +'attendance_list.html');
  rewrite(tmpFile);

  attendanceList.SQL.Clear;
  attendanceList.SQL.Add( 'select attendance_list.getList from dual' );
  attendanceList.Open;
  writeln(tmpFile, UTF8Encode (attendanceList.Fields[0].AsString));

  closeFile(tmpFile);
  ExecuteFile(uutilityParent.ApplicationDocumentsPath +'attendance_list.html','','',SW_SHOWMAXIMIZED);
end;

procedure TFMain.Pulpit1Click(Sender: TObject);
Var currentChoice : string;
begin
  currentChoice := FPulpitSelector.showPulpitSelector (activePulpit);

  if (currentChoice = 'Pulpit1') then SetActivePulpit(1, FPulpitSelector.FCopy.Checked);
  if (currentChoice = 'Pulpit2') then SetActivePulpit(2, FPulpitSelector.FCopy.Checked);
  if (currentChoice = 'Pulpit3') then SetActivePulpit(3, FPulpitSelector.FCopy.Checked);
  if (currentChoice = 'Pulpit4') then SetActivePulpit(4, FPulpitSelector.FCopy.Checked);
  if (currentChoice = 'Pulpit5') then SetActivePulpit(5, FPulpitSelector.FCopy.Checked);
  if (currentChoice = 'Pulpit6') then SetActivePulpit(6, FPulpitSelector.FCopy.Checked);
  if (currentChoice = 'Pulpit7') then SetActivePulpit(7, FPulpitSelector.FCopy.Checked);
  if (currentChoice = 'Pulpit8') then SetActivePulpit(8, FPulpitSelector.FCopy.Checked);
  if (currentChoice = 'Pulpit9') then SetActivePulpit(9, FPulpitSelector.FCopy.Checked);
  if (currentChoice = 'Pulpit10') then SetActivePulpit(10, FPulpitSelector.FCopy.Checked);
end;

procedure TFMain.SetActivePulpit(pulpitIndex: integer; resetPulpitFlag : boolean);
begin
 SavePulpit;
 activePulpit := pulpitIndex;
 if resetPulpitFlag then begin
   ResetPulpit;
   FPulpitSelector.FCopy.Checked := false;
 end;
 loadPulpit;
 FCellLayout.applyActiveTab; // 2026-12: uk³ad komórki z bie¿¹cej zak³adki (ma pierwszeñstwo przed pulpitem)
 //rebuild comboboxes in  FCellLayout
 canShow := false;
 FCellLayout.refreshLayout;
 canShow := true;
 deepRefreshDelayed;
end;

procedure TFMain.LoadPulpit;
Var prefix : string;
    pulpit : TMap;
begin
  CanBuildCalendar := false;
  Pulpit := Tmap.Create;
  prefix := upperCase(username)+'.PULPIT'+inttostr(activePulpit);
  dmodule.loadMap('select name, value from system_parameters where name like '''+prefix+'%'' order by name', Pulpit, false);

  //if there is no saved pulpit yet, just preserve current settings
  if pulpit.cnt = 0 then begin
    if FCellLayout.CellColor.ItemIndex = -1 then FCellLayout.CellColor.ItemIndex  := 2;
    if FCellLayout.D1.ItemIndex        = -1 then FCellLayout.D1.ItemIndex  := 0;
    if FCellLayout.D2.ItemIndex        = -1 then FCellLayout.D2.ItemIndex  := 1;
    FcellLayout.ForceCellHeight.checked  := false;
    FcellLayout.ForceCellWidth.checked   := false;
    CanBuildCalendar := true;
    exit;
  end;

  TabViewType.TabIndex             := StrToInt ( Pulpit.getValue(prefix+'.TABVIEWTYPE.TABINDEX','0') );
  conPeriod.Text                   := Pulpit.getValue(prefix+'.CONPERIOD','');
  conRole.Text                     := Pulpit.getValue(prefix+'.CONROLE','');
  conlecturer.Text                 := Pulpit.getValue(prefix+'.CONLECTURER','');
  congroup.Text                    := Pulpit.getValue(prefix+'.CONGROUP','');
  conResCat0.Text                  := Pulpit.getValue(prefix+'.CONRESCAT0','');
  conResCat1.Text                  := Pulpit.getValue(prefix+'.CONRESCAT1','');
  CONSUBJECT.Text                  := Pulpit.getValue(prefix+'.CONSUBJECT','');
  CONFORM.Text                     := Pulpit.getValue(prefix+'.CONFORM','');
  CONFORM.Text                     := Pulpit.getValue(prefix+'.CONFORM','');
  FCellLayout.CellColor.ItemIndex  := StrToInt ( Pulpit.getValue(prefix+'.CELL_COLORING','2') );
  FCellLayout.D1.ItemIndex         := StrToInt ( Pulpit.getValue(prefix+'.CELL_D1','0') );
  FCellLayout.D2.ItemIndex         := StrToInt ( Pulpit.getValue(prefix+'.CELL_D2','1') );
  FCellLayout.D3.ItemIndex         := StrToInt ( Pulpit.getValue(prefix+'.CELL_D3','-1') );
  FCellLayout.D4.ItemIndex         := StrToInt ( Pulpit.getValue(prefix+'.CELL_D4','-1') );
  FCellLayout.D5.ItemIndex         := StrToInt ( Pulpit.getValue(prefix+'.CELL_D5','-1') );
  FCellLayout.D6.ItemIndex         := StrToInt ( Pulpit.getValue(prefix+'.CELL_D6','-1') );
  FCellLayout.D7.ItemIndex         := StrToInt ( Pulpit.getValue(prefix+'.CELL_D7','-1') );
  FCellLayout.D8.ItemIndex         := StrToInt ( Pulpit.getValue(prefix+'.CELL_D8','-1') );
  FCellLayout.HideTheSameDesc.Checked   := StrToBool( Pulpit.getValue(prefix+'.HideTheSameDesc','-') );
  gridFont.Font.Size               := strToInt( Pulpit.getValue(prefix+'.GRIDFONT.SIZE',  inttostr(grid.Canvas.Font.size)  ) );
  gridFont.Font.Name               :=           Pulpit.getValue(prefix+'.GRIDFONT.NAME',  grid.Canvas.Font.name  );
  FcellLayout.ForceCellHeight.checked   := StrToBool( Pulpit.getValue(prefix+'.FORCECELLHEIGHT','-') );
  FcellLayout.ForceCellWidth.checked    := StrToBool( Pulpit.getValue(prefix+'.FORCECELLWIDTH','-') );
  FcellLayout.ForcedCellHeight.position := strToInt( Pulpit.getValue(prefix+'.FORCEDCELLHEIGHT','5') );
  FcellLayout.ForcedCellWidth.position  := strToInt( Pulpit.getValue(prefix+'.FORCEDCELLWIDTH','5') );
  ShowFreeTermsL.checked                := StrToBool( Pulpit.getValue(prefix+'.SHOWFREETERMSL','-') );
  ShowFreeTermsG.checked                := StrToBool( Pulpit.getValue(prefix+'.SHOWFREETERMSG','-') );
  ShowFreeTermsR.checked                := StrToBool( Pulpit.getValue(prefix+'.SHOWFREETERMSR','-') );
  ShowFreeTermsResCat1.checked          := StrToBool( Pulpit.getValue(prefix+'.SHOWFREETERMSRESCAT1','-') );
  DrawSuppressionS.checked              := StrToBool( Pulpit.getValue(prefix+'.DRAWSUPPRESSIONS','-') );
  DrawSuppressionF.checked              := StrToBool( Pulpit.getValue(prefix+'.DRAWSUPPRESSIONF','-') );
  RespectCompletions.checked            := StrToBool( Pulpit.getValue(prefix+'.RESPECTCOMPLETIONS','-') );
  showbgroups.checked                   := StrToBool( Pulpit.getValue(prefix+'.showbgroups','-') );


  CanBuildCalendar := true;
end;

//reset pulpit
//begin delete system_parameters where name like '%.PULPIT%'; delete system_parameters where name like '%.ACTIVEPULPIT%'; commit; end;

procedure TFMain.ResetPulpit;
Var prefix : string;
begin
 prefix := upperCase(username)+'.PULPIT'+inttostr(activePulpit);
 dmodule.SQL('delete system_parameters where name like '''+prefix+'%''');
end;

procedure TFMain.SavePulpit;
Var prefix : string;
    Params : TStringList;
begin
 if DModule.ADOConnection.Connected then begin
   prefix := upperCase(username)+'.PULPIT'+inttostr(activePulpit);
   Params := TStringList.Create;
   try
   Params.Add(prefix+'.TABVIEWTYPE.TABINDEX='+IntToStr(TabViewType.TabIndex));
   Params.Add(prefix+'.CONLECTURER='+conlecturer.Text);
   Params.Add(prefix+'.CONGROUP='+congroup.Text);
   Params.Add(prefix+'.CONRESCAT0='+conResCat0.Text);
   Params.Add(prefix+'.CONRESCAT1='+conResCat1.Text);
   Params.Add(prefix+'.CONPERIOD='+conPeriod.Text);
   Params.Add(prefix+'.CONROLE='+conRole.Text);
   Params.Add(prefix+'.CONSUBJECT='+consubject.Text);
   Params.Add(prefix+'.CONFORM='+conform.Text);
   Params.Add(prefix+'.CELL_COLORING='+IntToStr(FCellLayout.CellColor.ItemIndex));
   Params.Add(prefix+'.CELL_D1='+IntToStr(FCellLayout.D1.ItemIndex));
   Params.Add(prefix+'.CELL_D2='+IntToStr(FCellLayout.D2.ItemIndex));
   Params.Add(prefix+'.CELL_D3='+IntToStr(FCellLayout.D3.ItemIndex));
   Params.Add(prefix+'.CELL_D4='+IntToStr(FCellLayout.D4.ItemIndex));
   Params.Add(prefix+'.CELL_D5='+IntToStr(FCellLayout.D5.ItemIndex));
   Params.Add(prefix+'.CELL_D6='+IntToStr(FCellLayout.D6.ItemIndex));
   Params.Add(prefix+'.CELL_D7='+IntToStr(FCellLayout.D7.ItemIndex));
   Params.Add(prefix+'.CELL_D8='+IntToStr(FCellLayout.D8.ItemIndex));
   Params.Add(prefix+'.HideTheSameDesc='+BoolToStr(FCellLayout.HideTheSameDesc.Checked));
   Params.Add(prefix+'.GRIDFONT.SIZE='+inttostr(gridFont.Font.Size));
   Params.Add(prefix+'.GRIDFONT.NAME='+gridFont.Font.name);
   Params.Add(prefix+'.FORCECELLWIDTH='+BoolToStr(FcellLayout.ForceCellWidth.Checked));
   Params.Add(prefix+'.FORCECELLHEIGHT='+BoolToStr(FcellLayout.ForceCellHeight.Checked));
   Params.Add(prefix+'.FORCEDCELLHEIGHT='+intToStr(FcellLayout.ForcedCellHeight.position));
   Params.Add(prefix+'.FORCEDCELLWIDTH='+intToStr(FcellLayout.ForcedCellWidth.position));
   Params.Add(prefix+'.RESOURCE_CATEGORY_ID1='+dmodule.pResCatId1);
   Params.Add(prefix+'.RESOURCE_CATEGORY_ID0='+dmodule.pResCatId0);
   Params.Add(prefix+'.SHOWFREETERMSL='+BoolToStr(ShowFreeTermsL.Checked));
   Params.Add(prefix+'.SHOWFREETERMSG='+BoolToStr(ShowFreeTermsG.Checked));
   Params.Add(prefix+'.SHOWFREETERMSR='+BoolToStr(ShowFreeTermsR.Checked));
   Params.Add(prefix+'.SHOWFREETERMSRESCAT1='+BoolToStr(ShowFreeTermsResCat1.Checked));
   Params.Add(prefix+'.DRAWSUPPRESSIONS='+BoolToStr(DrawSuppressionS.Checked));
   Params.Add(prefix+'.DRAWSUPPRESSIONF='+BoolToStr(DrawSuppressionF.Checked));
   Params.Add(prefix+'.RESPECTCOMPLETIONS='+BoolToStr(RespectCompletions.Checked));
   Params.Add(prefix+'.showbgroups='+BoolToStr(showbgroups.Checked));
   Dmodule.dbSetSystemParamBulk(Params);
   finally
     Params.Free;
   end;
 end;
end;

procedure TFMain.SpeedButton5Click(Sender: TObject);
begin
  Pulpit1Click(nil);
end;

procedure TFMain.SetAutoSaveCounterDown(Value : integer);
begin
  FAutoSaveCounterDown := Value;
  if Assigned(BUndo) then BUndo.Visible := Value > 0;
end;

// przycisk Cofnij (widoczny, dopóki zmiany nie s¹ zapisane): cofnij ostatni¹ zmianê albo zapisz
procedure TFMain.BUndoClick(Sender: TObject);
var dlg : TForm;
    bUndoLast, bSave : TButton;
    autoSaverWasEnabled : boolean;
begin
  // w trakcie decyzji automatyczny zapis nie mo¿e zatwierdziæ zmian (wtedy nie by³oby czego cofaæ)
  autoSaverWasEnabled := AutoSaver.Enabled;
  AutoSaver.Enabled := false;
  dlg := CreateMessageDialog('Ostatnie zmiany nie zosta³y jeszcze zapisane.', mtConfirmation, [mbYes, mbNo]);
  try
    dlg.Caption := 'Cofnij';
    bUndoLast := TButton(dlg.FindComponent('Yes'));
    bSave     := TButton(dlg.FindComponent('No'));
    bUndoLast.Caption := 'Cofnij ostatni¹ zmianê';
    bSave.Caption     := 'Zapisz';
    bUndoLast.Width   := 150;
    bSave.Width       := 90;
    if dlg.ClientWidth < bUndoLast.Width + bSave.Width + 40 then
      dlg.ClientWidth := bUndoLast.Width + bSave.Width + 40;
    bUndoLast.Left := (dlg.ClientWidth - bUndoLast.Width - bSave.Width - 8) div 2;
    bSave.Left     := bUndoLast.Left + bUndoLast.Width + 8;
    case dlg.ShowModal of
      mrYes : Cofnij1Click(nil);
      mrNo  : Zapisz1Click(nil);
    end;
  finally
    dlg.Free;
    AutoSaver.Enabled := autoSaverWasEnabled;
  end;
end;

procedure TFMain.IntegrationClick(Sender: TObject);
begin
  if dmodule.dbgetSystemParam('INT_IS_ACTIVE') ='' then begin SError('Po³¹czenie integracyjne nie zosta³o jeszcze skonfigurowane'); exit; end;
  if not CanRunIntegration then begin SError('Nie posiadasz uprawnieñ do uruchomienia integracji'); exit; end;
  FIntegration.ShowModal;
end;

procedure TFMain.Listaobecno2Click(Sender: TObject);
begin
  Listaobecno1Click(nil);
end;

procedure TFMain.Zmianywrozkadziezaj1Click(Sender: TObject);
var tmpFile : textfile;
    sqlstmt : string;
    query : tadoquery;
begin
  query := tadoquery.Create(self);
  dmodule.resetConnection ( query );

  if dmodule.dbgetSystemParam('DIFF_MODE') <> 'SCHEDULER' then begin
    sqlstmt := 'begin diff_catcher.diff; end;';
    try
     query.SQL.clear;
     query.SQL.Add(sqlstmt);
     query.execSQL;
     query.Free;
    except
     on e:exception do begin
         copyToClipboard( sqlstmt );
         raise;
     end;
    end;
  end;

  AssignFile(tmpFile,  uutilityParent.ApplicationDocumentsPath +'changes.html');
  rewrite(tmpFile);

  attendanceList.SQL.Clear;
  attendanceList.SQL.Add( 'select diff_catcher.getDiff from dual' );
  attendanceList.Open;
  writeln(tmpFile, UTF8Encode (attendanceList.Fields[0].AsString));

  closeFile(tmpFile);
  ExecuteFile(uutilityParent.ApplicationDocumentsPath +'changes.html','','',SW_SHOWMAXIMIZED);
end;

procedure TFMain.Zmianywrozkadziezaj2Click(Sender: TObject);
begin
  Zmianywrozkadziezaj1Click(nil);
end;

procedure TFMain.refreshFilterTimer(Sender: TObject);
begin
  If SearchCounter = 1 Then Begin
    refreshFilter.Enabled := false;
    DeepRefreshImmediate('refreshFilterTimer');
  end;
  If SearchCounter > 0 Then SearchCounter := SearchCounter - 1;
end;

procedure TFMain.deepRefreshDelayed;
begin
  grid.Visible := false;
  SearchCounter := 1;
  refreshFilter.Enabled := true;
end;

procedure TFMain.deepRefreshImmediate( reason : String);
begin
 refreshFilter.Enabled := false;
 //SError('DeepRefreshImmediate: '+ reason);
  ValidLClick(nil);
  ValidGClick(nil);
  ValidRClick(nil);

  If (Not isBlank(conPeriod.Text)) Then ClassByLecturerCaches.reset(StringToInt(conPeriod.Text), bool_reloadFromDatbase);
  If (Not isBlank(conPeriod.Text)) Then ClassByGroupCaches.reset(StringToInt(conPeriod.Text),  bool_reloadFromDatbase);
  If (Not isBlank(conPeriod.Text)) Then ClassByRoomCaches.reset(StringToInt(conPeriod.Text), bool_reloadFromDatbase);
  If (Not isBlank(conPeriod.Text)) Then ClassByResCat1Caches.reset(StringToInt(conPeriod.Text),  bool_reloadFromDatbase);
  If (Not isBlank(conPeriod.Text)) Then ClassBySubjectCaches.reset(StringToInt(conPeriod.Text),  bool_reloadFromDatbase);
  If                                    Not isBlank(conPeriod.Text)  Then ReservationsCache.ReservationsCacheLoadPeriod(conPeriod.Text);
  BusyClassesCache.ClearCache;
  gridDefinition.internalCreate(gridCustomLabels);
  BuildCalendar('X');
  grid.Visible := true;
  refreshPanels; // BuildCalendar suppresses its own Podsumowanie godzin requery (see suppressCounterRefresh) - Deep Refresh must still force one, now that the suppression has been lifted
end;


procedure TFMain.HighLightGrid;
Var  GridCurrentSelection : shortString;
begin
 GridCurrentSelection := IntToStr(grid.Selection.Left) +','+ IntToStr(grid.Selection.Right) +','+ IntToStr(grid.Selection.Top) +','+ IntToStr(grid.Selection.Bottom);
 if (GridCurrentSelection <>  GridLastSelection ) then begin
   GridLastSelection := GridCurrentSelection;
   //2026-11: repaint only the label cells of the previous and the current selection, right away.
   //Before: the entire grid was refreshed ~1 s later (timer gridRefresh), which caused a visible flicker.
   //Data cells are repainted by TDrawGrid itself when the selection changes.
   InvalidateSelectionLabels(GridLastSelRect);
   GridLastSelRect := grid.Selection;
   InvalidateSelectionLabels(GridLastSelRect);
   gridRefreshCounter := 2; //refreshPanels is still done by the timer, as before
   gridRefresh.Enabled := true;
 end;
end;

procedure TFMain.gridRefreshTimer(Sender: TObject);
begin
  If gridRefreshCounter > 0 Then gridRefreshCounter := gridRefreshCounter - 1;
  If gridRefreshCounter = 1 Then Begin
    gridRefresh.Enabled := false;
    suppressCounterRefresh := true; //2026-07: HighLightGrid (mouse move / arrow keys) just re-highlights the selection, not an actual schedule change - do not requery Podsumowanie godzin
    try
      //2026-11: was refreshGridAndLegend - grid.Refresh/HeaderGrid.Refresh replaced by InvalidateSelectionLabels in HighLightGrid
      HeaderGrid.Visible := true;
      refreshPanels;
    finally
      suppressCounterRefresh := false;
    end;
  end;
end;

//2026-11: invalidate only the cells that show the selection: row labels (columns 0-1) of the selected rows,
//column labels (row 0) of the selected columns in Grid and in HeaderGrid. Only visible cells are invalidated.
procedure TFMain.InvalidateSelectionLabels(const S : TGridRect);
var c, r, rFrom, rTo, cFrom, cTo : integer;
    cellR : TRect;
begin
  if (S.Left < 0) or (S.Top < 0) then exit; //no previous selection yet

  rFrom := S.Top;
  if rFrom < Grid.TopRow then rFrom := Grid.TopRow;
  rTo := S.Bottom;
  if rTo > Grid.TopRow + Grid.VisibleRowCount then rTo := Grid.TopRow + Grid.VisibleRowCount;
  if rTo > Grid.RowCount - 1 then rTo := Grid.RowCount - 1;
  for r := rFrom to rTo do
    for c := 0 to 1 do
      if c < Grid.ColCount then begin
        cellR := Grid.CellRect(c, r);
        if not IsRectEmpty(cellR) then InvalidateRect(Grid.Handle, @cellR, False);
      end;

  cFrom := S.Left;
  if cFrom < Grid.LeftCol then cFrom := Grid.LeftCol;
  cTo := S.Right;
  if cTo > Grid.LeftCol + Grid.VisibleColCount then cTo := Grid.LeftCol + Grid.VisibleColCount;
  if cTo > Grid.ColCount - 1 then cTo := Grid.ColCount - 1;
  for c := cFrom to cTo do begin
    cellR := Grid.CellRect(c, 0);
    if not IsRectEmpty(cellR) then InvalidateRect(Grid.Handle, @cellR, False);
    if HeaderGrid.Visible and (c < HeaderGrid.ColCount) then begin
      cellR := HeaderGrid.CellRect(c, 0);
      if not IsRectEmpty(cellR) then InvalidateRect(HeaderGrid.Handle, @cellR, False);
    end;
  end;
end;

//2026-11: keyboard selection - update the status bar right away, refresh the legend (Podsumowanie godzin,
//Znajdz wykladowce/grupe/sale) after 1 s without keystrokes, like the mouse selection does once at the end
procedure TFMain.refreshLegendDelayed;
begin
  StatusBar.Panels[7].Text := '(' + inttostr(grid.Selection.Top) + ':' + inttostr(grid.Selection.Left) + ')    Suma: ' + inttostr ( (grid.Selection.Right - grid.Selection.Left + 1) * (grid.Selection.bottom - grid.Selection.top + 1) );
  if refreshLegendTimer = nil then begin
    refreshLegendTimer := TTimer.Create(self);
    refreshLegendTimer.Enabled  := false;
    refreshLegendTimer.Interval := 1000;
    refreshLegendTimer.OnTimer  := refreshLegendTimerTimer;
  end;
  refreshLegendTimer.Enabled := false; //restart the countdown on every keystroke
  refreshLegendTimer.Enabled := true;
end;

procedure TFMain.refreshLegendTimerTimer(Sender: TObject);
begin
  refreshLegendTimer.Enabled := false;
  refreshLegend;
end;

//2026-11: invalidate only the given cells of Grid (visible part) instead of refreshing the whole grid
procedure TFMain.InvalidateGridArea(ALeft, ARight, ATop, ABottom : integer);
var c, r, cFrom, cTo, rFrom, rTo : integer;
    cellR : TRect;
begin
  if (ALeft < 0) or (ATop < 0) then exit; //nothing marked

  cFrom := ALeft;
  if cFrom < Grid.LeftCol then cFrom := Grid.LeftCol;
  cTo := ARight;
  if cTo > Grid.LeftCol + Grid.VisibleColCount then cTo := Grid.LeftCol + Grid.VisibleColCount;
  if cTo > Grid.ColCount - 1 then cTo := Grid.ColCount - 1;

  rFrom := ATop;
  if rFrom < Grid.TopRow then rFrom := Grid.TopRow;
  rTo := ABottom;
  if rTo > Grid.TopRow + Grid.VisibleRowCount then rTo := Grid.TopRow + Grid.VisibleRowCount;
  if rTo > Grid.RowCount - 1 then rTo := Grid.RowCount - 1;

  for r := rFrom to rTo do
    for c := cFrom to cTo do begin
      cellR := Grid.CellRect(c, r);
      if not IsRectEmpty(cellR) then InvalidateRect(Grid.Handle, @cellR, False);
    end;
end;

//2026-11: text drawn in class cells, used by "Ukryj takie same opisy" (FCellLayout.HideTheSameDesc)
procedure TFMain.setCellText(ACol, ARow : integer; const AText : string);
begin
  if (ACol < 0) or (ARow < 0) then exit;
  if ACol >= Length(CellTextCache) then SetLength(CellTextCache, ACol + 1);
  if ARow >= Length(CellTextCache[ACol]) then SetLength(CellTextCache[ACol], ARow + 1);
  CellTextCache[ACol][ARow] := AText;
end;

function TFMain.getCellText(ACol, ARow : integer) : string;
begin
  result := '';
  if (ACol < 0) or (ARow < 0) or (ACol >= Length(CellTextCache)) then exit;
  if ARow >= Length(CellTextCache[ACol]) then exit;
  result := CellTextCache[ACol][ARow];
end;

procedure TFMain.RaportZdrowieSystemu1Click(Sender: TObject);
var tmpFile : textfile;
    query : tadoquery;
begin
  query := tadoquery.Create(self);
  dmodule.resetConnection ( query );

  AssignFile(tmpFile,  uutilityParent.ApplicationDocumentsPath +'HealthCheck.html');
  rewrite(tmpFile);

  attendanceList.SQL.Clear;
  attendanceList.SQL.Add( 'select healthCheck.getList from dual' );
  attendanceList.Open;
  writeln(tmpFile, UTF8Encode (attendanceList.Fields[0].AsString));

  closeFile(tmpFile);
  ExecuteFile(uutilityParent.ApplicationDocumentsPath +'HealthCheck.html','','',SW_SHOWMAXIMIZED);
end;

procedure TFMain.wlog;
begin
 if NOT FProgramSettings.SQLLog.checked then exit;
 writelog(GetNowMarker +' '+ messageText);
end;

procedure TFMain.Znajjdwolnsal1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Zajêtoœæ sal';
  fmatrix.defaultSchema := 'R_Availibility';
  FMatrix.ShowModal;
end;

procedure TFMain.Zajto1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Zajêtoœæ grup';
  fmatrix.defaultSchema := 'G_Availibility';
  FMatrix.ShowModal;
end;

procedure TFMain.Zajtoscwyk1Click(Sender: TObject);
begin
  fmatrix.Caption := 'Zajêtoœæ wyk³adowców';
  fmatrix.defaultSchema := 'L_Availibility';
  FMatrix.ShowModal;
end;

procedure TFMain.GoToDateClick(Sender: TObject);
var selectedDate : TTimeStamp;
    acol, arow : integer;
begin
  if FSelectDate.showModalWithDefault( selectedDateTime ) =mrOK then begin

    selectedDate := DateTimeToTimeStamp( FSelectDate.date.DateTime );
    selectedDateTime :=  FSelectDate.date.DateTime;


    if convertGrid.DateToColRow(AObjectId, selectedDate.date, -1,  aCol, aRow) then begin
       grid.Col := aCol;
       grid.Row := aRow;
    end else begin
      SError('Nie ma takiej daty w bie¿¹cym rozk³adzie');
    end;
  end;
end;

procedure TFMain.PrevWeekClick(Sender: TObject);
begin
  goToNeighbourWeek(false);
end;

procedure TFMain.NextWeekClick(Sender: TObject);
begin
  goToNeighbourWeek(true);
end;

// z tygodnia powrót do grafika semestralnego
procedure TFMain.WeekUpClick(Sender: TObject);
begin
  BViewByWeekClick(WeekUp);
end;

procedure TFMain.EditPeriodClick(Sender: TObject);
var KeyValue : ShortString;
begin
  if isBlank(conPeriod.Text) then exit;
  KeyValue := conPeriod.Text;
  If PERIODSShowModalAsSingleRecord(aedit, KeyValue) = mrOK Then Begin
    conPeriodChange(conPeriod);
    deepRefreshDelayed;
  End;
end;

procedure TFMain.MenuItem4Click(Sender: TObject);
begin
   FLegend.SaveTimeTableNotes;
   dmodule.CommitTrans;
   Fsettings.FormShow(nil);
   Fsettings.BHtmlClick(nil);
end;

procedure TFMain.MenuItem11Click(Sender: TObject);
begin
  fmatrix.Caption := 'Zaawansowane: w³asny uk³ad';
  fmatrix.defaultSchema := 'WEEKLY';
  FMatrix.ShowModal;
end;

// Podgl¹d | Tygodniowy rozk³ad zajêæ (Plan lekcji)
procedure TFMain.WeeklySchoolPlan1Click(Sender: TObject);
begin
  UFWeeklySchoolPlan.showWeeklySchoolPlan;
end;

// Podgl¹d w uk³adzie tygodniowym: zamiast "Semestralny rozk³ad zajêæ" i planu lekcji
// jest "Tygodniowy rozk³ad zajêæ" (to samo polecenie co MenuItem4)
procedure TFMain.PPreviewPopup(Sender: TObject);
begin
  MenuItem4.Visible         := not FSettings.WeeklyView.Checked;
  WeeklySchoolPlan1.Visible := not FSettings.WeeklyView.Checked;
  WeeklyTimetable1.Visible  := FSettings.WeeklyView.Checked;
end;

procedure TFMain.autoExpandSelection;
var      myRect: TGridRect;
         bottom,top : integer;
  function findLast(e : integer) : integer;
  var orige : integer;
  begin
    orige := e;
    while (gridHiddenRows[e]) or (e=dm.maxHours) do
    begin
      e := e + 1;
    end;
    findLast :=  (e-1) - orige+1;
  end;
  function findFirst(e : integer) : integer;
  var orige : integer;
  begin
    orige := e;
    while (gridHiddenRows[e]=true) and (e<>1) do
    begin
      e := e - 1;
    end;
    findFirst := orige - e;
  end;
begin
 //autoExpandSelection:do
 //
 // zmienna hiddenRows powinna byc trzymana jako pole w okresie, dekoduj strin xxxx11xxx
 // opcjonalne zaznaczanie blokow
 // doc
 //
 exit;
 // autoExpandSelection issues:
 // 1. zaznaczanie blokow dziala dla wt?    NIE
 // 2. zaznaczani bloku nie diala jak zaznaczysz dwa wiersze
 // 3. zaznaczanie bloku nie dziala jak poruszysz kolkiem
 // 4. test copy paste: nie dziala kopiowanie gdy blok maja inna wartosc

 //spread selection down
 bottom := grid.Selection.bottom;
 convertGrid.ColRowToDate(AObjectId, TS,Zajecia,1,bottom);
 if zajecia >0 then begin
   if  (gridHiddenRows[zajecia] = false) and (gridHiddenRows[zajecia+1]=true) then begin
	  myRect.Left   := grid.Selection.Left;
	  myRect.Right  := grid.Selection.Right;
	  myRect.Top    := grid.Selection.Top;
	  myRect.Bottom := bottom + findLast(zajecia+1);
	  grid.Selection        := myRect;
   end;
 end;

 //spread selection from top and bottom
 top := grid.Selection.top;
 convertGrid.ColRowToDate(AObjectId, TS,Zajecia,1,top);
 if zajecia >0 then begin
   if (gridHiddenRows[zajecia]=true) then begin
	  myRect.Left   := grid.Selection.Left;
	  myRect.Right  := grid.Selection.Right;
	  myRect.Top    := top-findFirst(top);
	  myRect.Bottom := bottom+findLast(top+1);
   	grid.Selection        := myRect;
   end;
 end;
end;

function TFMain.gerThisPeriod: string;
begin
  result := 'where per_id='+ conPeriod.Text;
end;

procedure TFMain.CLASSES_ALLOWEDClick(Sender: TObject);
//var Shift: TShiftState;
begin
  //key := 13;
  //Shift := [];
  //GridKeyDown(nil, key, Shift);
end;

procedure TFMain.Wzbogacaniedanych1Click(Sender: TObject);
begin
  FDataEnrichment.showmodal;
end;

procedure TFMain.CopyPeriodDays(deleteExisting: boolean);
Var KeyValue : ShortString;
begin
  inherited;
  KeyValue := conPeriod.Text;
  If PERIODSShowModalAsSelect(KeyValue) = mrOK Then Begin
    if PeriodHolidaysReadOnly then begin SError('Nie masz uprawnieñ do modyfikacji dni wolnych w tym okresie'); exit; end;

    with dmodule.QWork do begin
      SQL.Clear;
      SQL.Add('begin planner_utils.clone_holidays (:source_per_id, :target_per_id, :delete_target); end;');
      Parameters.ParamByName('source_per_id').value := KeyValue;
      Parameters.ParamByName('target_per_id').value := conPeriod.Text;
      Parameters.ParamByName('delete_target').value := iif(deleteExisting, 'Y','N');
      execSQL;
    end;

    DeepRefreshImmediate('DeepRefreshButtonClick');
  End;
end;

procedure TFMain.Przedskopiowanieskasujistniajcedniwolne1Click(
  Sender: TObject);
begin
 if PeriodHolidaysReadOnly then begin SError('Nie masz uprawnieñ do modyfikacji dni wolnych w tym okresie'); exit; end;
 DModule.SQL('BEGIN delete from holiday_days where per_id='+conPeriod.Text+'; commit; END;');
 HolidaysQueueCnt := 5;
 HolidaysQueueTimer.Enabled := true;
 DeepRefreshImmediate('DeepRefreshButtonClick');
end;

procedure TFMain.Nieusuwajistniajcedniwolne1Click(Sender: TObject);
begin
  CopyPeriodDays(false);
end;

procedure TFMain.TTNavigatorTimer(Sender: TObject);
begin
  If NavigatorCnt = 1 Then Begin
    TTNavigator.Enabled := false;
    RefreshNavigatorImmediate;
  end;
  If NavigatorCnt > 0 Then NavigatorCnt := NavigatorCnt - 1;
end;

procedure TFMain.HolidaysQueueTimerTimer(Sender: TObject);
begin
  If HolidaysQueueCnt = 1 Then Begin
    HolidaysQueueTimer.Enabled := false;
    ReservationsCache.QueueCloneHolidaysToChilds;
  end;
  If HolidaysQueueCnt > 0 Then HolidaysQueueCnt := HolidaysQueueCnt - 1;
end;

procedure TFMain.Wersjonowanie1Click(Sender: TObject);
begin
  FVersion.ShowModal;
end;

procedure TFMain.setUserOrRoleId;
begin
  if dmodule.DbversionInstalled > 'VERSION 2025.12.15' then
    with dmodule.QWork do begin
      SQL.Clear;
      SQL.Add(
	    'begin '+ cr+
	    ' planner_utils.setUserOrRoleId (:pUserOrRoleId); '+ cr+
	    'end;'
	    );
      parameters.ParamByName('pUserOrRoleId').value    := getUserOrRoleId;
      execSQL;
    end;
end;

procedure TFMain.refreshGridAndLegend;
begin
  grid.Refresh;
  HeaderGrid.Visible := true;
  HeaderGrid.Refresh;
  refreshPanels;  //ZMIANA_20270712: was commented out -- legend (gridCounter) never refreshed after a class change; refreshPanels already has the correct Visible/ActivePage guard
end;

procedure TFMain.showbgroupsClick(Sender: TObject);
begin
  RefreshGrid;
end;

function TFMain.callExternalURL( objType: String ) : boolean;
var externalURL : String;
begin
  result := false;
  externalURL := dmodule.SingleValue('select value from system_parameters where name = '''+objType+'''');
  if externalURL = '' then  exit;
  FFloatingMessage.showModal('Uruchamiam Aplikacjê...');
  externalURL := searchAndReplace(externalURL,'{pla_id}', getUserOrRoleID);
  externalURL := searchAndReplace(externalURL,'{lec_id}', conlecturer.text);
  externalURL := searchAndReplace(externalURL,'{gro_id}', congroup.text);
  externalURL := searchAndReplace(externalURL,'{rom_id}', conResCat0.text);
  externalURL := searchAndReplace(externalURL,'{sub_id}', CONSUBJECT.text);
  externalURL := searchAndReplace(externalURL,'{per_id}', conPeriod.text);
  externalURL := searchAndReplace(externalURL,'{frm_id}', CONFORM.text);
  externalURL := searchAndReplace(externalURL,'{who_id}', dm.UserName);
  ShellExecute(Handle, 'open', PAnsiChar(externalURL), nil, nil, SW_SHOWNORMAL);
  result := true;
end;

procedure TFMain.LprofileObjectNameLClick(Sender: TObject);
begin
  callExternalURL('externalURL_LEC');
end;

procedure TFMain.LprofileObjectNameGClick(Sender: TObject);
begin
  callExternalURL('externalURL_GRO');
end;

procedure TFMain.LprofileObjectNameC1Click(Sender: TObject);
begin
  callExternalURL('externalURL_SUB');
end;

procedure TFMain.HeaderGridDrawCell(Sender: TObject; ACol, ARow: Integer;
  Rect: TRect; State: TGridDrawState);
  var cellType : integer;
begin
   headerGrid.Canvas.Font.Assign( gridFont.Font );
   If Not CanShow Then Exit;

   If isBlank(conPeriod.Text) Then Begin
      GridPanel.Visible := False;
      Exit;
   End;

   cellType := convertGrid.ColRowToDate(AObjectId, TS, Zajecia, ACol, Grid.TopRow {!} );
    if cellType = convOutOfRange  then begin HeaderGrid.Canvas.Brush.Color := clMenu; HeaderGrid.Canvas.FillRect(Rect); DrawCross(HeaderGrid, Rect); End else
    {ConvHeader, ConvClass}
    begin

    {ConvDayOfWeek}
    if (ACol = 0) then begin
      if TS.Date<>-1 then HeaderGrid.Canvas.TextOut(1+Rect.Left,1+Rect.Top,ShortDayNames[DayOfWeek(TimeStampToDateTime(TS))]);
    end;
    if (ACol >= 2) then begin
       headerGrid.Canvas.Brush.Color := clMenu;
       headerGrid.Canvas.FillRect(Rect);
       if  (ACol>0) and (ACol >=grid.Selection.Left) and (ACol <= grid.Selection.Right ) then HighLight (headerGrid, Rect);

       if convertGrid.convertMode = ConvWeekObjects then
         headerGrid.Canvas.TextOut(1+Rect.Left,1+Rect.Top, convertGrid.weekObjectName(ACol))
       else
       headerGrid.Canvas.TextOut(1+Rect.Left,1+Rect.Top
       , iif(FSettings.WeeklyView.Checked, '', GetDate(TS.Date))
       );
    end;


    end;

end;



// Tworzy tygodnie okresu periodId (PERIODS.SUB_PERIOD_PARENT = periodId, SUB_PERIOD_NUM = 1, 2, ...).
// Istniej¹ce tygodnie s¹ kasowane i tworzone od nowa (okres móg³ zmieniæ d³ugoœæ).
// Tygodnie dostaj¹ takie same uprawnienia widocznoœci (PER_PLA) jak okres. Wynik: ID tygodni (",").
function TFMain.createWeeks(periodId : string) : string;
begin
  Dmodule.QWork.ParamCheck := false;
  DModule.SQL(searchAndReplace(searchAndReplace(SQLCreateWeeks.Text, ':pid',periodId), ':plaid',getUserOrRoleID));
  result := '';
  DModule.openSQL('select id from periods where sub_period_parent = '+periodId);
  while not DModule.QWork.Eof do begin
    result := merge(result, DModule.QWork.Fields[0].AsString, ',');
    DModule.QWork.Next;
  end;
  // SQLCreateWeeks nadaje uprawnienie tylko osobie tworz¹cej - zast¹p je uprawnieniami okresu
  if result <> '' then
    DModule.SQL(
      'begin'+cr+
      '  delete from per_pla where per_id in ('+result+');'+cr+
      '  insert into per_pla (id, per_id, pla_id, access_type)'+cr+
      '  select perpla_seq.nextval, w.id, p.pla_id, p.access_type'+cr+
      '    from per_pla p, periods w'+cr+
      '   where p.per_id = '+periodId+' and w.id in ('+result+');'+cr+
      '  commit;'+cr+
      'end;');
end;

// Klikniêcie w HeaderGrid: semestr -> tydzieñ klikniêtej daty (brakuj¹ce tygodnie s¹ tworzone automatycznie),
// tydzieñ -> semestr (PERIODS.SUB_PERIOD_PARENT).
procedure TFMain.HeaderGridMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var aCol, aRow : integer;
begin
  if Button <> mbLeft then exit;
  HeaderGrid.MouseToCell(X, Y, aCol, aRow);
  if aCol < 0 then exit;
  switchSemesterWeek(aCol, false);
end;

// semestr -> tydzieñ daty z kolumny aCol (brakuj¹ce tygodnie s¹ tworzone automatycznie), tydzieñ -> semestr.
// firstWeekIfNoDate: kolumna bez daty (np. dzieñ/godzina) -> pierwszy tydzieñ semestru, inaczej nic nie rób
procedure TFMain.switchSemesterWeek(aCol : integer; firstWeekIfNoDate : boolean);
var r : integer;
    weekDate, periodId : string;

  function findWeek : string;
  begin
    if weekDate <> '' then
      result := dmodule.SingleValue('select min(id) from periods where sub_period_parent = '+conPeriod.Text+
                                    ' and '+weekDate+' between date_from and date_to')
    else
      result := visibleWeekId(conPeriod.Text, '', false);
  end;

  // obiekty w kolumnach (wyk³adowcy / grupy / sale): obiekt klikniêtej kolumny na pocz¹tek listy wyboru,
  // pozosta³e w dotychczasowej kolejnoœci - rozk³ad semestralny pokazuje wtedy jego zajêcia.
  // Bez odœwie¿ania (CanShow) - odœwie¿a zmiana okresu poni¿ej.
  procedure moveClickedObjectFirst(ids, names : TEdit);
  var clicked, id, newIds, newNames : string;
      t, n : integer;
      oldCanShow : boolean;
  begin
    clicked := convertGrid.weekObjectsInCols(aCol, aCol);
    if clicked = '' then exit;
    n := WordCount(ids.Text, [';']);
    if (n < 2) or (WordCount(names.Text, [';']) <> n) then exit;
    newIds   := clicked;
    newNames := convertGrid.weekObjectName(aCol);
    for t := 1 to n do begin
      id := ExtractWord(t, ids.Text, [';']);
      if id <> clicked then begin
        newIds   := merge(newIds,   id, ';');
        newNames := merge(newNames, ExtractWord(t, names.Text, [';']), ';');
      end;
    end;
    oldCanShow := CanShow;
    CanShow := false;
    try
      ids.Text   := newIds;
      names.Text := newNames;
    finally
      CanShow := oldCanShow;
    end;
  end;

begin
  if isBlank(conPeriod.Text) then exit;

  if FSettings.WeeklyView.Checked then begin
    periodId := weekParentPeriodId;
    if periodId = '' then begin
      SError('Nie znaleziono okresu, do którego nale¿y ten tydzieñ');
      exit;
    end;
    if convertGrid.convertMode = ConvWeekObjects then
      Case TabViewType.TabIndex Of
        0: moveClickedObjectFirst(ConLecturer, CONLECTURER_value);
        1: moveClickedObjectFirst(ConGroup,    CONGROUP_value);
        2: moveClickedObjectFirst(conResCat0,  conResCat0_value);
        3: moveClickedObjectFirst(conResCat1,  conResCat1_value);
      end;
  end else begin
    weekDate := '';
    if aCol >= 2 then // kolumny dnia i godziny nie maj¹ daty
      for r := 0 to Grid.RowCount-1 do
        if convertGrid.ColRowToDate(AObjectId, TS, Zajecia, aCol, r) in [ConvHeader, ConvClass] then begin
          weekDate := TSDateToOracle(TS);
          break;
        end;
    if (weekDate = '') and not firstWeekIfNoDate then exit;

    periodId := findWeek;
    if periodId = '' then begin
      createWeeks(conPeriod.Text);
      periodId := findWeek;
    end;
    if periodId = '' then begin
      SError('Nie mo¿na utworzyæ tygodnia dla wybranej daty');
      exit;
    end;
  end;

  conPeriod.Text := periodId;
  conPeriodChange(conPeriod);
  deepRefreshDelayed;
end;

// okres, do którego nale¿y bie¿¹cy tydzieñ (tydzieñ utworzony przez "Utwórz tygodnie")
function TFMain.weekParentPeriodId : string;
begin
  result := dmodule.SingleValue('select sub_period_parent from periods where id = '+conPeriod.Text);
end;

// pierwszy (wg SUB_PERIOD_NUM, descending - ostatni) tydzieñ okresu parentId spe³niaj¹cy numCondition, który nie jest
// ukryty w "Widocznoœæ tygodni" okresu (PERIODS.ATTRIBS_13: '-' = tydzieñ ukryty, wzorzec powtarzany - jak OmitWeeks
// w UUtilities.pas; tydzieñ nr n = n-ty tydzieñ od poniedzia³ku tygodnia, w którym zaczyna siê okres)
function TFMain.visibleWeekId(parentId, numCondition : string; descending : boolean) : string;
var vis : string;
    n : integer;
begin
  result := '';
  vis := weekVisibilityPattern(parentId);
  DModule.openSQL('select id, sub_period_num from periods where sub_period_parent = '+parentId+numCondition+
                  ' order by sub_period_num'+iif(descending, ' desc', ''));
  while not DModule.QWork.Eof do begin
    n := DModule.QWork.Fields[1].AsInteger;
    if isWeekVisible(vis, n) then begin
      result := DModule.QWork.Fields[0].AsString;
      exit;
    end;
    DModule.QWork.Next;
  end;
end;

// "Widocznoœæ tygodni" okresu (PERIODS.ATTRIBS_13) rozwiniêta jak w conPeriodChange: tydzieñ nr n (SUB_PERIOD_NUM) jest
// ukryty, gdy n <= length(result) i result[n] = '-'
function TFMain.weekVisibilityPattern(periodId : string) : string;
begin
  result := expandWeekVisibility(dmodule.SingleValue('select attribs_13 from periods where id = '+periodId));
end;

// przycisk "PrzejdŸ do tygodnia" (okres inny ni¿ tydzieñ): lista tygodni okresu. Tygodnie s¹ tworzone od nowa
// tylko wtedy, gdy nie odpowiadaj¹ okresowi (liczba, numeracja, zakres dat) - inaczej ka¿de klikniêcie
// dok³ada³oby rekordy do PER_PLA i historii zmian
procedure TFMain.WeekDownClick(Sender: TObject);
var vis, periodId : string;
    n : integer;
    item : TMenuItem;
    p : TPoint;
begin
  if isBlank(conPeriod.Text) then exit;
  periodId := conPeriod.Text;
  // uk³ad tygodnia: tygodnie semestru, do którego nale¿y bie¿¹cy tydzieñ - bez tworzenia ich od nowa
  // (skasowa³oby to ogl¹dany tydzieñ)
  if FSettings.WeeklyView.Checked then begin
    periodId := weekParentPeriodId;
    if periodId = '' then begin
      SError('Nie znaleziono okresu, do którego nale¿y ten tydzieñ');
      exit;
    end;
  end else
  if dmodule.SingleValue(
       'select case when count(w.id) = (trunc(p.date_to, ''IW'') - trunc(p.date_from, ''IW'')) / 7 + 1'+
       '             and min(w.sub_period_num) = 1 and max(w.sub_period_num) = count(w.id)'+
       '             and min(w.date_from) = p.date_from and max(w.date_to) = p.date_to then ''OK'' end'+
       '  from periods p, periods w'+
       ' where p.id = '+periodId+' and w.sub_period_parent(+) = p.id'+
       ' group by p.date_from, p.date_to') <> 'OK' then
    createWeeks(periodId);

  vis := weekVisibilityPattern(periodId);
  WeeksPopup.Items.Clear;
  DModule.openSQL('select id, name, sub_period_num from periods where sub_period_parent = '+periodId+' order by sub_period_num');
  while not DModule.QWork.Eof do begin
    n := DModule.QWork.Fields[2].AsInteger;
    item := TMenuItem.Create(WeeksPopup);
    item.Caption := StringReplace(DModule.QWork.Fields[1].AsString, '&', '&&', [rfReplaceAll]);
    if not isWeekVisible(vis, n) then item.Caption := item.Caption + '   (niewidoczny)';
    item.Hint    := DModule.QWork.Fields[0].AsString; // ID tygodnia
    item.Checked := item.Hint = conPeriod.Text;          // bie¿¹cy tydzieñ (uk³ad tygodnia)
    item.OnClick := WeeksPopupItemClick;
    WeeksPopup.Items.Add(item);
    DModule.QWork.Next;
  end;
  if WeeksPopup.Items.Count = 0 then begin
    SError('Nie mo¿na utworzyæ tygodni dla tego okresu');
    exit;
  end;
  p.X := 0;
  p.Y := WeekDown.Height;
  p   := WeekDown.ClientToScreen(p);
  WeeksPopup.Popup(p.X, p.Y);
end;

// wybór tygodnia z listy = wybór okresu w oknie CONPERIOD_VALUE
procedure TFMain.WeeksPopupItemClick(Sender: TObject);
begin
  selectPeriod((Sender as TMenuItem).Hint);
end;

// jak wybór okresu w oknie CONPERIOD_VALUE (BitBtnPERClick)
procedure TFMain.selectPeriod(periodId : string);
begin
  conPeriod.Text := periodId;
  conPeriodChange(conPeriod);
  deepRefreshDelayed;
  applyPeriodRole;
end;

// przyciski << >> (okres = tydzieñ): poprzedni / nastêpny tydzieñ tego samego okresu (SUB_PERIOD_NUM),
// z pominiêciem tygodni ukrytych w "Widocznoœæ tygodni" okresu (np. tylko tygodnie parzyste)
procedure TFMain.goToNeighbourWeek(forward : boolean);
var parentId, weekId : string;
begin
  if isBlank(conPeriod.Text) or not FSettings.WeeklyView.Checked then exit;
  parentId := weekParentPeriodId;
  if parentId = '' then begin
    SError('Nie znaleziono okresu, do którego nale¿y ten tydzieñ');
    exit;
  end;
  weekId := visibleWeekId(parentId,
    ' and sub_period_num '+iif(forward, '>', '<')+' (select sub_period_num from periods where id = '+conPeriod.Text+')',
    not forward);
  if weekId = '' then begin
    SError(iif(forward, 'To jest ostatni widoczny tydzieñ okresu', 'To jest pierwszy widoczny tydzieñ okresu'));
    exit;
  end;
  conPeriod.Text := weekId;
  conPeriodChange(conPeriod);
  deepRefreshDelayed;
end;

// przyciski obok pola okresu (CONPERIOD_VALUE): semestr - EditPeriod i WeekDown; tydzieñ - << ^ v >> i synchronizacja
// tygodni (pole okresu wê¿sze o jeden przycisk, ¿eby wszystkie zmieœci³y siê przed BitBtnPER)
// przyciski okresu wewn¹trz pola CONPERIOD_VALUE, przy prawej krawêdzi (jak przyciski pól wyboru - embedRorButtons):
// uk³ad semestralny - EditPeriod, WeekDown; uk³ad tygodniowy - PrevWeek, WeekUp, WeekDown, NextWeek, WeekSync
// (EditPeriod ukryty - SetVisibles). Przyciski le¿¹ na panelu w polu: TSpeedButton nie ma w³asnego okna, a WeekSync
// musi zostaæ przyciskiem dwustanowym. Pole dostaje prawy margines na szerokoœæ przycisków.
procedure TFMain.layoutPeriodButtons;
const W = 21;
var x, i : integer;
    pnl  : TPanel;
    all  : array[0..5] of TSpeedButton;
    order: array of TSpeedButton;
begin
  all[0] := EditPeriod; all[1] := PrevWeek; all[2] := WeekUp; all[3] := WeekDown; all[4] := NextWeek; all[5] := WeekSync;
  pnl := TPanel(CONPERIOD_VALUE.FindComponent('periodButtons'));
  if pnl = nil then begin
    pnl := TPanel.Create(CONPERIOD_VALUE);
    pnl.Name        := 'periodButtons';
    pnl.Caption     := '';
    pnl.BevelOuter  := bvNone;
    pnl.ParentBackground := false;
    pnl.ParentColor := false;
    pnl.Color       := CONPERIOD_VALUE.Color;
    pnl.Parent      := CONPERIOD_VALUE;
    pnl.Anchors     := [akTop, akRight];
    for i := 0 to High(all) do all[i].Parent := pnl;
  end;
  if FSettings.WeeklyView.Checked then begin
    SetLength(order, 5);
    order[0] := PrevWeek; order[1] := WeekUp; order[2] := WeekDown; order[3] := NextWeek; order[4] := WeekSync;
  end else begin
    SetLength(order, 2);
    order[0] := EditPeriod; order[1] := WeekDown;
  end;
  x := 0;
  for i := 0 to High(order) do
    if order[i].Visible then begin
      order[i].SetBounds(x, 0, W, CONPERIOD_VALUE.ClientHeight);
      x := x + W;
    end;
  pnl.SetBounds(CONPERIOD_VALUE.ClientWidth - x, 0, x, CONPERIOD_VALUE.ClientHeight);
  pnl.Visible := x > 0;
  SendMessage(CONPERIOD_VALUE.Handle, EM_SETMARGINS, EC_RIGHTMARGIN, MakeLong(0, x + 2));
end;

// ---------------------------------------------------------------------------------------------------------------
// Synchronizacja tygodni (przycisk WeekSync w uk³adzie tygodnia, zob. UWeekSync): dodanie, edycja, usuniêcie,
// operacje grupowe, przesuniêcie i kopia zajêæ w bie¿¹cym tygodniu s¹ powtarzane w pozosta³ych widocznych
// tygodniach okresu - na zasadzie wszystko albo nic. Zmiana trafia do ka¿dego widocznego tygodnia bez wzglêdu na
// to, co w nim jest: odpowiedniki (weekSyncCounterparts) to wszystko, co zajmuje te same komórki, a nowa wersja
// zajêcia powstaje tak¿e w tygodniach, w których komórka by³a pusta (z kontrol¹ konfliktów i dni wolnych).
// ---------------------------------------------------------------------------------------------------------------

procedure TFMain.WeekSyncClick(Sender: TObject);
begin
  syncWeeks.invalidate;
  if WeekSync.Down then begin
    if not syncWeeks.hasOtherWeeks(conPeriod.Text) then begin
      WeekSync.Down := false; // odmowa w³¹czenia - stan sprzed klikniêcia
      SError('Ten tydzieñ nie ma innych widocznych tygodni, z którymi mo¿na synchronizowaæ zmiany.'+cr+
             '(Tygodnie okresu tworzy przycisk "Utwórz tygodnie" w oknie Okresy.)');
      exit;
    end;
    FWarning.showMessage('WeekSyncOn',
           'Wszystkie Twoje zmiany bêd¹ synchronizowane z innymi widocznymi tygodniami.'+cr+
           'Aby wy³¹czyæ synchronizowanie naciœnij ponownie przycisk "Synchronizacja tygodni".');
  end;
  SetSystemParam(weekSyncParam, iif(WeekSync.Down, '+', '-'));
  currSelectedArea := '';      // wolne zasoby (tmp_selected_dates) - z innymi tygodniami albo bez nich
  BusyClassesCache.ClearCache; // czerwone kropki - zajêtoœæ tak¿e w innych tygodniach albo tylko w bie¿¹cym
  RefreshGrid;
end;

function TFMain.weekSyncActive : boolean;
begin
  result := WeekSync.Down and FSettings.WeeklyView.Checked and not isBlank(conPeriod.Text);
end;

// ten sam termin w pozosta³ych widocznych tygodniach, w których wolno planowaæ (bez synchronizacji: pusta lista)
function TFMain.weekSyncDays(day, hour : integer) : TDayList;
begin
  result := nil;
  if weekSyncActive then result := syncWeeks.otherWeekDays(conPeriod.Text, day, hour, true);
end;

// odpowiedniki zajêcia w pozosta³ych widocznych tygodniach: ten sam dzieñ tygodnia i godzina, przedmiot, forma,
// w³aœciciel oraz ci sami wyk³adowcy, grupy i zasoby (bez synchronizacji: pusta lista)
function TFMain.weekSyncSiblings(const aClass : TClass_) : TClassArray;
var days : TDayList;
    dayList, ids : string;
    t, status : integer;
    sibling : TClass_;

  // te same ID niezale¿nie od kolejnoœci
  function sameIds(ids1, ids2 : string) : boolean;
  var list1, list2 : TStringList;
      i : integer;
  begin
    list1 := TStringList.Create;
    list2 := TStringList.Create;
    try
      list1.Sorted := true;
      list2.Sorted := true;
      for i := 1 to WordCount(ids1, [';']) do list1.Add(ExtractWord(i, ids1, [';']));
      for i := 1 to WordCount(ids2, [';']) do list2.Add(ExtractWord(i, ids2, [';']));
      result := list1.Text = list2.Text;
    finally
      list1.Free;
      list2.Free;
    end;
  end;

begin
  result := nil;
  days   := nil;
  if not weekSyncActive then exit;
  days := syncWeeks.otherWeekDays(conPeriod.Text, aClass.day.Date, aClass.hour, false);
  dayList := '';
  for t := 0 to High(days) do dayList := merge(dayList, TSDateToOracle(dayToTimeStamp(days[t])), ',');
  if dayList = '' then exit;

  ids := '';
  DModule.openSQL('select id from classes where day in ('+dayList+') and hour = '+IntToStr(aClass.hour)+
                  ' and nvl(sub_id, 0) = '+IntToStr(aClass.sub_id)+' and for_id = '+IntToStr(aClass.for_id)+
                  ' and owner = '''+StringReplace(aClass.owner, '''', '''''', [rfReplaceAll])+'''');
  while not DModule.QWork.Eof do begin
    ids := merge(ids, DModule.QWork.Fields[0].AsString, ';');
    DModule.QWork.Next;
  end;
  // DBGetClassByClassId korzysta z QWork - dopiero po odczytaniu wszystkich ID
  for t := 1 to WordCount(ids, [';']) do begin
    DBGetClassByClassId(ExtractWord(t, ids, [';']), status, sibling);
    if (status = ClassFound)
       and sameIds(sibling.calc_lec_ids, aClass.calc_lec_ids)
       and sameIds(sibling.calc_gro_ids, aClass.calc_gro_ids)
       and sameIds(sibling.calc_rom_ids, aClass.calc_rom_ids) then begin
      SetLength(result, Length(result) + 1);
      result[High(result)] := sibling;
    end;
  end;
end;

// odpowiedniki zajêcia w pozosta³ych widocznych tygodniach - to, co zmiana w bie¿¹cym tygodniu ma tam zast¹piæ
// albo usun¹æ: w tym samym dniu tygodnia i godzinie wszystkie zajêcia z komórek zajêcia w bie¿¹cym uk³adzie
// (te same wyk³adowcy / grupy / zasoby - wg zak³adki), bez wzglêdu na przedmiot, formê i pozosta³e obiekty,
// a tak¿e zajêcia identyczne (weekSyncSiblings). Dziêki temu zmiana trafia do ka¿dego tygodnia tak¿e wtedy,
// gdy tygodnie ró¿ni¹ siê rêcznymi zmianami. Bez synchronizacji: pusta lista
function TFMain.weekSyncCounterparts(const aClass : TClass_) : TClassArray;
var days : TDayList;
    dayList, ids, objIds, idList, tableName, colName, newIds : string;
    t, status : integer;
    found : TClass_;
begin
  result := nil;
  days   := nil;
  if not weekSyncActive then exit;
  result := weekSyncSiblings(aClass);
  ids := '';
  for t := 0 to High(result) do ids := merge(ids, IntToStr(result[t].id), ';');

  Case TabViewType.TabIndex Of
    0:    begin tableName := 'LEC_CLA'; colName := 'LEC_ID'; objIds := aClass.calc_lec_ids; end;
    1:    begin tableName := 'GRO_CLA'; colName := 'GRO_ID'; objIds := aClass.calc_gro_ids; end;
    2, 3: begin tableName := 'ROM_CLA'; colName := 'ROM_ID'; objIds := aClass.calc_rom_ids; end;
  else objIds := '';
  end;
  if objIds = '' then exit;

  days := syncWeeks.otherWeekDays(conPeriod.Text, aClass.day.Date, aClass.hour, false);
  dayList := '';
  for t := 0 to High(days) do dayList := merge(dayList, TSDateToOracle(dayToTimeStamp(days[t])), ',');
  if dayList = '' then exit;

  idList := '';
  for t := 1 to WordCount(objIds, [';']) do
    idList := merge(idList, IntToStr(StrToIntDef(ExtractWord(t, objIds, [';']), -1)), ',');

  DModule.openSQL('select distinct cla_id from '+tableName+' where '+colName+' in ('+idList+')'+
                  ' and day in ('+dayList+') and hour = '+IntToStr(aClass.hour));
  newIds := '';
  while not DModule.QWork.Eof do begin
    if not ExistsValue(ids, [';'], DModule.QWork.Fields[0].AsString) then newIds := merge(newIds, DModule.QWork.Fields[0].AsString, ';');
    DModule.QWork.Next;
  end;
  // DBGetClassByClassId korzysta z QWork - dopiero po odczytaniu wszystkich ID
  for t := 1 to WordCount(newIds, [';']) do begin
    DBGetClassByClassId(ExtractWord(t, newIds, [';']), status, found);
    if status = ClassFound then begin
      SetLength(result, Length(result) + 1);
      result[High(result)] := found;
    end;
  end;
end;

// wszystko albo nic: w trakcie operacji synchronizowanej (tak¿e gdy otwarte jest okno konfliktów) automatyczny
// zapis nie mo¿e zatwierdziæ jej czêœci. Wynik: poprzedni stan AutoSaver.Enabled dla weekSyncBatchEnd
function TFMain.weekSyncBatchBegin : boolean;
begin
  result := AutoSaver.Enabled;
  if weekSyncActive then AutoSaver.Enabled := false;
end;

procedure TFMain.weekSyncBatchEnd(autoSaverWasEnabled : boolean);
begin
  AutoSaver.Enabled := autoSaverWasEnabled;
end;

// uk³ad tygodnia bez synchronizacji: przy dodawaniu/edycji zajêæ raz dziennie pytanie o jej w³¹czenie
procedure TFMain.askWeekSyncOnceADay;
const paramName = 'MESSAGE.WEEK_SYNC_QUESTION';
begin
  if (not WeekSync.Visible) or WeekSync.Down then exit;
  if GetSystemParam(paramName) = DateToYYYYMMDD(SysUtils.Date) then exit;
  if not syncWeeks.hasOtherWeeks(conPeriod.Text) then exit;
  SetSystemParam(paramName, DateToYYYYMMDD(SysUtils.Date));
  if question('Czy chcesz aby zmiany by³y synchronizowane z innymi tygodniami?') = id_yes then begin
    WeekSync.Down := true;
    WeekSyncClick(WeekSync);
  end;
end;

procedure TFMain.HighLight(var grid : TDrawGrid; Rect: TRect);
begin
	 grid.Canvas.Pen.Color := clGray;
   grid.Canvas.Brush.Color := clGray;
   grid.Canvas.Font.Color := clWhite;
   //orig := Grid.Canvas.Pen.Mode;
   //Grid.Canvas.Pen.Mode  := pmXor;
   grid.Canvas.Rectangle(Rect);
   //Grid.Canvas.Pen.Mode := orig;
end;

Procedure TFMain.DrawCross(Var grid : TDrawGrid; Rect : TRect);
Begin
 grid.Canvas.Pen.Color := clBlack;
 grid.Canvas.MoveTo(Rect.Left,Rect.Top);
 grid.Canvas.LineTo(Rect.Right,Rect.Bottom);
 grid.Canvas.MoveTo(Rect.Right,Rect.Top);
 grid.Canvas.LineTo(Rect.Left,Rect.Bottom);
End;

procedure TFMain.GridTopLeftChanged(Sender: TObject);
begin
 HeaderGrid.col := Grid.Selection.Left;
 HeaderGrid.LeftCol := Grid.LeftCol;
 HeaderGrid.Refresh;
end;


initialization
  Randomize;
  PrevCol := 0;
  PrevRow := 0;
end.

