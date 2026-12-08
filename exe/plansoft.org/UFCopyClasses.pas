unit UFCopyClasses;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, UFormConfig, StdCtrls, Buttons, ExtCtrls, ComCtrls;
                                                                                                                                                                   
type
  TFCopyClasses = class(TFormConfig)
    source_date_from: TDateTimePicker;
    Label1: TLabel;
    source_date_to: TDateTimePicker;
    dest_date_from: TDateTimePicker;
    Label4: TLabel;
    dest_date_to: TDateTimePicker;
    Panel1: TPanel;
    Anuluj: TBitBtn;
    BExecute: TBitBtn;
    OwnClasses: TRadioGroup;
    whichSheets: TRadioGroup;
    BSelectSheet: TBitBtn;
    BSelectPeriodFrom: TBitBtn;
    BSelectPeriodTo: TBitBtn;
    GroupBox1: TGroupBox;
    CopyClasses: TCheckBox;
    CopyReservations: TCheckBox;
    ConsistencyGroup: TGroupBox;
    dest_period_must_be_empty: TCheckBox;
    OverlapCheck: TCheckBox;
    copyAllOrNothing: TCheckBox;
    ReplaceWith: TBitBtn;
    BitBtn1: TBitBtn;
    procedure dest_date_fromChange(Sender: TObject);
    procedure BExecuteClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure AnulujClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormCreate(Sender: TObject);
    procedure whichSheetsClick(Sender: TObject);
    procedure BSelectSheetClick(Sender: TObject);
    procedure BSelectPeriodFromClick(Sender: TObject);
    procedure BSelectPeriodToClick(Sender: TObject);
    procedure ReplaceWithClick(Sender: TObject);
    procedure BitBtn1Click(Sender: TObject);
  private
    gCanCloseQuery : boolean;
    keyValue    : shortString;
    keyValueDsp : shortString;
    //---
    replaceWithId  : shortString;
    replaceWithDsp : shortString;
    procedure refreshButtonCaption (button :TBitBtn; prefix, id, dsp, commandText : shortString);
  public
  end;

var
  FCopyClasses: TFCopyClasses;

implementation

{$R *.dfm}

uses uutilityparent, DM, DB, UFMain, autocreate, UFProgramSettings,
  UProgress, DateUtils;

procedure TFCopyClasses.FormShow(Sender: TObject);
begin
  inherited;
  whichSheets.Items.CommaText := FProgramSettings.translateMessages ( whichSheets.Items.CommaText );

  gCanCloseQuery := true;
  whichSheetsClick(nil);
end;


procedure TFCopyClasses.dest_date_fromChange(Sender: TObject);
begin
  dest_date_to.DateTime := dest_date_from.DateTime + (source_date_to.DateTime - source_date_from.DateTime);
end;



procedure TFCopyClasses.AnulujClick(Sender: TObject);
begin
 gCanCloseQuery := true;
end;

procedure TFCopyClasses.FormCloseQuery(Sender: TObject;
  var CanClose: Boolean);
begin
  inherited;
  CanClose := gCanCloseQuery;
  gCanCloseQuery := true;
end;

procedure TFCopyClasses.FormCreate(Sender: TObject);
begin
  source_date_from.DateTime := now();
  source_date_to.DateTime := now();
  dest_date_from.DateTime := now();
  dest_date_to.DateTime := now();
  keyValue    := '';
  keyValueDsp := '';
end;

procedure TFCopyClasses.whichSheetsClick(Sender: TObject);
begin
  inherited;
  BSelectSheet.Visible := whichSheets.ItemIndex <> 3;
  keyValue    := '';
  keyValueDsp := '';

  ReplaceWith.Visible := false;
  replaceWithId    := '';
  replaceWithDsp := '';

  refreshButtonCaption(BSelectSheet, '', keyValue, keyValueDsp,'Sk¹d kopiowaæ');
end;

procedure TFCopyClasses.BSelectSheetClick(Sender: TObject);
var modalResult : tmodalresult;
begin

  keyValue    := '';
  keyValueDsp := '';
  case whichSheets.ItemIndex of
   0: modalResult := LECTURERSShowModalAsSelect(KeyValue,'','0=0','');
   1: modalResult := GROUPSShowModalAsSelect(KeyValue,'','0=0','');
   2: modalResult := ROOMSShowModalAsSelect(dmodule.pResCatId0,'',KeyValue,'0=0','');
  end;

  if modalResult <> mrOK Then begin exit; end;

  ReplaceWith.Visible := false;
  case whichSheets.ItemIndex of
   0: begin keyValueDsp := dmodule.SingleValue(dm.sql_LECDESC+keyValue); end;
   1: begin keyValueDsp := dmodule.SingleValue(dm.sql_GRODESC+keyValue); ReplaceWith.Visible := true;  end;
   2: begin keyValueDsp := dmodule.SingleValue(dm.sql_ResCat0DESC+keyValue); end;
  end;

  refreshButtonCaption (BSelectSheet, '', keyValue, keyValueDsp,'Sk¹d kopiowaæ');

  replaceWithId    := '';
  replaceWithDsp := '';
  refreshButtonCaption (ReplaceWith, 'ZAMIEÑ NA: ', replaceWithId, replaceWithDsp, 'Dok¹d kopiowaæ (Wybierz tylko gdy chcesz zmieniæ grupe)');
end;

procedure TFCopyClasses.refreshButtonCaption;
begin
  if id = '' then
    button.Caption := commandText
  else
  begin
    case whichSheets.ItemIndex of
     0: button.Caption := prefix + FProgramSettings.translateMessages ( '%L.: ') + dsp;
     1: button.Caption := prefix + FProgramSettings.translateMessages ( '%G.: ') + dsp;
     2: button.Caption := prefix + 'Zasób: ' + dsp;
    end;
  end;
end;

procedure TFCopyClasses.BSelectPeriodFromClick(Sender: TObject);
Var KeyValue : ShortString;
begin
  inherited;
  KeyValue := fmain.conPeriod.Text;
  If PERIODSShowModalAsSelect(KeyValue) = mrOK Then Begin
    With DModule do begin
        Dmodule.SingleValue('SELECT TO_CHAR(DATE_FROM,''YYYY''),TO_CHAR(DATE_FROM,''MM''),TO_CHAR(DATE_FROM,''DD''),TO_CHAR(DATE_TO,''YYYY''),TO_CHAR(DATE_TO,''MM''),TO_CHAR(DATE_TO,''DD'') FROM PERIODS WHERE ID='+KeyValue);
        source_date_from.Date := EncodeDate(QWork.Fields[0].AsInteger,QWork.Fields[1].AsInteger,QWork.Fields[2].AsInteger);
        dest_date_from.Date   := source_date_from.Date;
        source_date_to.Date := EncodeDate(QWork.Fields[3].AsInteger,QWork.Fields[4].AsInteger,QWork.Fields[5].AsInteger);
        dest_date_fromChange(nil);
    End;
  End;
end;

procedure TFCopyClasses.BSelectPeriodToClick(Sender: TObject);
Var KeyValue : ShortString;
begin
  inherited;
  KeyValue := fmain.conPeriod.Text;
  If PERIODSShowModalAsSelect(KeyValue) = mrOK Then Begin
    With DModule do begin
        Dmodule.SingleValue('SELECT TO_CHAR(DATE_FROM,''YYYY''),TO_CHAR(DATE_FROM,''MM''),TO_CHAR(DATE_FROM,''DD''),TO_CHAR(DATE_TO,''YYYY''),TO_CHAR(DATE_TO,''MM''),TO_CHAR(DATE_TO,''DD'') FROM PERIODS WHERE ID='+KeyValue);
        dest_date_from.Date := EncodeDate(QWork.Fields[0].AsInteger,QWork.Fields[1].AsInteger,QWork.Fields[2].AsInteger);
        dest_date_fromChange(nil);
    End;
  End;
end;

procedure TFCopyClasses.ReplaceWithClick(Sender: TObject);
var modalResult : tmodalresult;
begin
  replaceWithId    := '';
  replaceWithDsp := '';
  case whichSheets.ItemIndex of
   0: modalResult := LECTURERSShowModalAsSelect(replaceWithId,'','0=0','');
   1: modalResult := GROUPSShowModalAsSelect(replaceWithId,'','0=0','');
   2: modalResult := ROOMSShowModalAsSelect(dmodule.pResCatId0,'',replaceWithId,'0=0','');
  end;

  if modalResult <> mrOK Then begin exit; end;

  case whichSheets.ItemIndex of
   0: replaceWithDsp := dmodule.SingleValue(dm.sql_LECDESC+replaceWithId);
   1: replaceWithDsp := dmodule.SingleValue(dm.sql_GRODESC+replaceWithId);
   2: replaceWithDsp := dmodule.SingleValue(dm.sql_ResCat0DESC+replaceWithId);
  end;

  refreshButtonCaption (ReplaceWith, 'ZAMIEÑ NA: ', replaceWithId, replaceWithDsp, 'Dok¹d kopiowaæ (Wybierz tylko gdy chcesz zmieniæ grupe)');
end;


procedure TFCopyClasses.BExecuteClick(Sender: TObject);
var error_message : string;
    cnt           : string;
    currentDay    : integer;
    currentDayDsp : string;
    TotalErrors : integer;
begin
   if DModule.ADOConnection.Connected then dmodule.CommitTrans;
   TotalErrors := 0;

 gCanCloseQuery := false;

 //if (CopyClasses.Checked) and (replaceWithId<>'') then begin
 //  SError('Odnacz pole wyboru "Zajêcia" - nie mo¿na kopiowaæ zajêæ, gdy zmieniamy grupê');
 //  exit;
 //end;


 source_date_from.Time := 0;
 source_date_to.Time   := 0;
 dest_date_from.Time   := 0;

 if (whichSheets.ItemIndex <> 3) and (keyValue = '') then
 begin
  SError('Wybierz arkusz do skopiowania');
  exit;
 end;

 if dayOfWeek(source_date_from.datetime) <> dayOfWeek(dest_date_from.datetime) then
   if question('Okresy Ÿród³owy i docelowy zaczynaj¹ siê w ró¿nych dniach tygodnia. Kontynuowaæ ?') <> id_yes then exit;

 FProgress.ProgressBar.Position :=  0;
 FProgress.ShowInfo('Kopiowanie rozk³adu zajêæ');
 FProgress.Refresh;

 try
 for currentDay := 0 to Trunc(source_date_to.DateTime - source_date_from.DateTime) Do Begin

       FProgress.ProgressBar.Position :=  Round(currentDay * 100 / (1+Trunc(source_date_to.DateTime - source_date_from.DateTime)));
       currentDayDsp :=       DateTimeToStr  (IncDay(source_date_from.datetime,currentDay));
       Self.Caption := 'Kopiowanie rozk³adu. KOPIOWANIE DNIA:'+  currentDayDsp ;
       FProgress.SetInfo('Kopiowanie rozk³adu zajêæ: ' + currentDayDsp);
       FProgress.Refresh;

			  with dmodule.QWork do begin

				SQL.Clear;
				SQL.Add('begin planner_utils.copy_data_v2(:source_date_from, :source_date_to, :dest_date_from, :dest_period_must_be_empty, :own_classes, :planner_id,'+
					  ' :selected_lec_id, :selected_gro_id, :selected_res_id, :replace_with_Id, :copyC, :copyR, :overlapAllowed, :copyAllOrNothing); end;');
				parameters.ParamByName('source_date_from').value      := IncDay(source_date_from.datetime,currentDay);
				parameters.ParamByName('source_date_to').value        := IncDay(source_date_from.datetime,currentDay);
				parameters.ParamByName('dest_date_from').value        := IncDay(dest_date_from.datetime,currentDay);
				parameters.ParamByName('own_classes').value           := iif(OwnClasses.ItemIndex = 0, 'Y', 'N');
				parameters.ParamByName('dest_period_must_be_empty').value:= iif( dest_period_must_be_empty.checked , 'Y', 'N');
				parameters.ParamByName('planner_id').value            := FMain.getUserOrRoleID;
				parameters.ParamByName('selected_lec_id').value       := iif(whichSheets.ItemIndex = 0,keyValue,'-1');
				parameters.ParamByName('selected_gro_id').value       := iif(whichSheets.ItemIndex = 1,keyValue,'-1');
				parameters.ParamByName('selected_res_id').value       := iif(whichSheets.ItemIndex = 2,keyValue,'-1');
				//v2
				parameters.ParamByName('replace_with_Id').value       := iif(whichSheets.ItemIndex = 1,replaceWithId,'');
				parameters.ParamByName('copyC').value                 := iif(CopyClasses.Checked, 'Y', 'N');
				parameters.ParamByName('copyR').value                 := iif(CopyReservations.Checked, 'Y', 'N');
				parameters.ParamByName('overlapAllowed').value        := iif(OverlapCheck.Checked, 'Y', 'N');
				parameters.ParamByName('copyAllOrNothing').value      := iif(copyAllOrNothing.checked, 'Y', 'N');
				// does not work in BDE: Ora-6502 String buffer is to small; no return value is passed
				//ParamByName('error_message').DataType      := ftString;
				//ParamByName('error_message').Size          := 255;
				//ParamByName('error_message').AsString      := error_message;
				//ParamByName('error_message').ParamType     := ptOutput;
				execSQL;
			  end;
			  error_message := dmodule.SingleValue('select planner_utils.get_output_param_char1 from dual');

			  if error_message = '' then
			  begin
				cnt := dmodule.SingleValue('select planner_utils.get_output_param_num1, planner_utils.get_output_param_num2 from dual');
        TotalErrors := TotalErrors + dmodule.QWork.Fields[1].AsInteger;
				//SError('Zrobione. '+cr+'Skopiowano rekordów: ' + cnt+ cr + ' Nie skopiowano rekordów: '+ dmodule.QWork.Fields[1].AsString );
				gCanCloseQuery := true;
			  end
			  else
			  begin
				  SError(error_message);
			  end;

 end;

 except
   on E:exception do Begin
     FProgress.Hide;
     Dmodule.RollbackTrans;
     SError('Problem ze skopiowaniem dnia:'+currentDayDsp+cr+'Nie zaznaczaj opcji "wszystko albo nic"'  +cr+ cr + cr + E.Message);
     end;
 end;

 FProgress.Hide;
 if DModule.ADOConnection.Connected then dmodule.CommitTrans;

 if TotalErrors = 0 then SError('Zrobione');
 if TotalErrors > 0 then SError('Zrobione'+cr+cr+'Zignorowano b³êdów:'+IntToStr(TotalErrors));

end;


procedure TFCopyClasses.BitBtn1Click(Sender: TObject);
begin
  OwnClasses.Visible := true;
  ConsistencyGroup.Visible := true;
end;

end.
