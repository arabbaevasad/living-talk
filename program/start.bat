@echo off
rem Starts the speech program. Options go after the name, for example: start.bat -Cpu
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0mind.ps1" %*
