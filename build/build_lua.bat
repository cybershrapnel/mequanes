@echo off
rem Build Lua 5.1.5 as a static library (lua51.lib) with MSVC.
rem Excludes lua.c / luac.c (interactive interpreter + compiler programs).
setlocal enabledelayedexpansion
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
set LUA_SRC=C:\Users\shrap\mequanes\deps\lua-5.1.4\src
set LUA_OUT=C:\Users\shrap\mequanes\deps\lua-5.1.4\build-msvc
if not exist "%LUA_OUT%" mkdir "%LUA_OUT%"
pushd "%LUA_OUT%"

set CFLAGS=/c /O2 /W3 /nologo /I "%LUA_SRC%" /D "CRT_SECURE_NO_DEPRECATE"

set OBJS=
for %%f in ("%LUA_SRC%\*.c") do (
  set NAME=%%~nf
  if not "%%~nxf"=="lua.c" if not "%%~nxf"=="luac.c" (
    cl %CFLAGS% /Fo"%%~nxf.obj" "%%f" || goto :err
    set OBJS=!OBJS! %%~nxf.obj
  )
)

lib /nologo /out:lua51.lib %OBJS% || goto :err
echo [lua] Built lua51.lib OK
popd
exit /b 0

:err
echo [lua] BUILD FAILED
popd
exit /b 1