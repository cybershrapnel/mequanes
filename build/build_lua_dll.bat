@echo off
rem Build lua51.dll from the Lua 5.1.4 source in deps\lua-5.1.4.
rem FCEUX's Win32 driver checks for lua51.dll at runtime (CheckLua in
rem lua-engine.cpp) even though Lua is statically linked; the DLL satisfies
rem that check. Built from source, same as the static lua51.lib.
setlocal enabledelayedexpansion

set ROOT=C:\Users\shrap\mequanes
set LUA_SRC=%ROOT%\deps\lua-5.1.4\src
set LUA_OUT=%ROOT%\deps\lua-5.1.4\build-msvc

call "%ROOT%\build\msvc_x64.bat" >nul 2>&1
if errorlevel 1 (
  echo [lua-dll] vcvars64 failed
  exit /b 1
)

if not exist "%LUA_OUT%\obj-dll" mkdir "%LUA_OUT%\obj-dll"
pushd "%LUA_OUT%\obj-dll"

set CFLAGS=/c /O2 /W3 /nologo /DLUA_BUILD_AS_DLL /DLUA_LIB /I "%LUA_SRC%" /Fo

set OBJS=
for %%F in ("%LUA_SRC%\*.c") do (
  if /I not "%%~nF"=="lua" if /I not "%%~nF"=="luac" (
    cl !CFLAGS!%%~nF.obj "%%F" || (popd & echo [lua-dll] compile failed & exit /b 1)
    set OBJS=!OBJS! %%~nF.obj
  )
)

rem Keep the import library OUT of build-msvc\lua51.lib (that path holds the
rem STATIC lib FCEUX links against).
cl /LD /nologo /Fe:"%LUA_OUT%\lua51.dll" /link /IMPLIB:"%LUA_OUT%\obj-dll\lua51.import.lib" !OBJS! || (popd & echo [lua-dll] link failed & exit /b 1)
popd

if exist "%LUA_OUT%\lua51.dll" (
  echo [lua-dll] Built lua51.dll OK: %LUA_OUT%\lua51.dll
  exit /b 0
)
echo [lua-dll] lua51.dll missing after link
exit /b 1