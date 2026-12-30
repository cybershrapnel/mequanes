@echo off
rem Build FCEUX x64 Release with MSVC v143 (mequanes from-source build).
rem - Lua: our lua51.lib built from official 5.1.4 source (deps\lua-5.1.4)
rem - DirectX: dsound/dxguid/ddraw from Windows SDK; dinput = bundled x64 import lib
rem   (src\drivers\win\directx\x64\dinput.lib, DirectX SDK Aug 2007) -> imports
REM   DirectInputCreateEx from the OS dinput.dll (which really exports it; dinput8.dll does NOT)
rem - luaperks (IUP/winapi/socket/mime) disabled via FCEUX_LUA_EXTRAS guard
setlocal
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
cd /d C:\Users\shrap\mequanes\emulator\vc
msbuild vc14_fceux.vcxproj /p:Configuration=Release /p:Platform=x64 /p:PlatformToolset=v143 /m /v:m /nologo
echo [fceux] msbuild exit code: %ERRORLEVEL%
exit /b %ERRORLEVEL%