@echo off
rem Build the mequanes sample ROM: hello.nes.asm -> hello.nes
rem Uses our source-built cc65 toolchain (ca65 + ld65).
setlocal
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1

set ROOT=C:\Users\shrap\mequanes
set CC65=%ROOT%\toolchain\bin-msvc
set SRC=%ROOT%\rom\src
set OUT=%ROOT%\rom\build
if not exist "%OUT%" mkdir "%OUT%"

echo [rom] assembling...
"%CC65%\ca65.exe" "%SRC%\hello.nes.asm" -o "%OUT%\hello.o" || goto :fail
echo [rom] linking...
"%CC65%\ld65.exe" "%OUT%\hello.o" -C "%SRC%\nes.cfg" -o "%OUT%\hello.nes" || goto :fail

echo [rom] built %OUT%\hello.nes
exit /b 0

:fail
echo [rom] FAILED
exit /b 1