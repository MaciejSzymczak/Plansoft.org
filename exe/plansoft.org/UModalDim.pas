unit UModalDim;

//2026-11: a modal window (ShowModal, also MessageDlg) dims the main window - like modern web applications.
//A semi-transparent black window over the main window is placed directly behind the topmost visible modal form
//(Screen.OnActiveFormChange). More modal forms one over another - everything under the topmost one is dimmed.
//The dimming window is disabled - a click on it behaves like a click on the disabled main window.
//No changes in the forms; the main window not shown yet (e.g. the login window) or minimized - no dimming.

interface

implementation

uses Windows, Classes, Graphics, Controls, Forms;

const
  C_DIM_ALPHA = 115;   // 0 - transparent .. 255 - black (115 = 45% black)

type
  TModalDimmer = class
  private
    FOverlay : TForm;
    procedure ActiveFormChange(Sender : TObject);
    procedure ShowBehind(Modal : TCustomForm);
    procedure HideOverlay;
  end;

var
  Dimmer : TModalDimmer;

// the topmost visible modal form (Screen.CustomForms - the most recently activated first), nil - none
function TopModalForm : TCustomForm;
var i : integer;
begin
  result := nil;
  for i := 0 to Screen.CustomFormCount - 1 do
    if (fsModal in Screen.CustomForms[i].FormState) and Screen.CustomForms[i].Visible then begin
      result := Screen.CustomForms[i];
      exit;
    end;
end;

procedure TModalDimmer.ActiveFormChange(Sender : TObject);
var modal : TCustomForm;
begin
  modal := TopModalForm;
  if (modal <> nil) and (Application.MainForm <> nil) and (modal <> Application.MainForm)
     and Application.MainForm.Visible and not IsIconic(Application.MainForm.Handle) then
    ShowBehind(modal)
  else
    HideOverlay;
end;

procedure TModalDimmer.ShowBehind(Modal : TCustomForm);
var r : TRect;
begin
  if FOverlay = nil then begin
    FOverlay := TForm.CreateNew(nil);
    FOverlay.BorderStyle     := bsNone;
    FOverlay.Color           := clBlack;
    FOverlay.AlphaBlend      := true;
    FOverlay.AlphaBlendValue := C_DIM_ALPHA;
    FOverlay.Enabled         := false;
  end;
  GetWindowRect(Application.MainForm.Handle, r);
  // shown without activation, directly behind the modal form
  SetWindowPos(FOverlay.Handle, Modal.Handle, r.Left, r.Top, r.Right - r.Left, r.Bottom - r.Top,
               SWP_NOACTIVATE or SWP_SHOWWINDOW);
end;

procedure TModalDimmer.HideOverlay;
begin
  if (FOverlay <> nil) and FOverlay.HandleAllocated then
    ShowWindow(FOverlay.Handle, SW_HIDE);
end;

initialization
  Dimmer := TModalDimmer.Create;
  Screen.OnActiveFormChange := Dimmer.ActiveFormChange;

finalization
  Screen.OnActiveFormChange := nil;
  Dimmer.FOverlay.Free;
  Dimmer.Free;

end.
