@echo off
rem Build the mequanes title screen ROM: title.nes.asm -> title.nes
rem Uses our source-built cc65 toolchain (ca65 + ld65).
setlocal
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1

set ROOT=C:\Users\shrap\mequanes
set CC65=%ROOT%\toolchain\bin-msvc
set SRC=%ROOT%\rom\src
set OUT=%ROOT%\rom\build
if not exist "%OUT%" mkdir "%OUT%"

echo [rom] assembling title...
"%CC65%\ca65.exe" "%SRC%\title.nes.asm" -o "%OUT%\title.o" || goto :fail
echo [rom] linking title...
"%CC65%\ld65.exe" "%OUT%\title.o" -C "%SRC%\nes.cfg" -o "%OUT%\title.nes" || goto :fail

echo [rom] built %OUT%\title.nes
exit /b 0

:fail
echo [rom] FAILED
exit /b 1