@echo off
rem Build cc65 6502 toolchain from source with MSVC (mequanes from-source build).
rem Tools: ca65 (assembler), ld65 (linker), da65 (disassembler), cl65 (driver),
rem        cc65 (C compiler), ar65 (librarian), sim65 (CPU simulator).
rem Mirrors src/Makefile: each tool = its own *.c + shared common objects.
setlocal enabledelayedexpansion
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1

set ROOT=C:\Users\shrap\mequanes\toolchain
set WRK=%ROOT%\wrk-msvc
set BIN=%ROOT%\bin-msvc
if not exist "%WRK%" mkdir "%WRK%"
if not exist "%BIN%" mkdir "%BIN%"

set CF=/c /O2 /W3 /nologo /D_CRT_SECURE_NO_WARNINGS /I "%ROOT%\src\common"
set DEFS=/DCA65_INC=\"%ROOT%\asminc\" /DCC65_INC=\"%ROOT%\include\" /DCL65_TGT=\"%ROOT%\target\" /DLD65_LIB=\"%ROOT%\lib\" /DLD65_OBJ=\"%ROOT%\lib\" /DLD65_CFG=\"%ROOT%\cfg\" /DBUILD_ID=\"mequanes-msvc\"

rem ---- shared common objects (static archive, as upstream common.a) ----
if not exist "%WRK%\common" mkdir "%WRK%\common"
set COMMON_OBJ=
for %%F in ("%ROOT%\src\common\*.c") do (
  cl %CF% %DEFS% /Fo"%WRK%\common\%%~nF.obj" "%%F" || goto :fail
  set COMMON_OBJ=!COMMON_OBJ! "%WRK%\common\%%~nF.obj"
)
lib /nologo /out:"%WRK%\common\common.lib" !COMMON_OBJ! || goto :fail

rem ---- per-tool objects + link ----
for %%T in (ca65 ld65 da65 cl65 cc65 ar65 sim65) do (
  if not exist "%WRK%\%%T" mkdir "%WRK%\%%T"
  set TOBJS=
  for %%F in ("%ROOT%\src\%%T\*.c") do (
    cl %CF% %DEFS% /Fo"%WRK%\%%T\%%~nF.obj" "%%F" || goto :fail
    set TOBJS=!TOBJS! "%WRK%\%%T\%%~nF.obj"
  )
  cl /O2 /nologo /Fe"%BIN%\%%T.exe" !TOBJS! "%WRK%\common\common.lib" || goto :fail
)

echo [cc65] all tools built OK into %BIN%
exit /b 0

:fail
echo [cc65] BUILD FAILED
exit /b 1