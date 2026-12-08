unit UFDBSpace;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, UFormConfig, StdCtrls, Buttons, ExtCtrls, Grids, DBGrids, Db, ADODB;

const
  cCollapsedHeight = 150;
  cExpandedHeight  = 420;

type
  TFDBSpace = class(TFormConfig)
    TopPanel: TPanel;
    LUsed: TLabel;
    LLimit: TLabel;
    LFree: TLabel;
    BDetails: TBitBtn;
    Grid: TDBGrid;
    DS: TDataSource;
    SummaryQuery: TADOQuery;
    SegmentsQuery: TADOQuery;
    UsageBar: TPaintBox;
    procedure FormShow(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure BDetailsClick(Sender: TObject);
    procedure UsageBarPaint(Sender: TObject);
    procedure GridDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
  private
    FUsedPercent    : Extended;
    FHeadroomMB     : Extended;
    FSegmentsLoaded : Boolean;
    Procedure RefreshSummary;
    Procedure LoadSegments;
  public
    { Public declarations }
  end;

var
  FDBSpace: TFDBSpace;

implementation

{$R *.dfm}

uses dm, UUtilityParent;

procedure TFDBSpace.FormShow(Sender: TObject);
begin
  inherited;
  Grid.Visible    := False;
  Height          := cCollapsedHeight;
  FSegmentsLoaded := False;
  RefreshSummary;
end;

procedure TFDBSpace.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then Close;
end;

procedure TFDBSpace.BDetailsClick(Sender: TObject);
begin
  Grid.Visible := not Grid.Visible;
  if Grid.Visible then begin
    Height := cExpandedHeight;
    BDetails.Caption := 'Ukryj szczeg'#243#179'y';
    if not FSegmentsLoaded then LoadSegments;
  end else begin
    Height := cCollapsedHeight;
    BDetails.Caption := 'Szczeg'#243#179'y';
  end;
end;

// Size in MB as "242 MB" or "1,25 GB".
Function FormatSizeMB(aMB : Extended) : String;
begin
  if aMB >= 1024 then Result := FormatFloat('0.00', aMB / 1024) + ' GB'
                 else Result := FormatFloat('0', aMB) + ' MB';
end;

// What matters for the user is how much application data can still be
// stored before Oracle XE refuses with ORA-12954 (12 GB limit):
//   free space inside the user-data files (they need not grow for it)
// + how far those files may still autoextend without the total
//   allocated size of all datafiles crossing 12 GB.
// SYSTEM/SYSAUX/UNDO/TEMP are not application data and are left out.
Procedure TFDBSpace.RefreshSummary;
Var SummarySQL : String;
    appUsedMB  : Extended;
    totalGB    : Extended;
begin
  Screen.Cursor := crHourGlass;
  try
    SummarySQL :=
      'WITH f AS ( '+
      '  SELECT df.tablespace_name, df.bytes, df.maxbytes, df.autoextensible, '+
      '         ts.contents, NVL(fs.free,0) AS free '+
      '  FROM   dba_data_files df '+
      '  JOIN   dba_tablespaces ts ON ts.tablespace_name = df.tablespace_name '+
      '  LEFT JOIN (SELECT file_id, SUM(bytes) AS free FROM dba_free_space GROUP BY file_id) fs '+
      '         ON fs.file_id = df.file_id), '+
      't AS (SELECT SUM(bytes) AS total FROM f), '+
      'u AS (SELECT NVL(SUM(bytes - free),0) AS used, '+
      '             NVL(SUM(free),0) AS free_inside, '+
      '             NVL(SUM(CASE WHEN autoextensible = ''YES'' '+
      '                          THEN GREATEST(maxbytes - bytes,0) ELSE 0 END),0) AS can_grow '+
      '      FROM f '+
      '      WHERE contents = ''PERMANENT'' AND tablespace_name NOT IN (''SYSTEM'',''SYSAUX'')) '+
      'SELECT ROUND(t.total/1024/1024/1024,2) AS total_gb, '+
      '       12 AS limit_gb, '+
      '       ROUND(u.used/1024/1024) AS app_used_mb, '+
      '       ROUND((u.free_inside + LEAST(u.can_grow, GREATEST(12*POWER(1024,3) - t.total,0)))/1024/1024) AS headroom_mb '+
      'FROM t, u';
    SummaryQuery.Close;
    SummaryQuery.SQL.Text := SummarySQL;
    try
      SummaryQuery.Open;
    except
      copyToClipboard(SummarySQL);
      raise;
    end;
    appUsedMB    := SummaryQuery.FieldByName('app_used_mb').AsFloat;
    FHeadroomMB  := SummaryQuery.FieldByName('headroom_mb').AsFloat;
    totalGB      := SummaryQuery.FieldByName('total_gb').AsFloat;
    if appUsedMB + FHeadroomMB > 0 then
      FUsedPercent := appUsedMB / (appUsedMB + FHeadroomMB) * 100
    else
      FUsedPercent := 0;

    LUsed.Caption  := 'Dane aplikacji: ' + FormatSizeMB(appUsedMB);
    LFree.Caption  := 'Mo'#191'na jeszcze zapisa'#230': ' + FormatSizeMB(FHeadroomMB);
    LLimit.Caption := 'Pliki bazy: ' + FormatFloat('0.00', totalGB) + ' GB (limit XE '
                      + SummaryQuery.FieldByName('limit_gb').AsString + ' GB)';
    LFree.Font.Style := [fsBold];
    LUsed.ShowHint  := True;
    LFree.ShowHint  := True;
    LLimit.ShowHint := True;
    LUsed.Hint  := 'Rozmiar danych zapisanych w bazie (bez tablespace''ów systemowych).';
    LFree.Hint  := 'Tyle danych mo'#191'na jeszcze zapisa'#230', zanim Oracle XE zg'#179'osi b'#179#185'd ORA-12954 (limit 12 GB).';
    LLimit.Hint := 'Suma rozmiar'#243'w wszystkich plik'#243'w danych, w tym SYSAUX i UNDO. '
                 + 'Mo'#191'e przekracza'#230' 12 GB - wa'#191'ne jest pole "Mo'#191'na jeszcze zapisa'#230'".';
    SummaryQuery.Close;
    UsageBar.Invalidate;
  finally
    Screen.Cursor := crDefault;
  end;
end;

Procedure TFDBSpace.LoadSegments;
Var SegmentsSQL : String;
begin
  Screen.Cursor := crHourGlass;
  try
    SegmentsSQL :=
      'SELECT owner, segment_name, segment_type, '+
      '       ROUND(bytes/1024/1024,2) MB '+
      'FROM dba_segments '+
      'ORDER BY bytes DESC '+
      'FETCH FIRST 20 ROWS ONLY';
    SegmentsQuery.Close;
    SegmentsQuery.SQL.Text := SegmentsSQL;
    try
      SegmentsQuery.Open;
    except
      copyToClipboard(SegmentsSQL);
      raise;
    end;
    UFormConfig.AutoFitGridColumns(Grid, SegmentsQuery);
    FSegmentsLoaded := True;
  finally
    Screen.Cursor := crDefault;
  end;
end;

procedure TFDBSpace.UsageBarPaint(Sender: TObject);
var
  fillWidth : Integer;
  barColor  : TColor;
  pctText   : String;
begin
  with UsageBar.Canvas do begin
    Brush.Color := RGB(232, 232, 232);
    FillRect(UsageBar.ClientRect);

    // colour by how much application data can still be stored
    if FHeadroomMB < 100 then barColor := RGB(206, 46, 46)
    else if FHeadroomMB < 500 then barColor := RGB(230, 145, 30)
    else barColor := RGB(46, 150, 74);

    fillWidth := Round((UsageBar.Width - 2) * (FUsedPercent / 100));
    if fillWidth > UsageBar.Width - 2 then fillWidth := UsageBar.Width - 2;
    if fillWidth < 0 then fillWidth := 0;

    Brush.Color := barColor;
    FillRect(Rect(1, 1, 1 + fillWidth, UsageBar.Height - 1));

    Pen.Color := RGB(150, 150, 150);
    Brush.Style := bsClear;
    Rectangle(0, 0, UsageBar.Width, UsageBar.Height);

    pctText := FormatFloat('0.0', FUsedPercent) + ' % zaj'#234'te';
    Font.Color := clBlack;
    Font.Style := [fsBold];
    Brush.Style := bsClear;
    TextOut( (UsageBar.Width - TextWidth(pctText)) div 2, (UsageBar.Height - TextHeight(pctText)) div 2, pctText);
  end;
end;

procedure TFDBSpace.GridDrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  isTopSegment : Boolean;
  cellText     : String;
begin
  isTopSegment := (not SegmentsQuery.Eof) and (SegmentsQuery.RecNo <= 3);

  if gdSelected in State then
    Grid.Canvas.Brush.Color := clHighlight
  else if isTopSegment then
    Grid.Canvas.Brush.Color := RGB(255, 228, 200)
  else if Odd(SegmentsQuery.RecNo) then
    Grid.Canvas.Brush.Color := RGB(245, 245, 245)
  else
    Grid.Canvas.Brush.Color := clWindow;

  if gdSelected in State then
    Grid.Canvas.Font.Color := clHighlightText
  else if isTopSegment then
    Grid.Canvas.Font.Color := RGB(140, 40, 0)
  else
    Grid.Canvas.Font.Color := clWindowText;

  Grid.Canvas.FillRect(Rect);

  cellText := Column.Field.DisplayText;

  if Column.FieldName = 'MB' then
    Grid.Canvas.TextRect(Rect, Rect.Right - Grid.Canvas.TextWidth(cellText) - 6, Rect.Top + 2, cellText)
  else
    Grid.Canvas.TextRect(Rect, Rect.Left + 4, Rect.Top + 2, cellText);
end;

end.
