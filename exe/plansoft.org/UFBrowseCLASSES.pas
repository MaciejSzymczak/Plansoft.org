unit UFBrowseCLASSES;

interface

uses                       
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  UFBrowseParent, ExtCtrls, StrHlder, Menus, Db, DBTables, RxQuery,
  ComCtrls, Grids, DBGrids, RXDBCtrl, StdCtrls, Buttons, ToolEdit, Mask,
  DBCtrls, AutoCreate, ImgList, ADODB, UFGenericFilter, OleServer, ExcelXP;

type
  TFBrowseCLASSES = class(TFBrowseParent)
    _ID: TDBEdit;
    LabelID: TLabel;
    DAY: TDBDateEdit;
    LabelDAY: TLabel;
    HOUR: TDBEdit;
    LabelHOUR: TLabel;
    CALC_LECTURERS: TDBEdit;
    LabelCALC_LECTURERS: TLabel;
    CALC_GROUPS: TDBEdit;
    LabelCALC_GROUPS: TLabel;
    CALC_ROOMS: TDBEdit;
    LabelCALC_ROOMS: TLabel;
    SUB_ID: TDBEdit;
    LabelSUB_ID: TLabel;
    FOR_ID: TDBEdit;
    LabelFOR_ID: TLabel;
    FILL: TDBEdit;
    LabelFILL: TLabel;
    DESC1: TDBEdit;
    LabelDESC1: TLabel;
    DESC2: TDBEdit;
    LabelDESC2: TLabel;
    GenericFilter: TFGenericFilter;
    PanelDates: TPanel;
    ConflictWithReservations: TComboBox;
    Label1: TLabel;
    fastQueryString: TMemo;
    ChSelectedDates: TCheckBox;
    FHOUR: TComboBox;
    FDAY_TO: TDateEdit;
    LDAYTO_Label: TLabel;
    FDAY_FROM: TDateEdit;
    Label2: TLabel;
    BMassEdit: TBitBtn;
    PPMassEdit: TPopupMenu;
    ActionLEC_ADD: TMenuItem;
    ActionLEC_DEL: TMenuItem;
    ActionLEC_DEL_ALL: TMenuItem;
    ActionGRO_ADD: TMenuItem;
    ActionGRO_DEL: TMenuItem;
    ActionGRO_DEL_ALL: TMenuItem;
    ActionRES_ADD: TMenuItem;
    ActionRES_DEL: TMenuItem;
    ActionRES_DEL_ALL: TMenuItem;
    ActionOWNER_ADD: TMenuItem;
    ActionOWNER_DEL: TMenuItem;
    ActionSUB_CHANGE: TMenuItem;
    ActionFOR_CHANGE: TMenuItem;
    ActionDESC1_CHANGE: TMenuItem;
    ActionDESC2_CHANGE: TMenuItem;
    ActionCOLOR_CHANGE: TMenuItem;
    ColorDialog1: TColorDialog;
    BitBtn1: TBitBtn;
    procedure CONPERIODChange(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FGenericFilter1conlChange(Sender: TObject);
    procedure GenericFilterconsChange(Sender: TObject);
    procedure GenericFiltercongChange(Sender: TObject);
    procedure GenericFilterconfChange(Sender: TObject);
    procedure GenericFilterconResCat0Change(Sender: TObject);
    procedure GenericFilterconPerChange(Sender: TObject);
    procedure GenericFilterconResCat1Change(Sender: TObject);
    procedure GenericFilterconPlaChange(Sender: TObject);
    procedure historyFromChange(Sender: TObject);
    procedure historyToChange(Sender: TObject);
    procedure ConflictWithReservationsChange(Sender: TObject);
    procedure GenericFilterMenuItem5Click(Sender: TObject);
    procedure GenericFilterMenuItem6Click(Sender: TObject);
    procedure GenericFilterbClearLClick(Sender: TObject);
    procedure GenericFilterbClearSClick(Sender: TObject);
    procedure GenericFilterbClearGClick(Sender: TObject);
    procedure GenericFilterbClearFClick(Sender: TObject);
    procedure GenericFilterbClearPeriodClick(Sender: TObject);
    procedure GenericFilterMenuItem7Click(Sender: TObject);
    procedure GenericFilterMenuItem8Click(Sender: TObject);
    procedure GenericFilterMenuItem11Click(Sender: TObject);
    procedure GenericFilterMenuItem12Click(Sender: TObject);
    procedure GenericFilterMenuItem13Click(Sender: TObject);
    procedure GenericFilterMenuItem14Click(Sender: TObject);
    procedure GenericFilterFiltrprosty1Click(Sender: TObject);
    procedure GenericFilterFiltrzaawansowany1Click(Sender: TObject);
    procedure GenericFilterbClearRes0Click(Sender: TObject);
    procedure GenericFilterbClearRes1Click(Sender: TObject);
    procedure GenericFiltermir0eClick(Sender: TObject);
    procedure GenericFiltermir0aClick(Sender: TObject);
    procedure GenericFiltermir1eClick(Sender: TObject);
    procedure GenericFiltermir1aClick(Sender: TObject);
    procedure FHOURChange(Sender: TObject);
    procedure FDAY_FROMChange(Sender: TObject);
    procedure ChSelectedDatesClick(Sender: TObject);
    procedure ActionLEC_ADDClick(Sender: TObject);
    procedure BMassEditClick(Sender: TObject);
    procedure ActionLEC_DELClick(Sender: TObject);
    procedure ActionLEC_DEL_ALLClick(Sender: TObject);
    procedure ActionGRO_ADDClick(Sender: TObject);
    procedure ActionGRO_DELClick(Sender: TObject);
    procedure ActionGRO_DEL_ALLClick(Sender: TObject);
    procedure ActionRES_ADDClick(Sender: TObject);
    procedure ActionRES_DELClick(Sender: TObject);
    procedure ActionRES_DEL_ALLClick(Sender: TObject);
    procedure ActionOWNER_ADDClick(Sender: TObject);
    procedure ActionOWNER_DELClick(Sender: TObject);
    procedure ActionSUB_CHANGEClick(Sender: TObject);
    procedure ActionFOR_CHANGEClick(Sender: TObject);
    procedure ActionDESC1_CHANGEClick(Sender: TObject);
    procedure ActionDESC2_CHANGEClick(Sender: TObject);
    procedure ActionCOLOR_CHANGEClick(Sender: TObject);
    procedure BitBtn1Click(Sender: TObject);
  private
    { Private declarations }
    // 2026-12: the progress bar of "Edytuj zestaw zajêæ" (massBegin / massStep before every change / massEnd)
    massDone, massTotal : integer;
    massTitle : string;
    procedure massBegin(Sender : TObject; keyCount : integer);
    procedure massStep;
    procedure massEnd;
  public
   ClassesTableName : string[30];
   SkipRefresh : boolean;
   HideEdit   : boolean;
   Function  CanEditIntegrity : Boolean;          override;
   Function  CanEditPermission : Boolean;         override;
   Function  CanInsert    : Boolean;              override;
   Procedure CustomConditions;                    override;
   Function  CanDelete    : Boolean;              override;
   Function  CanDeleteRecord    : Boolean;              override;
   Procedure ShowModalAsBrowser(Filter : String); override;
   Procedure GetTableName;                        override;
    Procedure editClick;                     override;

   Procedure deleteClick;                         override;
   Function  execute(aCurrOperation : Integer; aID : ShortString) : TModalResult; override;
   Function  getSearchFilter : string;  override;
   function  getFindCaption : string;   override;

  end;

var
  FBrowseCLASSES: TFBrowseCLASSES;

implementation

uses DM, UUtilities, UUtilityParent, UFMain, UCommon, UFProgramSettings, UFormConfig, UProgress;

{$R *.DFM}

{ TFBrowseCLASSES }

//------------------------------------------------------------------
Function TFBrowseCLASSES.execute(aCurrOperation : Integer; aID : ShortString): TModalResult;
  var del_id : string;
  //--------------------------
  Procedure DeleteRecord(aID : String);
  Begin
      ID := aID;
      Try BeforeDelete; Except SError(Komunikaty.Strings[26]); End;
      Try
          //DModule.SQL('DELETE FROM '+TableName+' WHERE '+KeyField+'='+ID);
          //based on uutilities.deleteClass
          dmodule.sql('begin api.delete_class (:id ); end;'
                     ,'id='+ID
          );
       Try AfterDelete; Except SError(Komunikaty.Strings[27]); End;
      Except
       on E:exception do Begin
         errorMessage(ADelete, Self, E.Message);
       End Else SError(Komunikaty.Strings[14]);
      End;
  End;
  //--------------------------
Begin
  CurrOperation := aCurrOperation;

  With DModule Do Begin
   If CurrOperation <> AInsert Then begin
         id := Query.FieldByName(KeyField).AsString;
     del_id := Query.FieldByName(KeyField).AsString;
   end;
   If CurrOperation = ADelete  Then  Begin
     Query.Next;  // not for visual effect only, it changes records in loop delete all
     DeleteRecord(del_id);
     Exit;
   End;
  End;

  Query.Close;
  SwitchQueryToDetails;
  Result  := PrepareQueryOnDetailsForm;

  If Result <> mrAbort Then Begin
   SwitchFormToDetails;
  End
  Else Begin
   SwitchQueryToGrid;
   BRefreshClick(nil);
  End;
  flexRefreshFormView;
End;

//------------------------------------------------------------------
Procedure TFBrowseCLASSES.deleteClick;
Var t : Integer;
Begin
  id := Query.FieldByName(KeyField).AsString;
  //
  If Not BDelete.Enabled Then Exit;
  If Not CanDeleteRecord Then Begin
    Warning(Komunikaty.Strings[3]);
    Exit;
  End;
  If Question(Komunikaty.Strings[8]) = idYes Then Begin
   If Grid.SelectedRows.Count = 0 Then
     Execute(ADelete,'')
   Else Begin
     For t := 0 To Grid.SelectedRows.Count - 1 Do Begin
      Query.Bookmark := Grid.SelectedRows.Items[t];
      dmodule.sql('begin api.delete_class (:id ); end;'
                  ,'id='+Query.FieldByName(KeyField).AsString
      );
     End;
   End;
   BRefreshClick(nil);
  End;
End;


//------------------------------------------------------------------
Procedure TFBrowseCLASSES.ShowModalAsBrowser(Filter : String);
    Function ColNo(FieldName : ShortString) : Integer;
    Var L : Integer;
    Begin
     For L:=0 To Grid.Columns.Count - 1 Do Begin
      If Grid.Columns[L].FieldName = FieldName Then Begin Result := L; Exit; End;
     End;
     Result := -1;
    End;
begin
  if classesTableName = 'CLASSES_HISTORY' then

  with fprogramSettings do begin
    grid.Columns[ColNo('SUB_NAME')].Title.caption := profileObjectNameC1.Text;
    grid.Columns[ColNo('FRM_NAME')].Title.caption := profileObjectNameC2.Text;
    grid.Columns[ColNo('CALC_LECTURERS')].Title.caption := profileObjectNameL.Text;
    grid.Columns[ColNo('CALC_GROUPS')].Title.caption := profileObjectNameG.Text;

    grid.Columns[ColNo('DESC1')].Title.caption := nvl(fprogramSettings.getClassDescPlural(1),'<brak>');
    grid.Columns[ColNo('DESC2')].Title.caption := nvl(fprogramSettings.getClassDescPlural(2),'<brak>');
    grid.Columns[ColNo('DESC3')].Title.caption := nvl(fprogramSettings.getClassDescPlural(3),'<brak>');
    grid.Columns[ColNo('DESC4')].Title.caption := nvl(fprogramSettings.getClassDescPlural(4),'<brak>');

    GridLayout.Strings.Clear;
    ConditionsWhereClause.Strings.Clear;
    AvailColumnsWhereClause.Strings.Clear;
    CreateGridLayout;

    if classesTableName = 'CLASSES_HISTORY' then begin
      HolderSortOrder.CommaText :=
              'SUB_NAME|%C1.|CATEGORY:DEFAULT,FRM_NAME|%C2.|CATEGORY:DEFAULT,CONCAT(TO_CHAR(DAY^comma^''yyyy-mm-dd'')^comma^HOUR)^space^DESC|Dzieñ^space^i^space^godzina|CATEGORY:DEFAULT,to_char(CLASSES.DAY^comma^''dy'')|'+
              'Dzieñ^space^tygodnia|CATEGORY:DEFAULT,CALC_LECTURERS|%Ls.|CATEGORY:DEFAULT,CALC_GROUPS|%Gs.|'+
              'CATEGORY:DEFAULT,CALC_ROOMS|Zasoby|CATEGORY:DEFAULT,FILL|Wype³nienie|CATEGORY:DEFAULT,DESC1|'+replace(getClassDescPlural(1),' ', '^space^')+'|CATEGORY:DEFAULT,DESC2|'+replace(getClassDescPlural(2),' ', '^space^')+'|CATEGORY:DEFAULT,DESC3|'+replace(getClassDescPlural(3),' ', '^space^')+'|'+
              'CATEGORY:DEFAULT,DESC4|'+replace(getClassDescPlural(4),' ', '^space^')+'|CATEGORY:DEFAULT,"decode(CLASSES.operation_flag,''I'',''Wstawienie'',''U'',''Zmiana'',''D'',''Usuniêcie'')|Operacja|CATEGORY:DEFAULT",'+
              '"CLASSES.effective_start_date desc, CLASSES.effective_end_date desc|Data operacji (malej¹co)|CATEGORY:DEFAULT","CLASSES.effective_end_date desc|Data zmiany do|CATEGORY:DEFAULT"';
    end
    else
      HolderSortOrder.CommaText :=
              'SUB_NAME|%C1.|CATEGORY:DEFAULT,FRM_NAME|%C2.|CATEGORY:DEFAULT,CONCAT(TO_CHAR(DAY^comma^''yyyy-mm-dd'')^comma^HOUR)^space^DESC|Dzieñ^space^i^space^godzina|CATEGORY:DEFAULT,to_char(CLASSES.DAY^comma^''dy'')|'+
              'Dzieñ^space^tygodnia|CATEGORY:DEFAULT,CALC_LECTURERS|%Ls.|CATEGORY:DEFAULT,CALC_GROUPS|%Gs.|'+
              'CATEGORY:DEFAULT,CALC_ROOMS|Zasoby|CATEGORY:DEFAULT,FILL|Wype³nienie|CATEGORY:DEFAULT,DESC1|'+replace(getClassDescPlural(1),' ', '^space^')+'|CATEGORY:DEFAULT,DESC2|'+replace(getClassDescPlural(2),' ', '^space^')+'|CATEGORY:DEFAULT,DESC3|'+replace(getClassDescPlural(3),' ', '^space^')+'|CATEGORY:DEFAULT,DESC4|'+replace(getClassDescPlural(4),' ', '^space^')+'|CATEGORY:DEFAULT';

    HolderSortOrder.CommaText := translateMessages ( HolderSortOrder.CommaText );
    HolderSortOrder.Strings.Text := replace( HolderSortOrder.Strings.Text, '^space^', ' ' );
    HolderSortOrder.Strings.Text := replace( HolderSortOrder.Strings.Text, '^comma^', ',' );


    //Query.SQL.CommaText := translateMessages ( Query.SQL.CommaText );
  end;

 Grid.Columns[ ColNo('CALC_LECTURERS') ].visible := classesTableName = 'CLASSES';
 Grid.Columns[ ColNo('CALC_LECTURERS_SHORT') ].visible := classesTableName = 'CLASSES_HISTORY';
 Grid.Columns[ ColNo('LAST_UPDATED_BY') ].visible := classesTableName = 'CLASSES_HISTORY';
 Grid.Columns[ ColNo('OPERATION_FLAG') ].visible := classesTableName = 'CLASSES_HISTORY';
 Grid.Columns[ ColNo('EFFECTIVE_START_DATE') ].visible := classesTableName = 'CLASSES_HISTORY';
 Grid.Columns[ ColNo('EFFECTIVE_END_DATE') ].visible := classesTableName = 'CLASSES_HISTORY';
 BMassEdit.Visible :=   classesTableName = 'CLASSES';
 BDelete.Visible :=   classesTableName = 'CLASSES';

 inherited;
end;


function TFBrowseCLASSES.CanEditIntegrity: Boolean;
begin
 Result := False;
end;

function TFBrowseCLASSES.CanEditPermission: Boolean;
begin
 Result := true;
end;

function TFBrowseCLASSES.CanInsert: Boolean;
begin
 Result := False;
end;

function TFBrowseCLASSES.CanDelete: Boolean;
begin
  Result := True;
end;

function TFBrowseCLASSES.CanDeleteRecord: Boolean;
begin
 if not Query.Active then exit;
 if (not UUtilities.isOwner(Query.FieldByName('OWNER').AsString)) Then Begin
  SError( format ( 'Nie mo¿esz usun¹æ tego %s, poniewa¿ w³aœcicielem %s jest ', [fprogramsettings.profileObjectNameClassgen.text, fprogramsettings.profileObjectNameClassgen.text] )+Query.FieldByName('OWNER').AsString);
  Result := False;
 End
 Else Result := True;
end;


Procedure TFBrowseCLASSES.CustomConditions;
Var tablePostfix     : string;
    sqll             : string;
    sqlg             : string;
    sqls             : string;
    sqlf             : string;
    sqlp             : string;
    sqlr0            : string;
    sqlr1            : string;
    IsBlankDateFrom : boolean;
    IsBlankDateTo   : boolean;
    DAY_FILTER      : string;

  Function getPeriod ( pdateFrom, pdateTo : String ) : string;
  var c : string;
  begin
    //c := '((CLASSES.EFFECTIVE_START_DATE <= :FROM AND CLASSES.EFFECTIVE_END_DATE BETWEEN :FROM AND :TO) OR (CLASSES.EFFECTIVE_START_DATE BETWEEN :FROM AND :TO AND NVL(CLASSES.EFFECTIVE_END_DATE, DATE''3000-01-01'') >= :TO ))';
    c := '(CLASSES.EFFECTIVE_START_DATE BETWEEN :FROM AND :TO OR CLASSES.EFFECTIVE_END_DATE BETWEEN :FROM AND :TO )';
    c :=  searchAndReplace(c,':FROM',pDateFrom);
    c :=  searchAndReplace(c,':TO',pDateTo);
    result := c;
  end;
Begin
 DM.macros.setMacro(query, 'TABLENAME', ClassesTableName);
   DM.macros.setMacro(query, 'HIST_FILTER', '0=0');
   tablePostfix := '';

 // -------------- | ---------------- | -----------------

 sqll := GenericFilter.sqlL(tablePostfix);
 sqlg := GenericFilter.sqlG(tablePostfix);
 sqls := GenericFilter.sqlS(tablePostfix);
 sqlf := GenericFilter.sqlF(tablePostfix);
 sqlp := GenericFilter.sqlP(tablePostfix);
 sqlr0 := GenericFilter.sqlr0(tablePostfix);
 sqlr1 := GenericFilter.sqlr1(tablePostfix);

 DM.macros.setMacro(query, 'CONL', sqll );
 DM.macros.setMacro(query, 'CONG', sqlg );
 DM.macros.setMacro(query, 'CONS', sqls);
 DM.macros.setMacro(query, 'CONF', sqlf);
 DM.macros.setMacro(query, 'CONPERIOD', sqlp);
 DM.macros.setMacro(query, 'CONRESCAT0', sqlr0);
 DM.macros.setMacro(query, 'CONRESCAT1', sqlr1);

 if ChSelectedDates.Checked then begin
   DM.macros.setMacro(query, 'SELECTED_DATES', '( CLASSES.DAY,CLASSES.HOUR ) in ( select day,hour from tmp_selected_dates where sessionid = userenv(''SESSIONID'') )');
   FDAY_FROM.Visible := false;
   FDAY_TO.Visible := false;
   LDAYTO_Label.Visible := false;
   FHOUR.Visible := false;
   SkipRefresh := true; FDAY_FROM.Clear;
   SkipRefresh := true; FDAY_TO.Clear;
   FHOUR.ItemIndex:=-1;
 end
 else begin
   DM.macros.setMacro(query, 'SELECTED_DATES', '0=0');
   FDAY_FROM.Visible := true;
   FDAY_TO.Visible := true;
   LDAYTO_Label.Visible := true;
   FHOUR.Visible := true;
 end;

 //IsBlankDateFrom := DateToOracle(FDAY_FROM.Date) = 'TO_DATE(''1899.12.30'',''YYYY.MM.DD'')';
 //IsBlankDateTo   := DateToOracle(FDAY_TO.Date) = 'TO_DATE(''1899.12.30'',''YYYY.MM.DD'')';
 //if (IsBlankDateFrom=false) and (IsBlankDateTo=true)  then begin SkipRefresh := true; FDAY_TO.Text :=  FDAY_FROM.Text;  end;
 //if (IsBlankDateFrom=true) and (IsBlankDateTo=false)  then begin SkipRefresh := true; FDAY_FROM.Text :=  FDAY_TO.Text;  end;

 IsBlankDateFrom := DateToOracle(FDAY_FROM.Date) = 'TO_DATE(''1899.12.30'',''YYYY.MM.DD'')';
 IsBlankDateTo   := DateToOracle(FDAY_TO.Date) = 'TO_DATE(''1899.12.30'',''YYYY.MM.DD'')';
 SkipRefresh := false;
 if (IsBlankDateFrom=false) and (IsBlankDateTo=false) then DAY_FILTER:= 'DAY BETWEEN '+DateToOracle(FDAY_FROM.Date)+' AND '+DateToOracle(FDAY_TO.Date);
 if (IsBlankDateFrom=false) and (IsBlankDateTo=true)  then begin DAY_FILTER:= 'DAY >= '+DateToOracle(FDAY_FROM.Date);  end;
 if (IsBlankDateFrom=true) and (IsBlankDateTo=false)  then begin DAY_FILTER:= 'DAY <= '+DateToOracle(FDAY_TO.Date);   end;
 if (IsBlankDateFrom=true) and (IsBlankDateTo=true)   then DAY_FILTER:= '0=0';
 DM.macros.setMacro(query, 'DAY_FILTER1', DAY_FILTER);
 DM.macros.setMacro(query, 'DAY_FILTER2', DAY_FILTER);


 if FHOUR.Text<>'' then
   DM.macros.setMacro(query, 'HOUR_FILTER', 'CLASSES.HOUR='+FHOUR.Text)
 else
   DM.macros.setMacro(query, 'HOUR_FILTER', '0=0');

 If GenericFilter.CONPLA.Text = '' Then DM.macros.setMacro(query, 'CONPLA', '0=0')
                   Else DM.macros.setMacro(query, 'CONPLA',  'CLASSES.CREATED_BY = (SELECT NAME FROM PLANNERS WHERE ID ='+GenericFilter.CONPLA.Text+')' );

 case ConflictWithReservations.ItemIndex of
   0:DM.macros.setMacro(query, 'RESERVATIONS_FILTER', '0=0');
   1:DM.macros.setMacro(query, 'RESERVATIONS_FILTER', '(CLASSES.DAY, CLASSES.HOUR) IN (SELECT DAY, HOUR FROM HOLIDAY_DAYS '+fmain.gerThisPeriod+')');
   2:DM.macros.setMacro(query, 'RESERVATIONS_FILTER', '(CLASSES.DAY, CLASSES.HOUR) NOT IN (SELECT DAY, HOUR FROM HOLIDAY_DAYS '+fmain.gerThisPeriod+')');
 end;

End;


procedure TFBrowseCLASSES.CONPERIODChange(Sender: TObject);
begin
  DModule.RefreshLookupEdit(Self, TControl(Sender).Name,sql_PERNAME,'PERIODS','');
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.FormShow(Sender: TObject);

    function capitalize (const s: string): string;
        var
        flag: boolean;
        i : byte;
        t : string;
    begin
        flag := true;
        t := '';
        for i := 1 to length(s) do
        begin
        if flag
        then appendstr(t, upcase(s[i]))
        else appendstr(t, s[i]);
        flag := (s[i] = ' ')
        end;
        result := t
    end;

begin
  inherited;

  BMassEdit.Enabled := CanEditL and CanEditG and CanEditR;
  BEdit.Visible :=  HideEdit = false;
  BAdd.Visible :=  false;
  BCopy.Visible :=  HideEdit = false;

  SkipRefresh := false;
  with fprogramSettings do begin
    self.Caption := capitalize(profileObjectNameClasses.Text);
  end;

  // content-based column widths, same as FLegend
  UFormConfig.AutoFitGridColumns(Grid, Query);
end;

procedure TFBrowseCLASSES.FGenericFilter1conlChange(Sender: TObject);
begin
  GenericFilter.conlChange(Sender);
end;

procedure TFBrowseCLASSES.GenericFilterconsChange(Sender: TObject);
begin
  GenericFilter.consChange(Sender);
end;

procedure TFBrowseCLASSES.GenericFiltercongChange(Sender: TObject);
begin
  GenericFilter.congChange(Sender);
end;

procedure TFBrowseCLASSES.GenericFilterconfChange(Sender: TObject);
begin
  GenericFilter.confChange(Sender);
end;

procedure TFBrowseCLASSES.GenericFilterconResCat0Change(Sender: TObject);
begin
  GenericFilter.conResCat0Change(Sender);
end;

procedure TFBrowseCLASSES.GenericFilterconPerChange(Sender: TObject);
begin
  GenericFilter.conPeriodChange(Sender);
end;

procedure TFBrowseCLASSES.GenericFilterconResCat1Change(Sender: TObject);
begin
  GenericFilter.conResCat1Change(Sender);
end;

procedure TFBrowseCLASSES.GenericFilterconPlaChange(Sender: TObject);
begin
  GenericFilter.conPlaChange(Sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.historyFromChange(Sender: TObject);
begin
  BRefreshClick ( nil );
end;

procedure TFBrowseCLASSES.historyToChange(Sender: TObject);
begin
  BRefreshClick ( nil );
end;

Procedure TFBrowseCLASSES.GetTableName;
Begin
  Self.TableName := classesTableName;
End;

procedure TFBrowseCLASSES.ConflictWithReservationsChange(Sender: TObject);
begin
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterMenuItem5Click(Sender: TObject);
begin
  GenericFilter.mileClick(sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterMenuItem6Click(Sender: TObject);
begin
  GenericFilter.milaClick(sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterbClearLClick(Sender: TObject);
begin
  GenericFilter.bClearLClick(Sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterbClearSClick(Sender: TObject);
begin
  GenericFilter.bClearSClick(Sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterbClearGClick(Sender: TObject);
begin
  GenericFilter.bClearGClick(Sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterbClearFClick(Sender: TObject);
begin
  GenericFilter.bClearFClick(Sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterbClearPeriodClick(Sender: TObject);
begin
  GenericFilter.bClearPeriodClick(Sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterMenuItem7Click(Sender: TObject);
begin
   GenericFilter.migeClick(sender);
   BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterMenuItem8Click(Sender: TObject);
begin
   GenericFilter.migaClick(sender);
   BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterMenuItem11Click(Sender: TObject);
begin
   GenericFilter.miseClick(sender);
   BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterMenuItem12Click(Sender: TObject);
begin
   GenericFilter.misaClick(sender);
   BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterMenuItem13Click(Sender: TObject);
begin
   GenericFilter.mifeClick(sender);
   BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterMenuItem14Click(Sender: TObject);
begin
   GenericFilter.mifaClick(sender);
   BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterFiltrprosty1Click(Sender: TObject);
begin
   GenericFilter.mipeClick(sender);
   BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterFiltrzaawansowany1Click(
  Sender: TObject);
begin
   GenericFilter.mipaClick(sender);
   BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterbClearRes0Click(Sender: TObject);
begin
  GenericFilter.bClearRes0Click(Sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFilterbClearRes1Click(Sender: TObject);
begin
  GenericFilter.bClearRes1Click(Sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFiltermir0eClick(Sender: TObject);
begin
  GenericFilter.mir0eClick(Sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFiltermir0aClick(Sender: TObject);
begin
  GenericFilter.mir0aClick(Sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFiltermir1eClick(Sender: TObject);
begin
  inherited;
  GenericFilter.mir1eClick(Sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.GenericFiltermir1aClick(Sender: TObject);
begin
  GenericFilter.mir1aClick(Sender);
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.FHOURChange(Sender: TObject);
begin
  BRefreshClick(nil);
end;

procedure TFBrowseCLASSES.FDAY_FROMChange(Sender: TObject);
begin
  if SkipRefresh then begin
   SkipRefresh := false;
   exit;
  end;
  SearchCounter := 3;
end;

procedure TFBrowseCLASSES.ChSelectedDatesClick(Sender: TObject);
begin
 BRefreshClick(nil);
end;

function TFBrowseCLASSES.getSearchFilter: string;
var searchText : string;
begin
  if trim(ESearch.Text)='' then
    result := '0=0'
  else begin
    searchText := replacePolishChars( ansiuppercase(trim(EscapeApostrophes(ESearch.Text))) );
    result := fastQueryString.Lines.Text;
    result := stringreplace(result, 'var1', searchText, []);
    result := stringreplace(result, 'var2', searchText, []);
    result := stringreplace(result, 'var3', searchText, []);
    result := stringreplace(result, 'var4', searchText, []);
    result := stringreplace(result, 'var5', searchText, []);
    result := stringreplace(result, 'var6', searchText, []);
    result := stringreplace(result, 'var7', searchText, []);
    result := stringreplace(result, 'var8', searchText, []);
    result := stringreplace(result, 'var9', searchText, []);
    result := stringreplace(result, 'var10', searchText, []);
    result := stringreplace(result, 'var11', searchText, []);
  end;
  //select id from periods m where (xxmsz_tools.erasePolishChars(upper(m.name||m.desc1||m.desc2||m.attribs_01||m.attribs_02||m.attribs_03||m.attribs_04||m.attribs_05||m.attribs_06||m.attribs_07||m.attribs_08||m.attribs_09||m.attribs_10||m.attribs_11||m.attribs_12||m.attribs_13||m.attribs_14||m.attribs_15)) like '%'+replacePolishChars( ansiuppercase(trim(ESearch.Text)) )+'%' )
end;


function TFBrowseCLASSES.getFindCaption: string;
begin
 Result := 'Dowolna fraza';
end;

procedure TFBrowseCLASSES.editClick;
begin
  fmain.classForEdition := Query['Id'];
  close;
end;

procedure TFBrowseCLASSES.BMassEditClick(Sender: TObject);
var point : tpoint;
    btn   : tcontrol;
begin
 btn     := sender as tcontrol;
 Point.x := 0;
 Point.y := btn.Height;
 Point   := btn.ClientToScreen(Point);
 PPMassEdit.Popup(Point.X,Point.Y);
end;

// 2026-12: the progress bar of "Edytuj zestaw zajêæ": one step per change of one class (key x selected rows)
procedure TFBrowseCLASSES.massBegin(Sender : TObject; keyCount : integer);
begin
  if Sender is TMenuItem then massTitle := StripHotkey(TMenuItem(Sender).Caption)
                         else massTitle := 'Edycja zestawu zajêæ';
  massDone  := 0;
  massTotal := keyCount;
  if Grid.SelectedRows.Count > 0 then massTotal := keyCount * Grid.SelectedRows.Count;
  progressBegin(0, massTitle);
end;

procedure TFBrowseCLASSES.massStep;
begin
  inc(massDone);
  if massTotal > 0 then
    progressSet(round((massDone - 1) * 100 / massTotal), massTitle + ' (' + IntToStr(massDone) + ' z ' + IntToStr(massTotal) + ')');
end;

procedure TFBrowseCLASSES.massEnd;
begin
  progressEnd;
end;

procedure TFBrowseCLASSES.ActionLEC_ADDClick(Sender: TObject);
Var KeyValues : String;
    KeyValue  : string;
    t,tgrid   : integer;
    successFlag : boolean;
begin
  successFlag := true;
  KeyValue := '';
  If LECTURERSShowModalAsMultiSelect(KeyValues,'','0=0','') = mrOK Then Begin
    dmodule.CommitTrans;
    massBegin(Sender, wordCount(KeyValues, [',']));
    try
    //Dmodule.RollbackTrans: TFMain.modifyClass calls Dmodule.RollbackTranson on error
    for t := 1 to wordCount(KeyValues, [',']) do begin
      KeyValue := extractWord(t,KeyValues, [',']);

			 if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clAttachLec,keyValue,'',successFlag,false); quickInsertMode := false;
       end;
			 For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
        if successFlag = false then break;
			  Query.Bookmark := Grid.SelectedRows.Items[tgrid];
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clAttachLec,keyValue,'',successFlag,false); quickInsertMode := false;
			 End;
    end;
    Fmain.DeepRefreshImmediate('ActionLEC_ADDClick');
    BRefreshClick(nil);
    finally
      massEnd;
    end;
  end;
end;


procedure TFBrowseCLASSES.ActionLEC_DELClick(Sender: TObject);
Var KeyValues : String;
    KeyValue  : string;
    t,tgrid   : integer;
    successFlag : boolean;
begin
  successFlag := true;
  KeyValue := '';
  If LECTURERSShowModalAsMultiSelect(KeyValues,'','0=0','') = mrOK Then Begin
    dmodule.CommitTrans;
    massBegin(Sender, wordCount(KeyValues, [',']));
    try
    //Dmodule.RollbackTrans: TFMain.modifyClass calls Dmodule.RollbackTranson on error
    for t := 1 to wordCount(KeyValues, [',']) do begin
      KeyValue := extractWord(t,KeyValues, [',']);

			 if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteLec,keyValue,'',successFlag,false); quickInsertMode := false;
       end;
			 For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
        if successFlag = false then break;
			  Query.Bookmark := Grid.SelectedRows.Items[tgrid];
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteLec,keyValue,'',successFlag,false); quickInsertMode := false;
			 End;
    end;
    Fmain.DeepRefreshImmediate('ActionLEC_DELClick');
    BRefreshClick(nil);
    finally
      massEnd;
    end;
  end;
end;

procedure TFBrowseCLASSES.ActionLEC_DEL_ALLClick(Sender: TObject);
Var tgrid   : integer;
    successFlag : boolean;
begin
  successFlag := true;
  dmodule.CommitTrans;
  massBegin(Sender, 1);
  try
  //Dmodule.RollbackTrans: TFMain.modifyClass calls Dmodule.RollbackTranson on error

  if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteLec,'' {keyValue},'',successFlag,false); quickInsertMode := false;
  end;
  For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
        if successFlag = false then break;
	      Query.Bookmark := Grid.SelectedRows.Items[tgrid];
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteLec,'' {keyValue},'',successFlag,false); quickInsertMode := false;
  End;
  Fmain.DeepRefreshImmediate('ActionLEC_DEL_ALLClick');
  BRefreshClick(nil);
  finally
    massEnd;
  end;
end;

procedure TFBrowseCLASSES.ActionGRO_ADDClick(Sender: TObject);
Var KeyValues : String;
    KeyValue  : string;
    t,tgrid   : integer;
    successFlag : boolean;
begin
  successFlag := true;
  KeyValue := '';
  If GROUPSShowModalAsMultiSelect(KeyValues,'','0=0','') = mrOK Then Begin
    dmodule.CommitTrans;
    massBegin(Sender, wordCount(KeyValues, [',']));
    try
    for t := 1 to wordCount(KeyValues, [',']) do begin
      KeyValue := extractWord(t,KeyValues, [',']);

			 if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clAttachGro,keyValue,'',successFlag,false); quickInsertMode := false;
       end;
			 For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
        if successFlag = false then break;
			  Query.Bookmark := Grid.SelectedRows.Items[tgrid];
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clAttachGro,keyValue,'',successFlag,false); quickInsertMode := false;
			 End;
    end;
    Fmain.DeepRefreshImmediate('ActionGRO_ADDClick');
    BRefreshClick(nil);
    finally
      massEnd;
    end;
  end;
end;

procedure TFBrowseCLASSES.ActionGRO_DELClick(Sender: TObject);
Var KeyValues : String;
    KeyValue  : string;
    t,tgrid   : integer;
    successFlag : boolean;
begin
  successFlag := true;
  KeyValue := '';
  If GROUPSShowModalAsMultiSelect(KeyValues,'','0=0','') = mrOK Then Begin
    dmodule.CommitTrans;
    massBegin(Sender, wordCount(KeyValues, [',']));
    try
    for t := 1 to wordCount(KeyValues, [',']) do begin
      KeyValue := extractWord(t,KeyValues, [',']);

			 if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteGro,keyValue,'',successFlag,false); quickInsertMode := false;
       end;
			 For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
        if successFlag = false then break;
			  Query.Bookmark := Grid.SelectedRows.Items[tgrid];
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteGro,keyValue,'',successFlag,false); quickInsertMode := false;
			 End;
    end;
    Fmain.DeepRefreshImmediate('ActionGRO_DELClick');
    BRefreshClick(nil);
    finally
      massEnd;
    end;
  end;
end;

procedure TFBrowseCLASSES.ActionGRO_DEL_ALLClick(Sender: TObject);
Var tgrid   : integer;
    successFlag : boolean;
begin
  successFlag := true;
  dmodule.CommitTrans;
  massBegin(Sender, 1);
  try
  //Dmodule.RollbackTrans: TFMain.modifyClass calls Dmodule.RollbackTranson on error

  if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteGro,'' {keyValue},'',successFlag,false); quickInsertMode := false;
  end;
  For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
        if successFlag = false then break;
	      Query.Bookmark := Grid.SelectedRows.Items[tgrid];
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteGro,'' {keyValue},'',successFlag,false); quickInsertMode := false;
  End;
  Fmain.DeepRefreshImmediate('ActionGRO_DEL_ALLClick');
  BRefreshClick(nil);
  finally
    massEnd;
  end;
end;

procedure TFBrowseCLASSES.ActionRES_ADDClick(Sender: TObject);
Var KeyValues : String;
    KeyValue  : string;
    t,tgrid   : integer;
    successFlag : boolean;
begin
  successFlag := true;
  KeyValue := '';
  If ROOMSShowModalAsMultiSelect(dmodule.pResCatId0,'',KeyValues,'0=0','') = mrOK Then Begin
    dmodule.CommitTrans;
    massBegin(Sender, wordCount(KeyValues, [',']));
    try
    for t := 1 to wordCount(KeyValues, [',']) do begin
      KeyValue := extractWord(t,KeyValues, [',']);

			 if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clAttachRes,keyValue,'',successFlag,false); quickInsertMode := false;
       end;
			 For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
        if successFlag = false then break;
			  Query.Bookmark := Grid.SelectedRows.Items[tgrid];
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clAttachRes,keyValue,'',successFlag,false); quickInsertMode := false;
			 End;
    end;
    Fmain.DeepRefreshImmediate('ActionRES_ADDClick');
    BRefreshClick(nil);
    finally
      massEnd;
    end;
  end;
end;

procedure TFBrowseCLASSES.ActionRES_DELClick(Sender: TObject);
Var KeyValues : String;
    KeyValue  : string;
    t,tgrid   : integer;
    successFlag : boolean;
begin
  successFlag := true;
  KeyValue := '';
  If ROOMSShowModalAsMultiSelect(dmodule.pResCatId0,'',KeyValues,'0=0','') = mrOK Then Begin
    dmodule.CommitTrans;
    massBegin(Sender, wordCount(KeyValues, [',']));
    try
    for t := 1 to wordCount(KeyValues, [',']) do begin
      KeyValue := extractWord(t,KeyValues, [',']);

			 if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteRes,keyValue,'',successFlag,false); quickInsertMode := false;
       end;
			 For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
        if successFlag = false then break;
			  Query.Bookmark := Grid.SelectedRows.Items[tgrid];
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteRes,keyValue,'',successFlag,false); quickInsertMode := false;
			 End;
    end;
    Fmain.DeepRefreshImmediate('ActionRES_DELClick');
    BRefreshClick(nil);
    finally
      massEnd;
    end;
  end;
end;

procedure TFBrowseCLASSES.ActionRES_DEL_ALLClick(Sender: TObject);
Var tgrid   : integer;
    successFlag : boolean;
begin
  successFlag := true;
  dmodule.CommitTrans;
  massBegin(Sender, 1);
  try
  //Dmodule.RollbackTrans: TFMain.modifyClass calls Dmodule.RollbackTranson on error

  if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteRes,'' {keyValue},'',successFlag,false); quickInsertMode := false;
  end;
  For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
        if successFlag = false then break;
	      Query.Bookmark := Grid.SelectedRows.Items[tgrid];
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteRes,'' {keyValue},'',successFlag,false); quickInsertMode := false;
  End;
  Fmain.DeepRefreshImmediate('ActionRES_DEL_ALLClick');
  BRefreshClick(nil);
  finally
    massEnd;
  end;
end;

procedure TFBrowseCLASSES.ActionOWNER_ADDClick(Sender: TObject);
Var KeyValue : ShortString;
    tgrid : integer;
    successFlag : boolean;
begin
  successFlag := true;
  KeyValue := '';
  If PLANNERSShowModalAsSelect(KeyValue,'0=0') = mrOK Then Begin
    KeyValue := DModule.SingleValue('SELECT NAME FROM PLANNERS WHERE ID='+KeyValue);
    dmodule.CommitTrans;
    massBegin(Sender, 1);
    try

		 if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
      massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clAttachOwner,keyValue,'',successFlag,false); quickInsertMode := false;
     end;
		 For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
      if successFlag = false then break;
		  Query.Bookmark := Grid.SelectedRows.Items[tgrid];
      massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clAttachOwner,keyValue,'',successFlag,false); quickInsertMode := false;
		 End;

    Fmain.DeepRefreshImmediate('ActionOWNER_ADDClick');
    BRefreshClick(nil);
    finally
      massEnd;
    end;
  end;
end;

// unconditional detach - owner is single-valued per class (unlike lecturers/groups/rooms),
// so there is no separate "selected owner" variant the way there is for the multi-valued lists
procedure TFBrowseCLASSES.ActionOWNER_DELClick(Sender: TObject);
Var tgrid   : integer;
    successFlag : boolean;
begin
  successFlag := true;
  dmodule.CommitTrans;
  massBegin(Sender, 1);
  try

  if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteOwner,'' {keyValue},'',successFlag,false); quickInsertMode := false;
  end;
  For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
        if successFlag = false then break;
	      Query.Bookmark := Grid.SelectedRows.Items[tgrid];
        massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clDeleteOwner,'' {keyValue},'',successFlag,false); quickInsertMode := false;
  End;
  Fmain.DeepRefreshImmediate('ActionOWNER_DELClick');
  BRefreshClick(nil);
  finally
    massEnd;
  end;
end;

procedure TFBrowseCLASSES.ActionSUB_CHANGEClick(Sender: TObject);
Var KeyValue, KeyValueDsp : ShortString;
    tgrid : integer;
    successFlag : boolean;
begin
  successFlag := true;
  KeyValue := '';
  If SUBJECTSShowModalAsSelect(KeyValue,'') = mrOK Then Begin
    KeyValueDsp := dmodule.SingleValue('select name from subjects where id='+keyValue);
    dmodule.CommitTrans;
    massBegin(Sender, 1);
    try

		 if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
      massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clChangeSub,keyValue,keyValueDsp,successFlag,false); quickInsertMode := false;
     end;
		 For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
      if successFlag = false then break;
		  Query.Bookmark := Grid.SelectedRows.Items[tgrid];
      massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clChangeSub,keyValue,keyValueDsp,successFlag,false); quickInsertMode := false;
		 End;

    Fmain.DeepRefreshImmediate('ActionSUB_CHANGEClick');
    BRefreshClick(nil);
    finally
      massEnd;
    end;
  end;
end;

procedure TFBrowseCLASSES.ActionFOR_CHANGEClick(Sender: TObject);
Var KeyValue, KeyValueDsp : ShortString;
    tgrid : integer;
    successFlag : boolean;
begin
  successFlag := true;
  KeyValue := '';
  If FORMSShowModalAsSelect(KeyValue,'') = mrOK Then Begin
    KeyValueDsp := dmodule.SingleValue('select name||''(''||abbreviation||'')'' from forms where id='+keyValue);
    dmodule.CommitTrans;
    massBegin(Sender, 1);
    try

		 if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
      massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clChangeFor,keyValue,keyValueDsp,successFlag,false); quickInsertMode := false;
     end;
		 For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
      if successFlag = false then break;
		  Query.Bookmark := Grid.SelectedRows.Items[tgrid];
      massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clChangeFor,keyValue,keyValueDsp,successFlag,false); quickInsertMode := false;
		 End;

    Fmain.DeepRefreshImmediate('ActionFOR_CHANGEClick');
    BRefreshClick(nil);
    finally
      massEnd;
    end;
  end;
end;

procedure TFBrowseCLASSES.ActionDESC1_CHANGEClick(Sender: TObject);
Var KeyValue : ShortString;
    tgrid : integer;
    successFlag : boolean;
begin
  successFlag := true;
  KeyValue := '';
  If FIN_LOOKUP_VALUESShowModalAsMultiselectExt(FProgramSettings.getClassDescPlural(1),KeyValue) = mrOK Then Begin
    dmodule.CommitTrans;
    massBegin(Sender, 1);
    try

		 if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
      massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clChangeDesc1,keyValue,'',successFlag,false); quickInsertMode := false;
     end;
		 For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
      if successFlag = false then break;
		  Query.Bookmark := Grid.SelectedRows.Items[tgrid];
      massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clChangeDesc1,keyValue,'',successFlag,false); quickInsertMode := false;
		 End;

    Fmain.DeepRefreshImmediate('ActionDESC1_CHANGEClick');
    BRefreshClick(nil);
    finally
      massEnd;
    end;
  end;
end;

procedure TFBrowseCLASSES.ActionDESC2_CHANGEClick(Sender: TObject);
Var KeyValue : ShortString;
    tgrid : integer;
    successFlag : boolean;
begin
  successFlag := true;
  KeyValue := '';
  If FIN_LOOKUP_VALUESShowModalAsMultiselectExt(FProgramSettings.getClassDescPlural(2),KeyValue) = mrOK Then Begin
    dmodule.CommitTrans;
    massBegin(Sender, 1);
    try

		 if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
      massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clChangeDesc2,keyValue,'',successFlag,false); quickInsertMode := false;
     end;
		 For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
      if successFlag = false then break;
		  Query.Bookmark := Grid.SelectedRows.Items[tgrid];
      massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clChangeDesc2,keyValue,'',successFlag,false); quickInsertMode := false;
		 End;

    Fmain.DeepRefreshImmediate('ActionDESC2_CHANGEClick');
    BRefreshClick(nil);
    finally
      massEnd;
    end;
  end;
end;

procedure TFBrowseCLASSES.ActionCOLOR_CHANGEClick(Sender: TObject);
Var KeyValue : ShortString;
    tgrid : integer;
    successFlag : boolean;
begin
  successFlag := true;
  If ColorDialog1.Execute Then Begin
    KeyValue := intToStr(ColorDialog1.Color);
    dmodule.CommitTrans;
    massBegin(Sender, 1);
    try

		 if (Grid.SelectedRows.Count = 0) and (successFlag = true) then begin
      massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clChangeCColor,keyValue,'',successFlag,false); quickInsertMode := false;
     end;
		 For tgrid := 0 To Grid.SelectedRows.Count - 1 Do Begin
      if successFlag = false then break;
		  Query.Bookmark := Grid.SelectedRows.Items[tgrid];
      massStep; quickInsertMode := true; Fmain.modifyClass(Query.FieldByName('ID').AsString,0,0,0,0,clChangeCColor,keyValue,'',successFlag,false); quickInsertMode := false;
		 End;

    Fmain.DeepRefreshImmediate('ActionCOLOR_CHANGEClick');
    BRefreshClick(nil);
    finally
      massEnd;
    end;
  end;
end;

procedure TFBrowseCLASSES.BitBtn1Click(Sender: TObject);
begin
  if ChSelectedDates.Checked then ChSelectedDates.Checked := false;
  FDAY_FROM.Visible := true;
  FDAY_TO.Visible := true;
  SkipRefresh := true; FDAY_FROM.Clear;
  SkipRefresh := true; FDAY_TO.Clear;
  BRefreshClick(nil);
end;

end.
