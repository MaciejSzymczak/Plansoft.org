unit UFMassImport;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, UFormConfig, StdCtrls, Buttons, ExtCtrls, OleServer, ExcelXP, UutilityParent,
  ComCtrls, db, ADODB;

type
  TFMassImport = class(TFormConfig)
    OpenDialog: TOpenDialog;
    ExcelApplication: TExcelApplication;
    PC: TPageControl;
    TabSheet1: TTabSheet;
    TabSheet2: TTabSheet;
    TabSheet3: TTabSheet;
    importType: TRadioGroup;
    BitBtn2: TBitBtn;
    BitBtn3: TBitBtn;
    BTemplate: TBitBtn;
    chbTest: TCheckBox;
    BitBtn1: TBitBtn;
    DeletePlan: TCheckBox;
    report: TADOQuery;
    DeleteAllData: TCheckBox;
    LDangerZone: TLabel;
    BDeleteAllData: TBitBtn;
    procedure RunImport(Sender: TObject);
    procedure BitBtn2Click(Sender: TObject);
    procedure BitBtn3Click(Sender: TObject);
    procedure BTemplateClick(Sender: TObject);
    procedure importTypeClick(Sender: TObject);
    procedure BitBtn1Click(Sender: TObject);
    procedure DeleteAllDataClick(Sender: TObject);
    procedure BDeleteAllDataClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    myQuery: TADOQuery;
    procedure ImportTimetable;
    function  LoadTimetableFile(const reportFile : string) : boolean;
    procedure ExecLong(const sqlText : string);
    procedure SaveReport(const sqlText, fileName : string);
    procedure showImportPage;
  public
    // 2026-12: okno otwarte z Kopiowanie rozk³adu zajêæ - po udanym imporcie u³o¿onego rozk³adu zamyka siê (FMain.RunMassImport)
    closeAfterImport : boolean;
    procedure TT_Interface_Import(deleteExistingPlan : string);
    procedure DeleteTimetable;
  end;

var
  FMassImport: TFMassImport;

implementation

uses DM, UFMain, StrUtils, UFMessageBox, UProgress, ComObj, UUtilities, UFProgramSettings;

// po imporcie s³owniki i listy w otwartych oknach mog¹ byæ nieaktualne
const restartHint = 'Zaleca siê teraz ponowne uruchomienie aplikacji.';

// 2026-11: liczba zajêæ z pliku: komórka Excela z liczb¹ u³amkow¹ przychodzi jako tekst z przecinkiem dziesiêtnym
// (ustawienia regionalne), np. '4,5' - zamiana na liczbê niezale¿nie od NLS_NUMERIC_CHARACTERS sesji (ORA-01722)
const CLASSES_CNT_SQL = 'to_number(replace(trim(:classes_cnt), '','', ''.''), ''999999999990D99999'', ''NLS_NUMERIC_CHARACTERS=''''.,'''''')';

{$R *.dfm}

procedure TFMassImport.RunImport(Sender: TObject);
var LCID : Integer;
    lineNum : integer;
    strLineNum : shortString;
    c_col1, c_col2, c_col3, c_col4, c_col5, c_col6, c_col7, c_col8 : string;
    l_col1, l_col2, l_col3, l_col4, l_col5, l_col6, l_col7, l_col8, l_colour, l_orguni, l_orguni_id, l_orguni_id_default, l_entire : string;
    translatedMessage : string;
    uniqueCheck : TMap;
    uniqueKey, integrationId,pId : shortString;
    uniqueCheckErrorMessage : string;
    l_raw_integration_id : string;
    isDeleteRow, rowHasData : boolean;
    // 2026-12: import "Zale¿noœci" (EXCLUSIONS)
    l_kind : char;
    l_res1, l_res2, l_print, l_dfrom, l_dto, l_err, l_cnt, l_claT, l_claC : string;
    l_dateOk : boolean;
    depConflictCnt : integer;
    depConflictInfo : string;

    function verifyHeader ( cols, expectedCols : string ) : boolean;
    begin
      if lowercase(cols) <> lowercase(expectedCols) then begin
        SError('Ups, czy na pewno u¿yto odpowiedni szablon pliku? Pierwszy wiersz powinien zawieraæ nag³ówek. '+cr + 'POWINNO BYÆ:'+ expectedCols+cr + 'JEST:'+ cols);
        result := false;
        exit;
      end;
      result := true;
    end;

    function allEmpty ( const vals : array of string ) : boolean;
    var i : integer;
    begin
      result := true;
      for i := low(vals) to high(vals) do
        if vals[i] <> '' then begin result := false; exit; end;
    end;

    // 2026-12: import "Zale¿noœci" - a header cell: small letters, one space instead of line breaks
    function normHeader ( const s : string ) : string;
    var i : integer;
    begin
      result := AnsiLowerCase(Trim(s));
      for i := 1 to Length(result) do
        if (result[i] = #10) or (result[i] = #13) or (result[i] = #9) then result[i] := ' ';
      while Pos('  ', result) > 0 do result := StringReplace(result, '  ', ' ', [rfReplaceAll]);
    end;

    // the kind of the objects of a dependency: L - lecturers, G - groups, R - rooms / resources; ' ' - unknown
    function depKind ( const s : string ) : char;
    var k : string;
    begin
      k := AnsiLowerCase(Trim(s));
      if k = 'grupa' then result := 'G'
      else if (k = 'sala') or (k = 'zasób') or (k = 'zasob') then result := 'R'
      else if (k = 'wyk³adowca') or (k = 'wykladowca') then result := 'L'
      else result := ' ';
    end;

    // the id of the object of a dependency; '' and errMsg when not found or not unique. Tried in turn: the abbreviation
    // (lecturers, groups) / the name (rooms), the full name, Integration Id
    function depResId ( kind : char; const value : string; var errMsg : string ) : string;
    var conds : array of string;
        i : integer;
        table, cnt : string;
    begin
      result := '';
      errMsg := '';
      case kind of
        'L': begin
               table := 'lecturers'; SetLength(conds, 4);
               conds[0] := 'abbreviation = :v';
               conds[1] := 'first_name||'' ''||last_name = :v';
               conds[2] := 'last_name||'' ''||first_name = :v';
               conds[3] := 'integration_id = :v';
             end;
        'G': begin
               table := 'groups'; SetLength(conds, 3);
               conds[0] := 'abbreviation = :v';
               conds[1] := 'name = :v';
               conds[2] := 'integration_id = :v';
             end;
        else begin
               table := 'rooms'; SetLength(conds, 3);
               conds[0] := 'name = :v';
               conds[1] := 'name||'' ''||attribs_01 = :v';
               conds[2] := 'integration_id = :v';
             end;
      end;
      for i := 0 to High(conds) do begin
        cnt := dmodule.SingleValue('select count(*) from '+table+' where '+conds[i], 'v='+value);
        if cnt = '1' then begin
          result := dmodule.SingleValue('select id from '+table+' where '+conds[i], 'v='+value);
          exit;
        end;
        if cnt <> '0' then begin
          errMsg := 'Wartoœæ "'+value+'" pasuje do kilku obiektów ('+cnt+'). Podaj wartoœæ jednoznaczn¹, np. Integration Id.';
          exit;
        end;
      end;
      errMsg := 'Nie znaleziono obiektu "'+value+'".';
    end;

    // a date of the file: a date cell of Excel (Value2 = the number of days) or a text RRRR-MM-DD, DD.MM.RRRR, RRRR.MM.DD;
    // the result RRRR-MM-DD, '' = no date; ok = false - not a date
    function depDate ( const s : string; var ok : boolean ) : string;
    var f : double;
        d : TDateTime;
        t : string;
    begin
      ok := true;
      result := '';
      t := Trim(s);
      if t = '' then exit;
      ok := false;
      if (Length(t) = 10) and (t[5] in ['-', '.']) and (t[8] in ['-', '.']) then
        ok := TryEncodeDate(StrToIntDef(Copy(t, 1, 4), 0), StrToIntDef(Copy(t, 6, 2), 0), StrToIntDef(Copy(t, 9, 2), 0), d)
      else if (Length(t) = 10) and (t[3] in ['-', '.']) and (t[6] in ['-', '.']) then
        ok := TryEncodeDate(StrToIntDef(Copy(t, 7, 4), 0), StrToIntDef(Copy(t, 4, 2), 0), StrToIntDef(Copy(t, 1, 2), 0), d)
      else if TryStrToFloat(t, f) and (f >= 1) and (f < 2958466) then begin
        d := Int(f);
        ok := true;
      end;
      if ok then result := FormatDateTime('yyyy"-"mm"-"dd', d);
    end;

    // an error in a row of the file: the message, nothing is saved
    procedure depError ( const msg : string );
    begin
      FProgress.Hide;
      dmodule.RollbackTrans;
      SError(l_entire + msg);
    end;

    procedure addPermission( pObjectAlias : string; pId : String );
      procedure add(pwhoId : String);
      begin
       dmodule.SQL(myQuery,
         'merge into '+pObjectAlias+'_PLA m using (select :ppla_id ppla_id, :pobj_id pobj_id from dual) new on (m.PLA_ID = new.ppla_id and m.'+pObjectAlias+'_ID = new.pobj_id)'+
        ' when not matched then insert (id, PLA_ID, '+pObjectAlias+'_ID) values '+'('+pObjectAlias+'PLA_SEQ.NEXTVAL, new.ppla_id, new.pobj_id)'
       , 'ppla_id='+pwhoId+';pobj_id='+pId);
      end;
    begin
      add(UserID);
      if not isBlank(FMain.conrole.Text) then add(FMain.CONROLE.Text);
    end;

    function deleteIfPermitted( pObjectAlias, pTableName : string ) : boolean;
    var objId : shortString;
    begin
      result := true;
      objId := dmodule.SingleValue('select max(id) from '+pTableName+' where integration_id = :integration_id','integration_id='+l_raw_integration_id);
      if objId = '' then exit;

      if dmodule.SingleValue('select count(1) from '+pObjectAlias+'_PLA where PLA_ID = :pla_id and '+pObjectAlias+'_ID = :obj_id and ACCESS_TYPE=''E'''
                            , 'pla_id='+FMain.getUserOrRoleID+';obj_id='+objId) = '0' then begin
        SError(l_entire + 'Brak uprawnienia do usuniecia rekordu (integration_id='+l_raw_integration_id+'). Wymagane jest uprawnienie '+pObjectAlias+'_PLA dla biezacego uzytkownika lub roli.');
        result := false;
        exit;
      end;

      dmodule.SQL(myQuery, 'delete from '+pTableName+' where id = :id', 'id='+objId);
    end;

begin
  if importType.ItemIndex = -1 then begin
    SError('Zaznacz jakie dane chcesz pobraæ');
    PC.ActivePageIndex := 0;
    exit;
  end;

  if importType.ItemIndex = 6 then begin
    ImportTimetable;
    exit;
  end;

  myQuery := tadoquery.Create(self);
  dmodule.resetConnection(myQuery);
  dmodule.commitTrans;  //=beginTrans

  if openDialog.Execute then begin
    FProgress.ShowInfo('Import danych z pliku Excel');
    LCID := GetUserDefaultLCID;
    ExcelApplication.Connect;
    ExcelApplication.Visible[LCID] := true;
    ExcelApplication.Workbooks.Open(opendialog.FileName,
                       EmptyParam, //UpdateLinks: OleVariant
                       EmptyParam, //ReadOnly: OleVariant
                       EmptyParam, //Format: OleVariant
                       EmptyParam, //Password: OleVariant
                       EmptyParam, //WriteResPassword: OleVariant
                       EmptyParam, //IgnoreReadOnlyRecommended: OleVariant
                       EmptyParam, //Orign: OleVariant
                       EmptyParam, //Delimiter: OleVariant
                       EmptyParam, //Editable: OleVariant
                       EmptyParam, //Notify: OleVariant
                       EmptyParam, //Converter: OleVariant
                       EmptyParam, //AddToMru: OleVariant
                       EmptyParam, //local
                       EmptyParam, //corruptload
                       LCID );
    lineNum := 1;
    strLineNum := intToStr ( LineNum );

    c_col1 := ExcelApplication.Range['A'+strLineNum,'A'+strLineNum].Value2;
    c_col2 := ExcelApplication.Range['B'+strLineNum,'B'+strLineNum].Value2;
    c_col3 := ExcelApplication.Range['C'+strLineNum,'C'+strLineNum].Value2;
    c_col4 := ExcelApplication.Range['D'+strLineNum,'D'+strLineNum].Value2;
    c_col5 := ExcelApplication.Range['E'+strLineNum,'E'+strLineNum].Value2;
    c_col6 := ExcelApplication.Range['F'+strLineNum,'F'+strLineNum].Value2;
    c_col7 := ExcelApplication.Range['G'+strLineNum,'G'+strLineNum].Value2;
    c_col8 := ExcelApplication.Range['H'+strLineNum,'H'+strLineNum].Value2;

    l_orguni_id_default := dmodule.SingleValue('select min(id) from org_units');


    //check file header
    case importType.ItemIndex of
      0:if not verifyHeader ( c_col1+', '+c_col2+', '+c_col3+', '+c_col4+', '+c_col5+', '+c_col6+', '+c_col7+', '+c_col8, 'Skrót, Tytu³, Imiê, Nazwisko, Przedmioty, S³owa kluczowe, Integration Id, Jednostka organizacyjna'                                                  ) then exit;
      1:if not verifyHeader ( c_col1+', '+c_col2+', '+c_col3+', '+c_col4+', '+c_col5+', '+c_col6+', '+c_col7+', '+c_col8, 'Skrót, Nazwa, Liczba studentów, Typ grupy(stacjonarne/niestacjonarne/inne), Dodatkowy opis, S³owa kluczowe, Integration Id, Jednostka organizacyjna') then exit;
      2:if not verifyHeader ( c_col1+', '+c_col2+', '+c_col3+', '+c_col4+', '+c_col5+', '+c_col6+', '+c_col7,             'Sala, Budynek, Pojemnoœæ, Wyposa¿enie, S³owa kluczowe, Integration Id, Jednostka organizacyjna'                                                     ) then exit;
      3:if not verifyHeader ( c_col1+', '+c_col2+', '+c_col3+', '+c_col4+', '+c_col5+', '+c_col6,                         'Skrót, Nazwa, Kierunki, S³owa kluczowe, Integration Id, Jednostka organizacyjna'                                                                    ) then exit;
      4:if not verifyHeader ( c_col1+', '+c_col2+', '+c_col3+', '+c_col4,                                     'Skrót, Nazwa, Rodzaj (C=Forma zajêæ R=Forma rezerwacji), Integration Id'                                                                            ) then exit;
      //2026-12: Zale¿noœci - the headers of the template have line breaks; only the beginnings are checked
      7:if not ( (Pos('rodzaj', normHeader(c_col1)) = 1) and (normHeader(c_col4) = 'integration id') and (Pos('pokazywa', normHeader(c_col5)) = 1)
                 and (Pos('data', normHeader(c_col6)) = 1) and (Pos('data', normHeader(c_col7)) = 1) ) then begin
          SError('Ups, czy na pewno u¿yto odpowiedni szablon pliku? Pierwszy wiersz powinien zawieraæ nag³ówek. '+cr+
                 'POWINNO BYÆ: Rodzaj (Grupa, Sala, Wyk³adowca), Obiekt nadrzêdny, Obiekt podrzêdny, Integration Id, Pokazywaæ na rozk³adzie?, Data obowi¹zywania od, Data obowi¹zywania do'+cr+
                 'JEST: '+normHeader(c_col1)+', '+normHeader(c_col2)+', '+normHeader(c_col3)+', '+normHeader(c_col4)+', '+normHeader(c_col5)+', '+normHeader(c_col6)+', '+normHeader(c_col7));
          exit;
        end;
      //no verification for time table
    end;

    uniqueCheck := Tmap.Create;
    uniqueCheck.init(false);
    uniqueCheckErrorMessage := '';
    depConflictCnt := 0;
    depConflictInfo := '';

    case importType.ItemIndex of
      //0:
      //1:
      //2:
      //3:
      //4:
      5: DModule.SQL('Begin Delete from tt_interface where created_by=user; commit; end;');
    end;


     FProgress.ProgressBar.Position :=  50;
     FProgress.Refresh;

    repeat
      lineNum := lineNum + 1;
      strLineNum := intToStr ( LineNum );
      l_col1 := ExcelApplication.Range['A'+strLineNum,'A'+strLineNum].Value2;
      l_col2 := ExcelApplication.Range['B'+strLineNum,'B'+strLineNum].Value2;
      l_col3 := ExcelApplication.Range['C'+strLineNum,'C'+strLineNum].Value2;
      l_col4 := ExcelApplication.Range['D'+strLineNum,'D'+strLineNum].Value2;
      l_col5 := ExcelApplication.Range['E'+strLineNum,'E'+strLineNum].Value2;
      l_col6 := ExcelApplication.Range['F'+strLineNum,'F'+strLineNum].Value2;
      l_col7 := ExcelApplication.Range['G'+strLineNum,'G'+strLineNum].Value2;
      l_col8 := ExcelApplication.Range['H'+strLineNum,'H'+strLineNum].Value2;
      l_colour       := intToStr( getRandomColor );
      rowHasData := (l_col1<>'') or (l_col2<>'') or (l_col3<>'') or (l_col4<>'') or (l_col5<>'') or (l_col6<>'') or (l_col7<>'') or (l_col8<>'');
      //2026-12: Zale¿noœci - a row with the kind only (e.g. the rest of the template) ends the file
      if importType.ItemIndex = 7 then rowHasData := (l_col2<>'') or (l_col3<>'') or (l_col4<>'');

      l_entire       := 'Rekord danych:' + cr+ cr + 'Wiersz:' +  strLineNum + cr;
      if c_col1 <> '' then l_entire := l_entire + c_col1 + ':'+ l_col1 + cr;
      if c_col2 <> '' then l_entire := l_entire + c_col2 + ':'+ l_col2 + cr;
      if c_col3 <> '' then l_entire := l_entire + c_col3 + ':'+ l_col3 + cr;
      if c_col4 <> '' then l_entire := l_entire + c_col4 + ':'+ l_col4 + cr;
      if c_col5 <> '' then l_entire := l_entire + c_col5 + ':'+ l_col5 + cr;
      if c_col6 <> '' then l_entire := l_entire + c_col6 + ':'+ l_col6 + cr;
      if c_col7 <> '' then l_entire := l_entire + c_col7 + ':'+ l_col7 + cr;
      if c_col8 <> '' then l_entire := l_entire + c_col8 + ':'+ l_col8 + cr;
      l_entire := l_entire + cr +cr;

      case importType.ItemIndex of
        0: begin uniqueKey := l_col1;             l_raw_integration_id := l_col7; integrationId := nvl(l_col7, uniqueKey); end;
        1: begin uniqueKey := l_col1;             l_raw_integration_id := l_col7; integrationId := nvl(l_col7, uniqueKey); end;
        2: begin uniqueKey := l_col1+', '+l_col2; l_raw_integration_id := l_col6; integrationId := nvl(l_col6, uniqueKey); end;
        3: begin uniqueKey := l_col1;             l_raw_integration_id := l_col5; integrationId := nvl(l_col5, uniqueKey); end;
        4: begin uniqueKey := l_col1;             l_raw_integration_id := l_col4; integrationId := nvl(l_col4, uniqueKey); end;
        5: begin uniqueKey := l_col7;             l_raw_integration_id := l_col7; integrationId := uniqueKey;              end;
        7: begin uniqueKey := nvl(l_col4, l_col1+', '+l_col2+', '+l_col3); l_raw_integration_id := l_col4; integrationId := l_col4; end;
      end;

      case importType.ItemIndex of
        0: isDeleteRow := (l_raw_integration_id<>'') and allEmpty([l_col1,l_col2,l_col3,l_col4,l_col5,l_col6,l_col8]);
        1: isDeleteRow := (l_raw_integration_id<>'') and allEmpty([l_col1,l_col2,l_col3,l_col4,l_col5,l_col6,l_col8]);
        2: isDeleteRow := (l_raw_integration_id<>'') and allEmpty([l_col1,l_col2,l_col3,l_col4,l_col5,l_col7]);
        3: isDeleteRow := (l_raw_integration_id<>'') and allEmpty([l_col1,l_col2,l_col3,l_col4,l_col6]);
        4: isDeleteRow := (l_raw_integration_id<>'') and allEmpty([l_col1,l_col2,l_col3]);
        5: isDeleteRow := (l_raw_integration_id<>'') and allEmpty([l_col1,l_col2,l_col3,l_col4,l_col5,l_col6]);
        7: isDeleteRow := (l_raw_integration_id<>'') and allEmpty([l_col1,l_col2,l_col3,l_col5,l_col6,l_col7]);
      end;

      //l_orguni_id
      case importType.ItemIndex of
        0: l_orguni := l_col8;
        1: l_orguni := l_col8;
        2: l_orguni := l_col7;
        3: l_orguni := l_col6;
        //4: no orguni for form
        //5: no orguni for time table
      end;
      if (l_orguni='') then
        l_orguni_id :=  l_orguni_id_default
      else
        l_orguni_id :=  dmodule.SingleValue('select id from org_units where integration_id = '''+l_orguni+''' or name = '''+l_orguni+''' or code = '''+l_orguni+'''');
      l_orguni_id := nvl(l_orguni_id, l_orguni_id_default);

      if (not isDeleteRow) then begin
      if ( uniqueCheck.getIndex(uniqueKey) <> -1 ) then begin
        uniqueCheckErrorMessage := merge( uniqueCheckErrorMessage, format('%s', [uniqueKey]), cr);
        //uniqueCheckErrorFlag := true;
      end
      else begin
        uniqueCheck.addKeyValue(uniqueKey, uniqueKey);
        uniqueCheck.prepare;
      end;
      end;

      if rowHasData then begin
        try
          case importType.ItemIndex of
            0: begin
                 if isDeleteRow then begin
                   if not deleteIfPermitted('LEC','lecturers') then begin dmodule.RollbackTrans; exit; end;
                 end else begin
                 dmodule.SQL(myQuery,
                             'merge into lecturers m using (select :abbreviation abbreviation, :title title, :first_name first_name, :last_name last_name, :colour colour, :orguni_id orguni_id, :desc1 desc1, :desc2 desc2, :integration_id integration_id from dual) new'+
                             ' on (m.integration_id = new.integration_id)'+
                             ' when not matched then insert (id, abbreviation, title, first_name, last_name, colour, orguni_id, desc1, desc2, integration_id, diff_notifications) '+'values (main_seq.nextval, new.abbreviation, new.title, new.first_name, new.last_name, new.colour, new.orguni_id, new.desc1, new.desc2, new.integration_id, ''-'')'+
                             ' when matched then update set title=new.title, first_name=new.first_name, last_name=new.last_name, desc1=new.desc1, desc2=new.desc2, abbreviation=new.abbreviation, orguni_id=new.orguni_id'
                           , 'abbreviation='+l_col1+';title='+l_col2+';first_name='+l_col3+';last_name='+l_col4+';colour='+l_colour+';orguni_id='+l_orguni_id+';desc1='+l_col5+';desc2='+l_col6+';integration_id='+integrationId);
                 pId := dmodule.SingleValue('select id from lecturers where integration_id = :integration_id','integration_id='+integrationId);
                 addPermission ('LEC', pId);
                 end;
               end;
            1: begin
                 if isDeleteRow then begin
                   if not deleteIfPermitted('GRO','groups') then begin dmodule.RollbackTrans; exit; end;
                 end else begin
                 if lowerCase(l_col4) = 'stacjonarne' then l_col4 := 'STATIONARY';
                 if lowerCase(l_col4) = 'niestacjonarne' then l_col4 := 'EXTRAMURAL';
                 if lowerCase(l_col4) = 'inne' then l_col4 := 'OTHER';
                 if l_col4 = 'podyplomowe' then l_col4 := 'OTHER';
                 if (l_col4<>'STATIONARY') and (l_col4<>'EXTRAMURAL') and (l_col4<>'OTHER') then begin
                   SError('W kolumnie 4 dozwolone wartoœci to: "stacjonarne" lub "niestacjonarne" lub "inne". Jest: "'+l_col4+'"');
                   exit;
                 end;
                 dmodule.SQL(myQuery
                           , 'merge into groups m using (select :abbreviation abbreviation, :name name, :colour colour, :group_type group_type, :number_of_peoples number_of_peoples, :desc1 desc1, :desc2 desc2, :orguni_id orguni_id, :integration_id integration_id from dual) new'+
                             ' on (m.integration_id = new.integration_id)'+
                             ' when not matched then insert (id, abbreviation, name, colour, group_type, number_of_peoples, desc1, desc2, orguni_id, integration_id) values '+'(main_seq.nextval, new.abbreviation, new.name, new.colour, new.group_type, new.number_of_peoples, new.desc1, new.desc2, new.orguni_id, new.integration_id)'+
                             ' when matched then update set name=new.name, group_type=new.group_type, number_of_peoples=new.number_of_peoples, desc1=new.desc1, desc2=new.desc2, abbreviation=new.abbreviation, orguni_id=new.orguni_id'
                           , 'abbreviation='+l_col1+';name='+l_col2+';colour='+l_colour+';group_type='+l_col4+';number_of_peoples='+l_col3+';orguni_id='+l_orguni_id+';desc1='+l_col5+';desc2='+l_col6+';integration_id='+integrationId);
                 pId := dmodule.SingleValue('select id from groups where integration_id = :integration_id','integration_id='+integrationId);
                 addPermission ('GRO', pId);
                 end;
               end;
            2: begin
                 if isDeleteRow then begin
                   if not deleteIfPermitted('ROM','rooms') then begin dmodule.RollbackTrans; exit; end;
                 end else begin
                 dmodule.SQL(myQuery
                            , 'merge into rooms m using (select :name name, :colour colour, :rescat_id rescat_id, :attribs_01 attribs_01, :attribn_01 attribn_01, :desc1 desc1, :desc2 desc2, :orguni_id orguni_id, :integration_id integration_id from dual) new'+
                            ' on (m.name = new.name and m.attribs_01 = new.attribs_01)'+
                            ' when not matched then insert (id, name, colour, rescat_id, attribs_01, attribn_01, desc1, desc2, orguni_id, integration_id) '+'values (main_seq.nextval, new.name, new.colour, new.rescat_id, new.attribs_01, new.attribn_01, new.desc1, new.desc2, new.orguni_id, new.integration_id)'+
                            ' when matched then update set attribn_01=new.attribn_01, desc1=new.desc1, desc2=new.desc2, integration_id=new.integration_id, orguni_id=new.orguni_id'
                            , 'name='+l_col1+';colour='+l_colour+';rescat_id=1;attribs_01='+l_col2+';attribn_01='+l_col3+';orguni_id='+l_orguni_id+';desc1='+l_col4+';desc2='+l_col5+';integration_id='+integrationId);
                 pId := dmodule.SingleValue('select id from rooms where integration_id = :integration_id','integration_id='+integrationId);
                 addPermission ('ROM', pId);
                 end;
               end;
            3: begin
                 if isDeleteRow then begin
                   if not deleteIfPermitted('SUB','subjects') then begin dmodule.RollbackTrans; exit; end;
                 end else begin
                 dmodule.SQL(myQuery
                           , 'merge into subjects m using (select :abbreviation abbreviation, :name name, :colour colour, :desc1 desc1, :desc2 desc2, :orguni_id orguni_id, :integration_id integration_id from dual) new'+
                             ' on (m.integration_id = new.integration_id)'+
                             ' when not matched then insert (id, abbreviation, name, colour, desc1, desc2, orguni_id, integration_id) values (main_seq.nextval, new.abbreviation, new.name, new.colour, new.desc1, new.desc2, new.orguni_id, new.integration_id)'+
                             ' when matched then update set name=new.name, desc1=new.desc1, desc2=new.desc2, abbreviation=new.abbreviation, orguni_id=new.orguni_id'
                           , 'abbreviation='+l_col1+';name='+l_col2+';colour='+l_colour+';desc1='+l_col3+';orguni_id='+l_orguni_id+';desc2='+l_col4+';integration_id='+integrationId);
                 pId := dmodule.SingleValue('select id from subjects where integration_id = :integration_id','integration_id='+integrationId);
                 addPermission ('SUB', pId);
                 end;
               end;
            4: begin
                 if isDeleteRow then begin
                   if not deleteIfPermitted('FOR','forms') then begin dmodule.RollbackTrans; exit; end;
                 end else begin
                 if (l_col3<>'C') and (l_col3<>'R') then begin
                   SError('W kolumnie 3 dozwolone wartoœci to: "C" lub "R". C=rodzaj zajêcia. R=rodzaj rezerwacji');
                 end;
                 dmodule.SQL(myQuery
                           , 'merge into forms m using (select :abbreviation abbreviation, :name name, :kind kind, :colour colour, :integration_id integration_id from dual) new'+
                             ' on (m.integration_id = new.integration_id)'+
                             ' when not matched then insert (id, abbreviation, name, kind, colour, integration_id) values (main_seq.nextval, new.abbreviation, new.name, new.kind, new.colour, new.integration_id)'+
                             ' when matched then update set name=new.name, kind=new.kind, abbreviation=new.abbreviation'
                           , 'abbreviation='+l_col1+';name='+l_col2+';kind='+l_col3+';colour='+l_colour+';integration_id='+integrationId);
                 pId := dmodule.SingleValue('select id from forms where integration_id = :integration_id','integration_id='+integrationId);
                 addPermission ('FOR', pId);
                 end;
               end;

            5: begin
                 if isDeleteRow and FProgramSettings.Plan2Enabled.Checked then begin
                   //2026-11: Plan2 - the item of the study plan with this Integration Id is deleted
                   dmodule.SQL(myQuery, 'delete from spl_items where integration_id = :integration_id', 'integration_id='+integrationId);
                 end else if isDeleteRow then begin
                   //rekord pomijany w TT_INTERFACE (tabela jest czyszczona dla biezacego uzytkownika na poczatku importu) i kasowany z docelowej tabeli TT_COMBINATIONS
                   dmodule.SQL(myQuery, 'delete from tt_resource_lists where tt_comb_id in (select id from TT_COMBINATIONS where integration_id = :integration_id)', 'integration_id='+integrationId);
                   dmodule.SQL(myQuery, 'delete from TT_INCLUSIONS where tt_comb_id in (select id from TT_COMBINATIONS where integration_id = :integration_id)', 'integration_id='+integrationId);
                   dmodule.SQL(myQuery, 'delete from TT_COMBINATIONS where integration_id = :integration_id', 'integration_id='+integrationId);
                 end else if integrationId='' then begin
                   dmodule.SQLNoBinding(myQuery
                           , 'insert into TT_INTERFACE (integration_id, lec_integration_id, sub_integration_id, for_integration_id, gro_integration_id, per_integration_id, classes_cnt)'+
                             ' values (:integration_id, :lec_integration_id, :sub_integration_id, :for_integration_id, :gro_integration_id, :per_integration_id, '+CLASSES_CNT_SQL+')'
                           , 'lec_integration_id='+l_col1+';sub_integration_id='+l_col3+';for_integration_id='+l_col4+';gro_integration_id='+l_col2+';per_integration_id='+l_col5+';classes_cnt='+l_col6+';integration_id='+integrationId);
                 end else begin
                   dmodule.SQLNoBinding(myQuery
                           , 'merge into TT_INTERFACE m using dual on (integration_id = :integration_id)'+
                             ' when not matched then insert ( integration_id, lec_integration_id, sub_integration_id, for_integration_id, gro_integration_id, per_integration_id, classes_cnt)'+' values (:integration_id, :lec_integration_id, :sub_integration_id, :for_integration_id, :gro_integration_id, :per_integration_id, '+CLASSES_CNT_SQL+')'+
                             ' when matched then update set lec_integration_id=:lec_integration_id, sub_integration_id=:sub_integration_id, for_integration_id = :for_integration_id, '+'gro_integration_id = :gro_integration_id, per_integration_id = :per_integration_id, classes_cnt = '+CLASSES_CNT_SQL
                           , 'lec_integration_id='+l_col1+';sub_integration_id='+l_col3+';for_integration_id='+l_col4+';gro_integration_id='+l_col2+';per_integration_id='+l_col5+';classes_cnt='+l_col6+';integration_id='+integrationId);
                 end;
               end;

            //2026-12: Zale¿noœci (EXCLUSIONS) - as "Dodaj zale¿noœæ" in the windows Grupy / Wyk³adowcy / Sale: one dependency
            //of a pair, two rows (Pod: B -> C, Nad: C -> B); the existing dependency of the pair (and the rows with the same
            //Integration Id) are replaced. A row with Integration Id only - the dependency with this Integration Id is deleted.
            7: begin
                 if isDeleteRow then begin
                   dmodule.SQL(myQuery, 'delete from exclusions where integration_id = :integration_id', 'integration_id='+integrationId);
                 end else begin
                   l_kind := depKind(l_col1);
                   if l_kind = ' ' then begin depError('W kolumnie 1 dozwolone wartoœci to: "Grupa", "Sala" lub "Wyk³adowca". Jest: "'+l_col1+'"'); exit; end;
                   if (l_col2 = '') or (l_col3 = '') then begin depError('Podaj oba obiekty zale¿noœci (kolumny 2 i 3).'); exit; end;
                   l_res1 := depResId(l_kind, l_col2, l_err);
                   if l_res1 = '' then begin depError('Kolumna 2: '+l_err); exit; end;
                   l_res2 := depResId(l_kind, l_col3, l_err);
                   if l_res2 = '' then begin depError('Kolumna 3: '+l_err); exit; end;
                   if l_res1 = l_res2 then begin depError('Obiekt nie mo¿e byæ zale¿ny od samego siebie.'); exit; end;
                   l_err := ';'+AnsiLowerCase(Trim(l_col5))+';';
                   if Pos(l_err, ';tak;t;yes;y;1;+;') > 0 then l_print := '+'
                   else if Pos(l_err, ';;nie;n;no;0;-;') > 0 then l_print := '-'
                   else begin depError('W kolumnie 5 dozwolone wartoœci to: "Tak", "Nie" lub puste (= Nie). Jest: "'+l_col5+'"'); exit; end;
                   l_dfrom := depDate(l_col6, l_dateOk);
                   if not l_dateOk then begin depError('Kolumna 6: niepoprawna data "'+l_col6+'". U¿yj daty programu Excel lub tekstu RRRR-MM-DD.'); exit; end;
                   l_dto := depDate(l_col7, l_dateOk);
                   if not l_dateOk then begin depError('Kolumna 7: niepoprawna data "'+l_col7+'". U¿yj daty programu Excel lub tekstu RRRR-MM-DD.'); exit; end;
                   if (l_dfrom <> '') and (l_dto <> '') and (l_dfrom > l_dto) then begin depError('Data obowi¹zywania od jest póŸniejsza ni¿ data obowi¹zywania do.'); exit; end;

                   dmodule.SQL(myQuery,
                     'delete from exclusions where (res_id = :a and res_id_excluded = :b) or (res_id = :b2 and res_id_excluded = :a2) or integration_id = :integration_id',
                     'a='+l_res1+';b='+l_res2+';b2='+l_res2+';a2='+l_res1+';integration_id='+integrationId);
                   dmodule.SQL(myQuery,
                     'insert into exclusions (id, res_id, res_id_excluded, print_exclusion, type, date_from, date_to, integration_id)'+
                     ' values (main_seq.nextval, :a, :b, :print_exclusion, ''Pod'', to_date(:date_from, ''YYYY-MM-DD''), to_date(:date_to, ''YYYY-MM-DD''), :integration_id)',
                     'a='+l_res1+';b='+l_res2+';print_exclusion='+l_print+';date_from='+l_dfrom+';date_to='+l_dto+';integration_id='+integrationId);
                   dmodule.SQL(myQuery,
                     'insert into exclusions (id, res_id, res_id_excluded, print_exclusion, type, date_from, date_to, integration_id)'+
                     ' values (main_seq.nextval, :a, :b, :print_exclusion, ''Nad'', to_date(:date_from, ''YYYY-MM-DD''), to_date(:date_to, ''YYYY-MM-DD''), :integration_id)',
                     'a='+l_res2+';b='+l_res1+';print_exclusion='+l_print+';date_from='+l_dfrom+';date_to='+l_dto+';integration_id='+integrationId);

                   // the terms in which both objects already have classes: allowed (as in "Dodaj zale¿noœæ"), but reported
                   case l_kind of
                     'L': begin l_claT := 'lec_cla'; l_claC := 'lec_id'; end;
                     'G': begin l_claT := 'gro_cla'; l_claC := 'gro_id'; end;
                     else begin l_claT := 'rom_cla'; l_claC := 'rom_id'; end;
                   end;
                   l_cnt := dmodule.SingleValue(
                     'select count(*) from (select day, hour from '+l_claT+' where '+l_claC+' = :a and no_conflict_flag is null'+
                     ' intersect select day, hour from '+l_claT+' where '+l_claC+' = :b and no_conflict_flag is null)',
                     'a='+l_res1+';b='+l_res2);
                   if StrToIntDef(l_cnt, 0) > 0 then begin
                     inc(depConflictCnt, StrToInt(l_cnt));
                     if WordCount(depConflictInfo, [#13]) < 20 then
                       depConflictInfo := merge(depConflictInfo, l_col2+' - '+l_col3+': '+l_cnt, cr);
                   end;
                 end;
               end;
          end;
        except
        on E:exception Do Begin
          FProgress.Hide;
          If Pos(sKeyViolation, E.Message)<>0 Then Begin
           if DBMap.get (E.Message, translatedMessage) then begin
             dmodule.RollbackTrans;
             SError(l_entire + translatedMessage);
             abort;
           end;
           dmodule.RollbackTrans;
           SError(l_entire + 'Taki rekord ju¿ wprowadzono. Komunikat z bazy danych: ' + E.Message);
           abort;
          End
          else begin
           dmodule.RollbackTrans;
           SError(l_entire + 'Komunikat z bazy danych: ' + E.Message);
           Abort;
          end;
        End
          Else begin
            dmodule.RollbackTrans;
            SError(l_entire + 'Wyst¹pi³ inny b³¹d');
          end;
        end;
      end;
    until not rowHasData;

    uniqueCheck.Free;

    //if (uniqueCheckErrorFlag) then begin
    //  uniqueCheckErrorMessage := 'Dane nie zosta³y zapisane, poniewa¿ ka¿dy rekord musi posiadaæ jednoznaczny skrót. Popraw proszê plik excel i spróbuj ponownie.'+cr+'Wartoœci wystêpuj¹ce w pliku wielokrotnie:'+cr+cr+uniqueCheckErrorMessage+cr+cr+'Aby u³atwiæ znalezienie rekordów do poprawienia, skopiowano ten komunikat do schowka.';
    //  SError( uniqueCheckErrorMessage );
    //  copyToClipboard( uniqueCheckErrorMessage );
    //  dmodule.RollbackTrans;
    //  Abort;
    //end;



    if chbTest.Checked then begin
      dmodule.RollbackTrans;
      SError('Rekordy s¹ prawid³owe, dane nie zosta³y zapisane w bazie danych (uruchomienie testowe).'+cr+cr+' Liczba rekordów:' + intToStr(lineNum-2) );
    end
    else
    begin
      case importType.ItemIndex of
        0..4: SError('Rekordy zosta³y pomyœlnie zapisane.'+cr+cr+' Liczba zapisanych rekordów:' + intToStr(lineNum-2)+cr+cr+restartHint );
        7: if depConflictCnt = 0 then
             Info('Zale¿noœci zosta³y pomyœlnie zapisane.'+cr+cr+' Liczba zapisanych rekordów: ' + intToStr(lineNum-2))
           else
             Info('Zale¿noœci zosta³y pomyœlnie zapisane.'+cr+cr+' Liczba zapisanych rekordów: ' + intToStr(lineNum-2)+cr+cr+
                  'Uwaga: istniej¹ terminy ('+intToStr(depConflictCnt)+'), w których zale¿ne obiekty maj¹ ju¿ zajêcia w tym samym czasie. '+
                  'Te konflikty pozostaj¹ (nowych baza danych nie pozwoli zapisaæ):'+cr+cr+depConflictInfo);
        5: begin
             TT_Interface_Import(  iif(DeletePlan.Checked,'Y','N') );
             Info('Import zakoñczony. Wynik importu jest w raporcie.'+cr+cr+restartHint);
           end;
      end;
      importType.ItemIndex := -1;
      PC.ActivePageIndex := 0;
      dmodule.CommitTrans;
    end;

    FProgress.Hide;
    ExcelApplication.Disconnect;
    //ExcelApplication.Quit;
    //ExcelApplication.ActiveWorkbook.ActiveSheet.
  end;

end;

procedure TFMassImport.BitBtn2Click(Sender: TObject);
begin
chbTest.Checked := true;
RunImport(nil);
end;

procedure TFMassImport.BitBtn3Click(Sender: TObject);
begin
chbTest.Checked := false;
RunImport(nil);
end;

procedure TFMassImport.BTemplateClick(Sender: TObject);
begin
  case importType.ItemIndex of
   0: webBrowser('https://www.plansoft.org/wp-content/uploads/xlsx/wykladowcy.xlsx');
   1: webBrowser('https://www.plansoft.org/wp-content/uploads/xlsx/grupy.xlsx');
   2: webBrowser('https://www.plansoft.org/wp-content/uploads/xlsx/sale.xlsx');
   3: webBrowser('https://www.plansoft.org/wp-content/uploads/xlsx/przedmioty.xlsx');
   4: webBrowser('https://www.plansoft.org/wp-content/uploads/xlsx/formy_zajec.xlsx');
   5: webBrowser('https://www.plansoft.org/wp-content/uploads/xlsx/Plan_Studiow.xlsx');
   6: webBrowser('https://www.plansoft.org/wp-content/uploads/xlsx/UlozonyRozkladZajec.xlsx');
   7: webBrowser('https://www.plansoft.org/wp-content/uploads/xlsx/Zaleznosci.xlsx');
  end;
  showImportPage;
end;

procedure TFMassImport.importTypeClick(Sender: TObject);
begin
  if importType.ItemIndex <> -1 then
      PC.ActivePageIndex := 1;
end;

procedure TFMassImport.BitBtn1Click(Sender: TObject);
begin
  showImportPage;
end;

procedure TFMassImport.showImportPage;
begin
  DeletePlan.Visible := importType.ItemIndex=5;
  // kasowanie ca³ej bazy (pole + przycisk): tylko przy u³o¿onym rozk³adzie zajêæ i tylko PLANNER; zawsze domyœlnie niezaznaczone
  DeleteAllData.Visible := importType.ItemIndex=6;
  DeleteAllData.Enabled := UpperCase(dm.UserName) = 'PLANNER';
  DeleteAllData.Checked := false;
  DeleteAllDataClick(nil);
  PC.ActivePageIndex := 2;
end;

procedure TFMassImport.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then begin
    Key := 0;
    ModalResult := mrCancel;
  end;
end;

procedure TFMassImport.DeleteAllDataClick(Sender: TObject);
begin
  LDangerZone.Visible    := DeleteAllData.Visible and DeleteAllData.Checked;
  BDeleteAllData.Visible := LDangerZone.Visible;
end;

// STREFA NIEBEZPIECZNA: kasowanie ca³ej zawartoœci bazy danych - niezale¿nie od importu pliku
// (zatwierdzane od razu - truncate, nie da siê cofn¹æ)
procedure TFMassImport.BDeleteAllDataClick(Sender: TObject);
var query : TADOQuery;
begin
  if not (DeleteAllData.Visible and DeleteAllData.Enabled and DeleteAllData.Checked) then exit;
  if Question('STREFA NIEBEZPIECZNA!' + cr + cr +
              'Zostanie skasowana ca³a zawartoœæ bazy danych: zajêcia, wyk³adowcy, grupy, sale, przedmioty, formy zajêæ i historia zmian.' + cr +
              'Tej operacji nie mo¿na cofn¹æ.' + cr + cr +
              'Czy na pewno skasowaæ ca³¹ zawartoœæ bazy danych?') <> ID_YES then exit;
  dmodule.CommitTrans;
  Screen.Cursor := crHourGlass;
  query := TADOQuery.Create(self);
  try
    query.Connection     := DModule.ADOConnection;
    query.CommandTimeout := 3600;
    query.ParamCheck     := false;
    query.SQL.Text       := 'begin cla_interface_pkg.deleteAllData; end;';
    query.ExecSQL;
  finally
    query.Free;
    Screen.Cursor := crDefault;
  end;
  DeleteAllData.Checked := false;
  DeleteAllDataClick(nil);
  FMain.deepRefreshDelayed;
  Info('Ca³a zawartoœæ bazy danych zosta³a skasowana.');
end;


// wiersze pliku w formacie "U³o¿ony rozk³ad zajêæ" (tak¿e Zapisz rozk³ad zajêæ w Excel) -> CLA_INTERFACE (created_by = user)
// false: przerwano (nie wybrano pliku, z³y nag³ówek, brak danych). true: wiersze wstawione w transakcji rozpoczêtej tutaj
// (dmodule.CommitTrans) - zatwierdza j¹ albo wycofuje wywo³uj¹cy; przy wyj¹tku transakcja jest wycofywana
function TFMassImport.LoadTimetableFile(const reportFile : string) : boolean;
// kolumny K..N (Opis 3, Opis 4, Wype³nienie, Kolor) s¹ opcjonalne - plik z kolumnami A..J (wczeœniejszy szablon) te¿ jest przyjmowany
const expectedHeader = 'Data, Godzina, Wyk³adowca, Grupa, Sala, Przedmiot, Forma, Info dla studentów, Info dla planistów, W³aœciciel';
      optionalHeader = ', Opis 3, Opis 4, Wype³nienie, Kolor';
      colNames : array[1..14] of string = ('day_txt', 'hour_txt', 'lec_txt', 'gro_txt', 'rom_txt', 'sub_txt', 'for_txt', 'desc2', 'desc1', 'owner_txt',
                                           'desc3', 'desc4', 'fill_txt', 'colour_txt');
      colSizes : array[1..14] of integer = (100, 100, 4000, 4000, 4000, 1000, 1000, 1000, 1000, 255, 1000, 1000, 100, 100);
var LCID, lastRow, r, c, rowCnt : integer;
    ws, data : OleVariant;
    header, headerOpt : string;
    vals : array[1..14] of string;
    rowHasData, connected, inTrans : boolean;
    ins : TADOQuery;

  function cellText(row, col : integer) : string;
  var v : OleVariant;
  begin
    v := data[row, col];
    if VarIsEmpty(v) or VarIsNull(v) then result := ''
    else if VarType(v) = varError then result := '#B£¥D'
    // data w Excelu = liczba dni (Value2), jak TDateTime
    else if (col = 1) and ((VarType(v) = varDouble) or (VarType(v) = varDate)) then result := FormatDateTime('yyyy-mm-dd', v)
    else result := Trim(VarToStr(v));
  end;

begin
  result := false;
  if not openDialog.Execute then exit;
  if not CanOverwriteFile(reportFile) then exit;

  connected := false;
  inTrans   := false;
  ins       := nil;
  FProgress.ShowInfo('Wczytywanie pliku z rozk³adem zajêæ');
  try
    try
      LCID := GetUserDefaultLCID;
      ExcelApplication.Connect;
      connected := true;
      ExcelApplication.Workbooks.Open(opendialog.FileName,
                         EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam,
                         EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam, EmptyParam,
                         LCID );
      // ca³y arkusz jednym odczytem (odczyt komórka po komórce jest bardzo wolny przy tysi¹cach wierszy)
      ws      := ExcelApplication.ActiveSheet;
      lastRow := ws.UsedRange.Row + ws.UsedRange.Rows.Count - 1;
      if lastRow < 2 then begin
        SError('Plik nie zawiera danych. Pierwszy wiersz to nag³ówek, dane zaczynaj¹ siê od drugiego wiersza.');
        exit;
      end;
      data := ws.Range['A1', 'N' + IntToStr(lastRow)].Value2;

      header := '';
      for c := 1 to 10 do header := header + iif(c > 1, ', ', '') + cellText(1, c);
      headerOpt := '';
      for c := 11 to 14 do headerOpt := headerOpt + ', ' + cellText(1, c);
      if (AnsiLowerCase(header) <> AnsiLowerCase(expectedHeader))
         or ((headerOpt <> ', , , , ') and (AnsiLowerCase(headerOpt) <> AnsiLowerCase(optionalHeader))) then begin
        SError('Ups, czy na pewno u¿yto odpowiedni szablon pliku? Pierwszy wiersz powinien zawieraæ nag³ówek. '+cr + 'POWINNO BYÆ:'+ expectedHeader + optionalHeader+cr + 'JEST:'+ header + headerOpt);
        exit;
      end;

      dmodule.CommitTrans; // = BeginTrans
      inTrans := true;
      dmodule.SQL('delete from cla_interface where created_by = user');

      ins := TADOQuery.Create(self);
      ins.Connection := DModule.ADOConnection;
      ins.SQL.Text := 'insert into cla_interface (line_no, day_txt, hour_txt, lec_txt, gro_txt, rom_txt, sub_txt, for_txt, desc2, desc1, owner_txt, desc3, desc4, fill_txt, colour_txt)'+
                      ' values (:line_no, :day_txt, :hour_txt, :lec_txt, :gro_txt, :rom_txt, :sub_txt, :for_txt, :desc2, :desc1, :owner_txt, :desc3, :desc4, :fill_txt, :colour_txt)';
      rowCnt := 0;
      for r := 2 to lastRow do begin
        rowHasData := false;
        for c := 1 to 14 do begin
          vals[c] := Copy(cellText(r, c), 1, colSizes[c]);
          if vals[c] <> '' then rowHasData := true;
        end;
        if not rowHasData then continue;
        ins.Parameters.ParamByName('line_no').Value := r;
        for c := 1 to 14 do ins.Parameters.ParamByName(colNames[c]).Value := vals[c];
        ins.ExecSQL;
        inc(rowCnt);
        if r mod 200 = 0 then begin
          FProgress.ProgressBar.Position := 60 * r div lastRow;
          FProgress.Refresh;
        end;
      end;
      if rowCnt = 0 then begin
        dmodule.RollbackTrans;
        SError('Plik nie zawiera danych');
        exit;
      end;
      result := true;
    except
      if inTrans then dmodule.RollbackTrans;
      raise;
    end;
  finally
    ins.Free;
    if connected then ExcelApplication.Disconnect;
  end;
end;

// wywo³anie pakietu, które przy tysi¹cach wierszy mo¿e trwaæ d³ugo
procedure TFMassImport.ExecLong(const sqlText : string);
var query : TADOQuery;
begin
  query := TADOQuery.Create(self);
  try
    query.Connection     := DModule.ADOConnection;
    query.CommandTimeout := 3600;
    query.ParamCheck     := false;
    query.SQL.Text       := sqlText;
    query.ExecSQL;
  finally
    query.Free;
  end;
end;

// raport HTML z pakietu cla_interface_pkg
procedure TFMassImport.SaveReport(const sqlText, fileName : string);
begin
  report.SQL.Text := sqlText;
  report.Open;
  with TStringList.Create do try
    Text := UTF8Encode(report.Fields[0].AsString);
    SaveToFile(fileName);
  finally
    Free;
  end;
  report.Close;
end;

// U³o¿ony rozk³ad zajêæ: wiersze arkusza -> CLA_INTERFACE, zajêcia tworzy cla_interface_pkg.import
// (ka¿dy wiersz osobno - wiersze z b³êdami s¹ pomijane i pokazywane w raporcie Rozklad_Import.html)
procedure TFMassImport.ImportTimetable;
var reportFile : string;
    testRun : boolean;
begin
  testRun := chbTest.Checked;
  reportFile := uutilityParent.ApplicationDocumentsPath + 'Rozklad_Import.html';
  try
    if not LoadTimetableFile(reportFile) then exit;
    try
      FProgress.SetInfo('Wstawianie zajêæ z pliku');
      FProgress.ProgressBar.Position := 65;
      FProgress.Refresh;
      ExecLong('begin cla_interface_pkg.import; end;');

      FProgress.ProgressBar.Position := 95;
      FProgress.Refresh;
      SaveReport('select cla_interface_pkg.getReport(''' + iif(testRun, 'Y', 'N') + ''') from dual', reportFile);

      if testRun then dmodule.RollbackTrans
      else begin
        dmodule.CommitTrans;
        importType.ItemIndex := -1;
        PC.ActivePageIndex := 0;
      end;
    except
      dmodule.RollbackTrans;
      raise;
    end;
  finally
    FProgress.Hide;
  end;

  if not testRun then fmain.deepRefreshImmediate('ImportTimetable');
  ExecuteFile(reportFile, '', '', SW_SHOWMAXIMIZED);
  if not testRun then Info('Import zakoñczony. Wynik importu jest w raporcie.'+cr+cr+restartHint);
  if (not testRun) and closeAfterImport then ModalResult := mrOk;
end;

// Kopiowanie rozk³adu zajêæ | 2. Usuñ rozk³ad zajêæ wed³ug pliku: usuwa zajêcia zapisane w pliku w formacie "U³o¿ony rozk³ad zajêæ"
// (np. przed chwil¹ pobranym do nowego miejsca - przeniesienie zajêæ). Wiersz pliku = zajêcia o tym samym terminie, przedmiocie,
// formie oraz komplecie wyk³adowców, grup i sal (cla_interface_pkg.matchForDelete).
// Uprawnienia jak przy rêcznym usuwaniu (UUtilities.DeleteClass): prawo usuwania zajêæ, w³aœciciel zajêæ (tak¿e prze³o¿ony -
// "Mój zespó³"), uprawnienie do przedmiotu (planner_utils.delete_class). Zmiany s¹ zapisywane dopiero po potwierdzeniu.
procedure TFMassImport.DeleteTimetable;
var reportFile, owner, msg, oldTitle : string;
    query, upd : TADOQuery;
    cnt, total, deleted, rows : integer;
    committed : boolean;
begin
  if isIntegrated then begin
    SError('Poniewa¿ uruchomiono funkcje Zasilanie danymi innego systemu, ta funkcja nie jest dostêpna');
    exit;
  end;
  if not UutilityParent.CanDelete then begin
    SError('Nie mo¿esz usuwaæ zajêæ');
    exit;
  end;

  reportFile := uutilityParent.ApplicationDocumentsPath + 'Rozklad_Usuwanie.html';
  committed := false;
  deleted   := 0;
  query     := nil;
  upd       := nil;
  oldTitle  := OpenDialog.Title;
  OpenDialog.Title := 'Usuñ rozk³ad zajêæ wed³ug pliku';
  try
    if not LoadTimetableFile(reportFile) then exit;
    try
      FProgress.SetInfo('Wyszukiwanie zajêæ do usuniêcia');
      FProgress.ProgressBar.Position := 65;
      FProgress.Refresh;
      ExecLong('begin cla_interface_pkg.matchForDelete; end;');

      total := StrToIntDef(DModule.SingleValue('select count(*) from cla_interface where created_by = user and status = ''FND'''), 0);
      query := TADOQuery.Create(self);
      query.Connection := DModule.ADOConnection;
      query.SQL.Text := 'select ci.line_no, ci.cla_id, c.owner from cla_interface ci, classes c'+
                        ' where ci.created_by = user and ci.status = ''FND'' and c.id = ci.cla_id order by ci.line_no';
      query.Open;
      upd := TADOQuery.Create(self);
      upd.Connection := DModule.ADOConnection;
      upd.SQL.Text := 'update cla_interface set status = :status, message = :message where created_by = user and line_no = :line_no';
      cnt := 0;
      while not query.Eof do begin
        owner := query.Fields[2].AsString;
        msg   := '';
        if owner = 'AUTO' then
          msg := 'Zajêcia utworzone automatycznie (podgrupy / nadgrupy) - usuñ zajêcia, z których powsta³y'
        else if (owner <> '') and (not isOwner(owner)) then
          msg := 'Nie mo¿esz zmieniaæ zajêæ u¿ytkownika ' + owner
        else begin
          dmodule.sql('begin api.delete_class (:id ); end;', 'id=' + query.Fields[1].AsString);
          // brak uprawnienia do przedmiotu: planner_utils.delete_class pomija zajêcia bez komunikatu
          if DModule.SingleValue('select count(*) from classes where id = ' + query.Fields[1].AsString) <> '0' then
            msg := 'Brak uprawnieñ do przedmiotu';
        end;
        upd.Parameters.ParamByName('status').Value  := iif(msg = '', 'DEL', 'ERR');
        upd.Parameters.ParamByName('message').Value := msg;
        upd.Parameters.ParamByName('line_no').Value := query.Fields[0].AsInteger;
        upd.ExecSQL;
        if msg = '' then inc(deleted);
        inc(cnt);
        if (cnt mod 50 = 0) and (total > 0) then begin
          FProgress.ProgressBar.Position := 65 + 30 * cnt div total;
          FProgress.Refresh;
        end;
        query.Next;
      end;
      query.Close;
      rows := StrToIntDef(DModule.SingleValue('select count(*) from cla_interface where created_by = user'), 0);

      FProgress.ProgressBar.Position := 95;
      FProgress.Refresh;
      SaveReport('select cla_interface_pkg.getDeleteReport from dual', reportFile);
      FProgress.Hide;
      ExecuteFile(reportFile, '', '', SW_SHOWMAXIMIZED);

      if deleted = 0 then dmodule.RollbackTrans
      else if Question('Usuniêto zajêæ: ' + IntToStr(deleted) + ' (wierszy w pliku: ' + IntToStr(rows) + '). Szczegó³y s¹ w raporcie.' + cr + cr +
                       'Czy zapisaæ zmiany? Jeœli wybierzesz "Nie", ¿adne zajêcia nie zostan¹ usuniête.') = ID_YES then begin
        dmodule.CommitTrans;
        committed := true;
      end
      else dmodule.RollbackTrans;
    except
      dmodule.RollbackTrans;
      raise;
    end;
  finally
    OpenDialog.Title := oldTitle;
    query.Free;
    upd.Free;
    FProgress.Hide;
  end;

  if committed then begin
    fmain.deepRefreshImmediate('DeleteTimetable');
    Info('Zajêcia zosta³y usuniête (' + IntToStr(deleted) + ').');
  end
  else if deleted = 0 then
    Info('Nie usuniêto ¿adnych zajêæ. Szczegó³y s¹ w raporcie.')
  else
    Info('Zmiany zosta³y wycofane - ¿adne zajêcia nie zosta³y usuniête.');
end;

procedure TFMassImport.TT_Interface_Import (deleteExistingPlan : string);
var tmpFile : textfile;
    sqlstmt : string;
    query : tadoquery;
    len, off : integer;
    html : WideString;
begin
  FProgress.ProgressBar.Position :=  80;
  FProgress.Refresh;

  query := tadoquery.Create(self);
  dmodule.resetConnection ( query );
  sqlstmt := format('begin tt_interface_pkg.import(''%s''); end;',
                 [deleteExistingPlan
                ]);
  //2026-11: Plan2 - the plan goes to SPL_ITEMS (the same file template, the same report). No commit in the package -
  //RunImport commits (dmodule.CommitTrans)
  if FProgramSettings.Plan2Enabled.Checked then
    sqlstmt := format('begin spl_pkg.import_from_interface(''%s''); end;', [deleteExistingPlan]);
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

  if not CanOverwriteFile( uutilityParent.ApplicationDocumentsPath +'Plan_Import.html' ) then exit;

  AssignFile(tmpFile,  uutilityParent.ApplicationDocumentsPath +'Plan_Import.html');
  rewrite(tmpFile);

  if FProgramSettings.Plan2Enabled.Checked then begin
    //2026-11: Plan2 - spl_pkg.import_report (with the created lecturers, groups, subjects, forms), read in parts of
    //1000 characters (report_chunk) - reading a CLOB through ADO can raise "Multiple-step operation generated errors"
    len := StrToIntDef(DModule.SingleValue('select spl_pkg.import_report_prepare from dual'), 0);
    html := '';
    off := 1;
    while off <= len do begin
      DModule.SingleValue('select spl_pkg.report_chunk('+intToStr(off)+') from dual');
      if not DModule.QWork.Fields[0].IsNull then html := html + DModule.QWork.Fields[0].Value;
      off := off + 1000;
    end;
    writeln(tmpFile, UTF8Encode(html));
  end else begin
    report.SQL.Clear;
    report.SQL.Add( 'select tt_interface_pkg.getReport from dual' );
    report.Open;
    writeln(tmpFile, UTF8Encode (report.Fields[0].AsString));
  end;

  closeFile(tmpFile);
  ExecuteFile(uutilityParent.ApplicationDocumentsPath +'Plan_Import.html','','',SW_SHOWMAXIMIZED);
end;

end.
