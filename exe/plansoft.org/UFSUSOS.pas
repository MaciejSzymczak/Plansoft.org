unit UFSUSOS;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, UFormConfig, StdCtrls, Buttons, ExtCtrls, Grids, DBGrids,
  RXDBCtrl, DB, ADODB, ComCtrls, Menus, ImgList;

type
  TFUSOS = class(TFormConfig)
    Panel1: TPanel;
    BZamknij: TBitBtn;
    Panel2: TPanel;
    Source: TDataSource;
    QueryLog: TADOQuery;
    PageControl1: TPageControl;
    TabSheet1: TTabSheet;
    TabSheet2: TTabSheet;
    Label2: TLabel;
    USOS_HOURS_PER_DAY: TEdit;
    LRESCAT_COMB_ID: TLabel;
    RESCAT_COMB_ID_VALUE: TEdit;
    RESCAT_COMB_IDSel: TBitBtn;
    RESCAT_COMB_ID: TEdit;
    Label3: TLabel;
    USOS_INTEGRATION_USER: TEdit;
    USOS_CYKL: TEdit;
    LUSOS_PLAN_ONLY_CYKL: TLabel;
    USOS_PLAN_ONLY_CYKL: TEdit;
    LPlanOnlyInfo: TLabel;
    Label1: TLabel;
    BStage1: TBitBtn;
    Label4: TLabel;
    USOS_ONLINE: TEdit;
    BStage2Plan: TBitBtn;
    CleanUpMode: TCheckBox;
    PageControl2: TPageControl;
    TabSheet3: TTabSheet;
    TSNotSent: TTabSheet;
    Grid: TRxDBGrid;
    DSQueryNotSent: TDataSource;
    GridNotSent: TRxDBGrid;
    Panel4: TPanel;
    BitBtn4: TBitBtn;
    ppexport: TPopupMenu;
    ExportEasy: TMenuItem;
    ExportHtml: TMenuItem;
    ImageList: TImageList;
    N1: TMenuItem;
    PodgldzapytaniaSQLZaawansowane1: TMenuItem;
    TSSent: TTabSheet;
    Panel3: TPanel;
    BitBtn5: TBitBtn;
    Panel5: TPanel;
    BitBtn6: TBitBtn;
    GridSent: TRxDBGrid;
    QuerySent: TADOQuery;
    DSSent: TDataSource;
    SpeedButton1: TSpeedButton;
    USOS_PACKAGE_NAME: TEdit;
    Label5: TLabel;
    BVersion: TBitBtn;
    attendanceList: TADOQuery;
    QueryNotSent: TADOQuery;
    BStage3_version2: TBitBtn;
    procedure BZamknijClick(Sender: TObject);
    procedure RESCAT_COMB_IDSelClick(Sender: TObject);
    procedure RESCAT_COMB_IDChange(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure BStage2PlanClick(Sender: TObject);
    procedure PageControl2Change(Sender: TObject);
    procedure BitBtn4Click(Sender: TObject);
    procedure ExportEasyClick(Sender: TObject);
    procedure ExportHtmlClick(Sender: TObject);
    procedure PodgldzapytaniaSQLZaawansowane1Click(Sender: TObject);
    procedure SpeedButton1Click(Sender: TObject);
    procedure PageControl1Changing(Sender: TObject;
      var AllowChange: Boolean);
    procedure BVersionClick(Sender: TObject);
    procedure USOS_PLAN_ONLY_CYKLChange(Sender: TObject);
    procedure BStage3_version2Click(Sender: TObject);
    procedure BStage1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    Procedure SaveParams;
  public
    readyFlag : boolean;
    usosPs : boolean;
    procedure setup;
    function roleProvided : boolean;
    procedure interfaceDictonariesFromUSOS;
    function  interfaceLecturersToUSOS(palways_flag : string) : boolean;
    procedure interfacePlanFromUSOS;
    procedure interfaceScheduleToUSOS;
  end;

var
  FUSOS: TFUSOS;

implementation

{$R *.dfm}

Uses AutoCreate, DM, UUtilityParent, UProgress, UFFloatingMessage, UFMain,
  FVersions;


{  **********************************************************  }
{  **********          API - BEGIN             **************  }
{  **********************************************************  }


procedure TFUSOS.Setup;
begin
  PageControl2.TabIndex := 0;
  PageControl1.TabIndex := 0;
  USOS_CYKL.text          := NVL( dmodule.dbgetSystemParam(fmain.getUserOrRoleId+':USOS_CYKL'), {for backward compatibility} dmodule.dbgetSystemParam('USOS_CYKL') );
  USOS_PLAN_ONLY_CYKL.text:= NVL( dmodule.dbgetSystemParam(fmain.getUserOrRoleId+':USOS_PLAN_ONLY_CYKL'), dmodule.dbgetSystemParam('USOS_PLAN_ONLY_CYKL') );
  USOS_PLAN_ONLY_CYKLChange(nil);
  RESCAT_COMB_ID.text     := dmodule.dbgetSystemParam('USOS_RESCAT_COMB_ID');
  USOS_HOURS_PER_DAY.text := dmodule.dbgetSystemParam('USOS_HOURS_PER_DAY');
  USOS_INTEGRATION_USER.text := dmodule.dbgetSystemParam('USOS_INTEGRATION_USER');
  USOS_ONLINE.text := dmodule.dbgetSystemParam('USOS_ONLINE');
  USOS_PACKAGE_NAME.text := dmodule.dbgetSystemParam('USOS_PACKAGE_NAME');
  QueryLog.Active := true;
  TSNotSent.TabVisible := false;
  usosPs := AnsiUpperCase(USOS_PACKAGE_NAME.Text)='USOS_PS';
  TSSent.TabVisible := false;
  readyFlag := true;
end;

function TFUSOS.roleProvided: boolean;
var tmpFile : textfile;
begin
  if not readyFlag then Setup;
  result := true;

  if usosPs then begin
    if  (Pos('USOS', AnsiUpperCase(fmain.CONROLE_VALUE.Text)) = 0) then begin
      SError('Przed uruchomieniem integracji wybierz autoryzacjê, której nazwa zawiera s³owo USOS');
      result := false;
      exit;
    End;

    if Dmodule.SingleValue('select rep_usos_overlaps.errors from dual')<>'0' then begin
      if not CanOverwriteFile( uutilityParent.ApplicationDocumentsPath +'rep_usos_overlaps.html' ) then begin
        result := false;
        exit;
      end;
      AssignFile(tmpFile,  uutilityParent.ApplicationDocumentsPath +'rep_usos_overlaps.html');
      rewrite(tmpFile);
      attendanceList.SQL.Clear;
      attendanceList.SQL.Add( 'select rep_usos_overlaps.getList from dual' );
      attendanceList.Open;
      writeln(tmpFile, UTF8Encode (attendanceList.Fields[0].AsString));
      closeFile(tmpFile);
      ExecuteFile(uutilityParent.ApplicationDocumentsPath +'rep_usos_overlaps.html','','',SW_SHOWMAXIMIZED);
      SError('Autoryzacje USOS nie mog¹ wspó³dzieliæ przedmiotów z innymi autoryzacjami USOS');

      result := false;
      exit;
    end;
  end;
end;

procedure TFUSOS.interfaceDictonariesFromUSOS;
begin
if not roleProvided then exit;

FProgress.ShowInfo('USOS: pobieranie s³owników');
FProgress.ProgressBar.Position :=  50;
FProgress.Refresh;

    SaveParams;

    if UpperCase(USOS_PACKAGE_NAME.Text)='USOS' then begin
      //old version, no parameter puserOrRoleId
      dmodule.sql('begin '+USOS_PACKAGE_NAME.Text+'.integration_from_usos_dict (:pCleanYpMode); end;'
            ,'pCleanYpMode='+iif(CleanUpMode.Checked,'Y','N')
      );
    end else begin
      //new version
      dmodule.sql('begin '+USOS_PACKAGE_NAME.Text+'.integration_from_usos_dict (:pCleanYpMode, :puserOrRoleId ); end;'
            ,'pCleanYpMode='+iif(CleanUpMode.Checked,'Y','N')
            +';puserOrRoleId='+fMain.getUserOrRoleId
      );
    end;

    QueryLog.Close;
    QueryLog.Open;
    PageControl2.TabIndex := 0;

FProgress.Hide;
end;

function TFUSOS.interfaceLecturersToUSOS(palways_flag : string) : boolean;
begin
  result := false;
  if not roleProvided then exit;
  FProgress.ShowInfo('USOS: wysy³anie prowadz¹cych');
  FProgress.ProgressBar.Position :=  30;
  FProgress.Refresh;

  SaveParams;

  dmodule.sql('begin usos_dz_prowadzacy_grup.insertRecords ( :puserOrRoleId, :palways_flag ); end;'
     ,'puserOrRoleId='+fMain.getUserOrRoleId
     +';palways_flag='+palways_flag
  );


  QueryLog.Close;
  QueryLog.Open;
  PageControl2.TabIndex := 0;

  FProgress.Hide;
  result := true;
end;

procedure TFUSOS.interfacePlanFromUSOS;
begin
  if not roleProvided then exit;
  FProgress.ShowInfo('USOS: pobieranie planu');
  FProgress.ProgressBar.Position :=  50;
  FProgress.Refresh;

  SaveParams;

  if UpperCase(USOS_PACKAGE_NAME.Text)='USOS' then begin
     //old version, no parameter puserOrRoleId
    dmodule.sql('begin '+USOS_PACKAGE_NAME.Text+'.integration_from_usos_plan (:pCleanYpMode ); end;'
          ,'pCleanYpMode='+iif(CleanUpMode.Checked,'Y','N')
    );
  end else begin
    //new version
    dmodule.sql('begin '+USOS_PACKAGE_NAME.Text+'.integration_from_usos_plan (:pCleanYpMode, :puserOrRoleId ); end;'
          ,'pCleanYpMode='+iif(CleanUpMode.Checked,'Y','N')
          +';puserOrRoleId='+fMain.getUserOrRoleId
    );
  end;


  QueryLog.Close;
  QueryLog.Open;
  PageControl2.TabIndex := 0;

  FProgress.Hide;
end;

procedure TFUSOS.interfaceScheduleToUSOS;
begin
if not roleProvided then exit;
FProgress.ShowInfo('USOS: wysy³anie rozk³adu zajêæ');
FProgress.ProgressBar.Position :=  70;
FProgress.Refresh;

    PageControl2.TabIndex := 0;
    SaveParams;

    if UpperCase(USOS_PACKAGE_NAME.Text)='USOS' then begin
      //old version, no parameter puserOrRoleId
      dmodule.sql('begin '+USOS_PACKAGE_NAME.Text+'.integration_to_usos (:pCleanYpMode ); end;'
            ,'pCleanYpMode='+iif(CleanUpMode.Checked,'Y','N')
      );
    end else begin
      //new version
      dmodule.sql('begin '+USOS_PACKAGE_NAME.Text+'.integration_to_usos (:pCleanYpMode, :puserOrRoleId ); end;'
            ,'pCleanYpMode='+iif(CleanUpMode.Checked,'Y','N')
            +';puserOrRoleId='+fMain.getUserOrRoleId
      );
    end;


    QueryLog.Close;
    QueryLog.Open;
    PageControl2.TabIndex := 0;

FProgress.Hide;
TSNotSent.TabVisible := true;
if (usosPs=false) then
  TSSent.TabVisible := true;
end;

{  **********************************************************  }
{  **********          API - END               **************  }
{  **********************************************************  }


procedure TFUSOS.BZamknijClick(Sender: TObject);
begin
  Status.Caption := 'Zapisywanie parametrów...';
  Status.Refresh;
  SaveParams;
  Status.Caption := 'Zamykanie okna...';
  Status.Refresh;
  Close;
end;

procedure TFUSOS.RESCAT_COMB_IDSelClick(Sender: TObject);
Var ID : ShortString;
begin
  ID := RESCAT_COMB_ID.Text;
  If TT_RESCAT_COMBINATIONSShowModalAsSelect(ID) = mrOK Then RESCAT_COMB_ID.Text := ID;
end;

procedure TFUSOS.RESCAT_COMB_IDChange(Sender: TObject);
begin
    if  (RESCAT_COMB_ID.text <> '') then dmodule.RefreshLookupEdit(Self, TControl(Sender).Name,'tt_planner.get_resource_cat_names(ID)','TT_RESCAT_COMBINATIONS','');
end;


procedure TFUSOS.FormShow(Sender: TObject);
begin
  inherited;
  setup;
end;

procedure TFUSOS.SaveParams;
  procedure progress(x : string);
  begin
    Status.Caption := x;
    Status.Refresh;
  end;
begin
  progress('USOS_CYKL');
  dmodule.dbSetSystemParam('USOS_CYKL', USOS_CYKL.text);
  dmodule.dbSetSystemParam(fmain.getUserOrRoleId+':USOS_CYKL', USOS_CYKL.text);
  progress('USOS_PLAN_ONLY_CYKL');
  dmodule.dbSetSystemParam('USOS_PLAN_ONLY_CYKL', Trim(USOS_PLAN_ONLY_CYKL.text));
  dmodule.dbSetSystemParam(fmain.getUserOrRoleId+':USOS_PLAN_ONLY_CYKL', Trim(USOS_PLAN_ONLY_CYKL.text));
  progress('USOS_RESCAT_COMB_ID');
  dmodule.dbSetSystemParam('USOS_RESCAT_COMB_ID', RESCAT_COMB_ID.text);
  progress('USOS_HOURS_PER_DAY');
  dmodule.dbSetSystemParam('USOS_HOURS_PER_DAY', USOS_HOURS_PER_DAY.text);
  progress('USOS_INTEGRATION_USER');
  dmodule.dbSetSystemParam('USOS_INTEGRATION_USER', USOS_INTEGRATION_USER.text);
  progress('USOS_ONLINE');
  dmodule.dbSetSystemParam('USOS_ONLINE', USOS_ONLINE.text);
  progress('USOS_PACKAGE_NAME');
  dmodule.dbSetSystemParam('USOS_PACKAGE_NAME', USOS_PACKAGE_NAME.text);
end;


procedure TFUSOS.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  inherited;
  SaveParams;
end;


procedure TFUSOS.PageControl2Change(Sender: TObject);
Var activeTab : integer;
    DateFrom : string;
    DateTo : string;
begin
  FProgress.ShowInfo('USOS: wczytywanie danych');
  FProgress.ProgressBar.Position :=  50;
  FProgress.Refresh;

  activeTab := PageControl2.TabIndex;

  if (activeTab=0) then begin
   QueryLog.Close;
   QueryLog.Open;
  end;


  if (activeTab=1) then begin
    With dmodule do begin
      //select value from system_parameters where name like ''USOS_CYKL%''
      SingleValue('select TO_CHAR(DATE_FROM,''YYYY/MM/DD''),TO_CHAR(DATE_TO,''YYYY/MM/DD'') from periods where integration_id = '''+USOS_CYKL.Text+'''');
      //SingleValue('select TO_CHAR(DATE_FROM,''YYYY/MM/DD''),TO_CHAR(DATE_TO,''YYYY/MM/DD'') from periods where rownum =1');
      if dmodule.QWork.RecordCount = 0 then begin
        FProgress.Hide;
        SError('Nie odnaleziono okresu o podanym kodzie cyklu:'+USOS_CYKL.Text);
        exit;
      end;
      DateFrom := 'TO_DATE('''+QWork.Fields[0].AsString+''',''YYYY/MM/DD'')';
      DateTo   := 'TO_DATE('''+QWork.Fields[1].AsString+''',''YYYY/MM/DD'')';
    end;

    DM.macros.setMacro( QueryNotSent, 'DATE_FROM', DateFrom);
    DM.macros.setMacro( QueryNotSent, 'DATE_TO', DateTo);
    DM.macros.setMacro( QueryNotSent, 'PLA_ID', fmain.getUserOrRoleID);


    QueryNotSent.Close;
    try
    QueryNotSent.Open;
    except
      FProgress.Hide;
      copyToClipboard(  QueryNotSent.SQL.Text);
      SError(QueryNotSent.SQL.Text);
      raise;
    end;
  end;


  if (activeTab=2) then begin
    QuerySent.Close;
    try
    QuerySent.Open;
    except
      FProgress.Hide;
      copyToClipboard(  QuerySent.SQL.Text);
      raise;
    end;
  end;


FProgress.Hide;
end;

procedure TFUSOS.BitBtn4Click(Sender: TObject);
var point : tpoint;
    btn   : tcontrol;
begin
 btn     := sender as tcontrol;
 Point.x := 0;
 Point.y := btn.Height;
 Point   := btn.ClientToScreen(Point);
 ppexport.Popup(Point.X,Point.Y);
end;


procedure TFUSOS.ExportEasyClick(Sender: TObject);
var activeTab : integer;
begin
 activeTab := PageControl2.TabIndex;
 if activeTab = 0 then dmodule.ExportToExcel(Grid);
 if activeTab = 1 then dmodule.ExportToExcel(GridNotSent);
 if activeTab = 2 then dmodule.ExportToExcel(GridSent);
end;

procedure TFUSOS.ExportHtmlClick(Sender: TObject);
var activeTab : integer;
begin
 activeTab := PageControl2.TabIndex;
 if activeTab = 0 then dmodule.ExportToHTML(Grid);
 if activeTab = 1 then dmodule.ExportToHTML(GridNotSent);
 if activeTab = 2 then dmodule.ExportToHTML(GridSent);
end;

procedure TFUSOS.PodgldzapytaniaSQLZaawansowane1Click(Sender: TObject);
var activeTab : integer;
begin
 activeTab := PageControl2.TabIndex;
 if activeTab = 0 then CopyToClipboard( QueryLog.SQL.Text );
 if activeTab = 1 then CopyToClipboard( QueryNotSent.SQL.Text );
 if activeTab = 2 then CopyToClipboard( QuerySent.SQL.Text );
 SError('Skopiowano do schowka');
end;


procedure TFUSOS.SpeedButton1Click(Sender: TObject);
begin
   FFloatingMessage.showModal(
'Raport pokazuje wszystkie dane, które zosta³y przes³ane do systemu USOS, a tak¿e identyfikatory tabel w systemie usos.' +
'Je¿eli zamiast ID w kolumnie pokazuje siê s³owo "**Skasowano**", to znaczy, ¿e rekord zosta³ skasowany w systemie USOS.  ' +
'Wówczas uruchom ponownie integracjê.'
);
end;

procedure TFUSOS.PageControl1Changing(Sender: TObject;
  var AllowChange: Boolean);
begin
   AllowChange:= IsAdmin;
end;

procedure TFUSOS.USOS_PLAN_ONLY_CYKLChange(Sender: TObject);
begin
  if Trim(USOS_PLAN_ONLY_CYKL.Text) = '' then
    LPlanOnlyInfo.Caption := ''
  else
    LPlanOnlyInfo.Caption := 'Tryb przejœciowy: pobieranie planu dla '+USOS_CYKL.Text+' i '+Trim(USOS_PLAN_ONLY_CYKL.Text)+','
                           + #13#10 + 'wysy³anie rozk³adu tylko dla '+USOS_CYKL.Text;
end;

procedure TFUSOS.BVersionClick(Sender: TObject);
begin
  if not roleProvided then exit;
  FVersion.ShowModal;
end;


procedure TFUSOS.BStage1Click(Sender: TObject);
begin
  interfaceDictonariesFromUSOS
end;

procedure TFUSOS.BStage2PlanClick(Sender: TObject);
begin
  interfacePlanFromUSOS;
end;

procedure TFUSOS.BStage3_version2Click(Sender: TObject);
begin
  if interfaceLecturersToUSOS('Y') = false then exit;
  interfacePlanFromUSOS;
  interfaceScheduleToUSOS;
end;

procedure TFUSOS.FormCreate(Sender: TObject);
begin
  inherited;
  readyFlag := false;
end;

end.
