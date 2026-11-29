@echo off
rem Plansoft.org - automatic update of the database (AktualizujBazeDanych.ps1, the log in the folder "logs")
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0AktualizujBazeDanych.ps1" %*
pause
