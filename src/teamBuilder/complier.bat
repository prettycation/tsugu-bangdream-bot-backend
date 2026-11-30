@echo off
pushd "%~dp0\..\.."
call npm run build:native
set "BUILD_STATUS=%ERRORLEVEL%"
popd
exit /b %BUILD_STATUS%
