@echo off
rem Plansoft.org - automatic update of the database (UpdateDatabase.ps1, the log in %%LOCALAPPDATA%%\Plansoft.org\UpdateDatabase)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0UpdateDatabase.ps1" %*
pause
