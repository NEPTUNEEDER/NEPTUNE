@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0"
set "LARP_SHADER_REPLACE=%~dp0shader-replace"
set "LARP_PIPELINE_WAIT_MS=0"
set "LARP_DSTORAGE_STAGING_MB=64"
set "LARP_DSTORAGE_WORKERS=2"
set "LARP_KEPT_MIPS_MB=384"
echo NEPTUNE R458 external diagnostic package
echo Enter full path to your game_scarlett_master.exe
set /p "GAME_EXE=Game EXE: "
set "GAME_EXE=%GAME_EXE:"=%"
if not exist "%GAME_EXE%" (
  echo GAME_EXE_NOT_FOUND
  pause
  exit /b 2
)
for %%I in ("%GAME_EXE%") do set "LARP_GAME_DIR=%%~dpI"
echo Game: %GAME_EXE%
echo Shader: %LARP_SHADER_REPLACE%
"%~dp0NEPTUNE.exe" run --execute "%GAME_EXE%"
set "NEPTUNE_EXIT=%ERRORLEVEL%"
echo NEPTUNE_EXIT_CODE=%NEPTUNE_EXIT%
pause
exit /b %NEPTUNE_EXIT%