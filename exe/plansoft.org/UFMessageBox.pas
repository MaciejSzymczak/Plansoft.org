unit UFMessageBox;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, UFormConfig, StdCtrls, Buttons, ExtCtrls;

type
  TFMessageBox = class(TFormConfig)
    Panel1: TPanel;
    BClose: TBitBtn;
    Message: TMemo;
    BitBtn1: TBitBtn;
    procedure BCloseClick(Sender: TObject);
    procedure BitBtn1Click(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormActivate(Sender: TObject);
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  FMessageBox: TFMessageBox;

implementation

Uses UUtilityParent;

{$R *.dfm}

procedure TFMessageBox.BCloseClick(Sender: TObject);
begin
  inherited;
  Close;
end;

procedure TFMessageBox.BitBtn1Click(Sender: TObject);
begin
  CopyToClipboard(Message.Text);
end;

// 2026-12: Esc zamyka okno tak¿e wtedy, gdy kursor jest w polu tekstu (np. po zaznaczeniu has³a do skopiowania) -
// wielowierszowe pole przechwytuje Esc, wiêc przycisk "Zamknij" (Cancel) go nie dostawa³
procedure TFMessageBox.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then begin
    Key := 0;
    ModalResult := mrOk;
  end;
end;

// okno jest u¿ywane wielokrotnie: po ka¿dym pokazaniu przycisk "Zamknij" ma fokus (Enter / Esc), a nie pole tekstu
procedure TFMessageBox.FormActivate(Sender: TObject);
begin
  if BClose.CanFocus then BClose.SetFocus;
end;

end.
