@echo off
call npm run build
if errorlevel 1 exit /b 1
