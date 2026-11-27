@echo off
setlocal
cd /d "%~dp0"
if exist "%~dp0play-8gb.ps1" (
    set "SCRIPT=%~dp0play-8gb.ps1"
) else (
    set "SCRIPT=%~dp0scripts\play-8gb.ps1"
)
if not exist "%~dp0game_scarlett_master.exe" (
    echo Put victory.exe, play-8gb.ps1, and Run-8GB-RTX.cmd next to game_scarlett_master.exe.
    pause
    exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Exe "%~dp0game_scarlett_master.exe" -VictoryExe "%~dp0victory.exe" -Dlss performance -FrameGen -FrameGenX 4 %*
