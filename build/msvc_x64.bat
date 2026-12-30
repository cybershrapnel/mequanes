@echo off
rem Usage: msvc_x64.bat <command> [args...]
rem Sets up the VS2022 BuildTools x64 environment, then runs the command.
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
if errorlevel 1 (
  echo [msvc_x64] vcvars64 failed
  exit /b 1
)
%*