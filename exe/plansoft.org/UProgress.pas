unit UProgress;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, ComCtrls;

type
  TFProgress = class(TForm)
    ProgressBar: TProgressBar;
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  FProgress: TFProgress;

//2026-11: the progress of a long operation (e.g. spl_pkg in a production database). Nested calls keep one bar:
//progressBegin(pos) - shows the bar (pos 0..100; a nested call - the position is not changed), progressSet(pos),
//progressEnd - hides it after the last progressBegin. Call progressEnd in "finally" and before a message to the user.
procedure progressBegin(pos : integer);
procedure progressSet(pos : integer);
procedure progressEnd;

implementation

{$R *.dfm}

var progressDepth : integer = 0;

procedure progressSet(pos : integer);
begin
  if (FProgress = nil) or (progressDepth <= 0) then exit;
  if pos < 0 then pos := 0;
  if pos > 100 then pos := 100;
  FProgress.ProgressBar.Max := 100;
  FProgress.ProgressBar.Position := pos;
  FProgress.Refresh;
end;

procedure progressBegin(pos : integer);
begin
  if FProgress = nil then exit;
  inc(progressDepth);
  if progressDepth > 1 then exit;
  FProgress.Show;
  FProgress.BringToFront;
  progressSet(pos);
end;

procedure progressEnd;
begin
  if (FProgress = nil) or (progressDepth <= 0) then exit;
  dec(progressDepth);
  if progressDepth = 0 then FProgress.Hide;
end;

end.
