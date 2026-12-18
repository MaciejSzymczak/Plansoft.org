unit UProgress;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, ComCtrls, CommCtrl;

type
  //2026-12: the bar with a text inside - what is being done and the percentage. TProgressBar cannot show a text
  //and a TLabel on it would be under it (a graphic control is always painted under a window), so the bar paints
  //itself here (the same class name - the .dfm and FProgress.ProgressBar.Position in the program stay unchanged).
  TProgressBar = class(ComCtrls.TProgressBar)
  private
    FInfo : string;
    procedure SetInfo(const aInfo : string);
    procedure PaintTo(dc : HDC);
    procedure PaintNow;
  protected
    procedure WndProc(var Message: TMessage); override;
  public
    property Info : string read FInfo write SetInfo;
  end;

  TFProgress = class(TForm)
    ProgressBar: TProgressBar;
  protected
    procedure DoHide; override;
  public
    //Show with the text of the operation (FProgress.Show - the bar without a text, the percentage only)
    procedure ShowInfo(const aInfo : string);
    //the text of the next step (the bar shown already)
    procedure SetInfo(const aInfo : string);
    //2026-12: above the other windows of the program (e.g. a modal window activated again after the bar was shown),
    //without taking the focus; not "always on top" - other applications are not covered
    procedure KeepOnTop;
  end;

var
  FProgress: TFProgress;

//2026-11: the progress of a long operation (e.g. spl_pkg in a production database). Nested calls keep one bar:
//progressBegin(pos) - shows the bar (pos 0..100; a nested call - the position is not changed), progressSet(pos),
//progressEnd - hides it after the last progressBegin. Call progressEnd in "finally" and before a message to the user.
//2026-12: aText - what is being done, shown inside the bar ('' - the text is not changed; a nested progressBegin
//with a text - the text of the inner operation)
procedure progressBegin(pos : integer; const aText : string = '');
procedure progressSet(pos : integer; const aText : string = '');
procedure progressEnd;
//2026-12: only the text in the bar (the position is not changed); nothing when no progressBegin is active
procedure progressText(const aText : string);

implementation

{$R *.dfm}

{ TProgressBar }

procedure TProgressBar.SetInfo(const aInfo : string);
begin
  if aInfo = FInfo then exit;
  FInfo := aInfo;
  PaintNow;
end;

//the filled part in the colour of the selection with a light text, the rest - a dark text on white;
//the text is centered (one text in two colours - clipped to the two parts)
procedure TProgressBar.PaintTo(dc : HDC);
var bmp : TBitmap;
    r, rDone, rRest : TRect;
    pct, w, tx, ty : integer;
    s : string;
begin
  r := ClientRect;
  if (r.Right <= 0) or (r.Bottom <= 0) then exit;
  if Max > Min then pct := Round((Position - Min) * 100 / (Max - Min)) else pct := 0;
  if pct < 0 then pct := 0;
  if pct > 100 then pct := 100;
  w := Round(r.Right * pct / 100);
  if FInfo <> '' then s := FInfo + '   ' + IntToStr(pct) + '%'
                 else s := IntToStr(pct) + '%';
  bmp := TBitmap.Create;
  try
    bmp.Width  := r.Right;
    bmp.Height := r.Bottom;
    with bmp.Canvas do begin
      Font.Name  := 'Tahoma';
      Font.Size  := 8;
      Font.Style := [];
      tx := (r.Right - TextWidth(s)) div 2;
      if tx < 4 then tx := 4;
      ty := (r.Bottom - TextHeight(s)) div 2;
      rDone := Rect(0, 0, w, r.Bottom);
      rRest := Rect(w, 0, r.Right, r.Bottom);
      Brush.Style := bsSolid;
      Brush.Color := clWindow;
      FillRect(rRest);
      Font.Color := clWindowText;
      Brush.Style := bsClear;
      TextRect(rRest, tx, ty, s);
      if w > 0 then begin
        Brush.Style := bsSolid;
        Brush.Color := clHighlight;
        FillRect(rDone);
        Font.Color := clHighlightText;
        Brush.Style := bsClear;
        TextRect(rDone, tx, ty, s);
      end;
      Brush.Style := bsSolid;
      Brush.Color := clBtnShadow;
      FrameRect(r);
    end;
    BitBlt(dc, 0, 0, r.Right, r.Bottom, bmp.Canvas.Handle, 0, 0, SRCCOPY);
  finally
    bmp.Free;
  end;
end;

//painted at once - during a long operation there is no message loop (WM_PAINT would come after it)
procedure TProgressBar.PaintNow;
var dc : HDC;
begin
  if not HandleAllocated then exit;
  dc := GetDC(Handle);
  try
    PaintTo(dc);
  finally
    ReleaseDC(Handle, dc);
  end;
end;

procedure TProgressBar.WndProc(var Message: TMessage);
var ps : TPaintStruct;
    dc : HDC;
begin
  case Message.Msg of
    WM_PAINT: begin
      if TWMPaint(Message).DC <> 0 then PaintTo(TWMPaint(Message).DC)
      else begin
        dc := BeginPaint(Handle, ps);
        try
          PaintTo(dc);
        finally
          EndPaint(Handle, ps);
        end;
      end;
      Message.Result := 0;
      exit;
    end;
    WM_ERASEBKGND: begin Message.Result := 1; exit; end;
    WM_TIMER: begin Message.Result := 0; exit; end; // the animation of the themed bar (XPMan) - it would paint over the text
  end;
  inherited WndProc(Message);
  case Message.Msg of
    PBM_SETPOS, PBM_DELTAPOS, PBM_STEPIT, PBM_SETRANGE, PBM_SETRANGE32: PaintNow;
  end;
end;

{ TFProgress }

procedure TFProgress.DoHide;
begin
  ProgressBar.FInfo := ''; // the next operation - its own text
  inherited;
end;

procedure TFProgress.ShowInfo(const aInfo : string);
begin
  ProgressBar.FInfo := aInfo;
  Show;
  BringToFront;
  Refresh;
  ProgressBar.PaintNow;
end;

procedure TFProgress.SetInfo(const aInfo : string);
begin
  ProgressBar.Info := aInfo;
end;

procedure TFProgress.KeepOnTop;
begin
  if Visible and HandleAllocated then
    SetWindowPos(Handle, HWND_TOP, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE);
end;

var progressDepth : integer = 0;

procedure progressSet(pos : integer; const aText : string = '');
begin
  if (FProgress = nil) or (progressDepth <= 0) then exit;
  if pos < 0 then pos := 0;
  if pos > 100 then pos := 100;
  if aText <> '' then FProgress.ProgressBar.FInfo := aText; // painted with the position (once)
  FProgress.ProgressBar.Max := 100;
  if FProgress.ProgressBar.Position = pos then FProgress.ProgressBar.PaintNow
                                          else FProgress.ProgressBar.Position := pos;
  FProgress.KeepOnTop;
  FProgress.Refresh;
end;

procedure progressBegin(pos : integer; const aText : string = '');
begin
  if FProgress = nil then exit;
  inc(progressDepth);
  if progressDepth > 1 then begin
    if aText <> '' then FProgress.SetInfo(aText);
    exit;
  end;
  FProgress.ShowInfo(aText);
  progressSet(pos);
end;

procedure progressText(const aText : string);
begin
  if (FProgress = nil) or (progressDepth <= 0) then exit;
  FProgress.SetInfo(aText);
  FProgress.KeepOnTop;
end;

procedure progressEnd;
begin
  if (FProgress = nil) or (progressDepth <= 0) then exit;
  dec(progressDepth);
  if progressDepth = 0 then FProgress.Hide;
end;

end.
