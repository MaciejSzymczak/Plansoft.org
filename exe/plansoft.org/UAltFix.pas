unit UAltFix;

//2026-11: Delphi 7 + XP themes (TXPManifest) bug: after the Alt key (also AltGr - Polish letters, Alt+Tab) Windows
//sends WM_UPDATEUISTATE (show / hide the underlined accelerators) and the themed check boxes, radio buttons, buttons,
//group boxes erase themselves and are not painted again until the mouse moves over them - "random" missing controls
//on most windows. Fix: a hook of the thread of the application (WH_CALLWNDPROCRET) - after a window has processed
//WM_UPDATEUISTATE, the window is invalidated, so it is painted again. All windows of the application (also forms
//created in the code), no changes in the forms. Only the thread of the application, no other programs.

interface

implementation

uses Windows, Messages;

var
  hook : HHOOK = 0;

function CallWndRetProc(Code : Integer; wParam : WPARAM; lParam : LPARAM) : LRESULT; stdcall;
var p : PCWPRetStruct;
begin
  if Code = HC_ACTION then begin
    p := PCWPRetStruct(lParam);
    if p^.message = WM_UPDATEUISTATE then
      InvalidateRect(p^.hwnd, nil, True);
  end;
  result := CallNextHookEx(hook, Code, wParam, lParam);
end;

initialization
  hook := SetWindowsHookEx(WH_CALLWNDPROCRET, @CallWndRetProc, 0, GetCurrentThreadId);

finalization
  if hook <> 0 then UnhookWindowsHookEx(hook);

end.
