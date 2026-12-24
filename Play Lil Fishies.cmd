@echo off
setlocal
set "engine=%USERPROFILE%\Downloads\Godot_v4.7.1-stable_win64.exe"
if not exist "%engine%" set "engine=godot.exe"
if not exist "%engine%" (
    where /q godot.exe
    if errorlevel 1 goto missing
)
pushd "%~dp0"
if not exist ".godot\uid_cache.bin" (
    start "" /wait "%engine%" --headless --import --path .
    if errorlevel 1 goto missing
)
if /i "%~1"=="--check" (
    start "" /wait "%engine%" --path . --quit-after 45 -- --test
) else (
    start "" "%engine%" --path .
)
popd
exit /b 0
:missing
echo Open project.godot with Godot 4.7.1 and press F5 to play.
pause
exit /b 1
