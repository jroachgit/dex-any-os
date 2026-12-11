@echo off
setlocal EnableExtensions DisableDelayedExpansion
title DeX on Windows - scrcpy launcher
color 0B

rem Edit these values to configure preset X.
set "CUSTOM_RESOLUTION=1920x1080"
set "CUSTOM_DPI=160"
set "CUSTOM_BITRATE=15M"

set "LAUNCHER_DIR=%~dp0"
set "CONFIG_DIR=%LOCALAPPDATA%\dex-any-os"
set "LEGACY_SETTINGS_FILE=%LOCALAPPDATA%\DeXonWindows\settings.txt"
set "PRESETS=123456789ACFGX"
set "MAIN_CHOICES=%PRESETS%SE"
set "DEFAULT_CHOICES=%PRESETS%B"
set "BASE_FLAGS=--mouse=uhid --keyboard=uhid -S --keep-active"
set "DEFAULT_PRESET=2"
set "MENU_TIMEOUT=3"
set "RETURNED_FROM_LAUNCH="
set "MOUSE_HOTKEY=ralt"
set "HOTKEY_OPTIONS=ralt lalt rctrl lctrl rsuper lsuper"
set "HOTKEY_NAME_ralt=Right Alt"
set "HOTKEY_NAME_lalt=Left Alt"
set "HOTKEY_NAME_rctrl=Right Ctrl"
set "HOTKEY_NAME_lctrl=Left Ctrl"
set "HOTKEY_NAME_rsuper=Right Windows"
set "HOTKEY_NAME_lsuper=Left Windows"
set "SCRCPY_EXE="

setlocal EnableDelayedExpansion
call :LOAD_SETTINGS

:MENU
cls
echo DeX on Windows
call :GET_HOTKEY_NAME
echo Tap !HOTKEY_NAME! to release the mouse. Click scrcpy to capture it again.
echo !HOTKEY_NAME! + F: Fullscreen   !HOTKEY_NAME! + S: Android app switcher
echo.
call :SHOW_PRESETS
echo   S. Settings
echo   E. Exit
echo.
set "ACTIVE_TIMEOUT=!MENU_TIMEOUT!"
if defined RETURNED_FROM_LAUNCH set "ACTIVE_TIMEOUT=0"
if "!ACTIVE_TIMEOUT!"=="0" (
    choice /C %MAIN_CHOICES% /N /M "Select a mode: "
) else (
    choice /C %MAIN_CHOICES% /N /T !ACTIVE_TIMEOUT! /D !DEFAULT_PRESET! /M "Select a mode (default !DEFAULT_PRESET! in !ACTIVE_TIMEOUT! seconds): "
)
set "SELECTION=!ERRORLEVEL!"
if !SELECTION! LSS 1 goto CHOICE_ERROR
set /a "PRESET_INDEX=SELECTION-1"
for %%I in (!PRESET_INDEX!) do set "MODE=!MAIN_CHOICES:~%%I,1!"
if not defined MODE goto CHOICE_ERROR
if "!MODE!"=="E" exit /b 0
if "!MODE!"=="S" goto SETTINGS

for %%I in (!PRESET_INDEX!) do set "DISPLAY_FLAGS=!DISPLAY_%%I!"
set "VIDEO_BITRATE=25M"
if "!MODE!"=="C" set "VIDEO_BITRATE=15M"
if "!MODE!"=="F" set "VIDEO_BITRATE=10M"
if "!MODE!"=="G" set "VIDEO_BITRATE=5M"
if "!MODE!"=="X" set "VIDEO_BITRATE=!CUSTOM_BITRATE!"

:LAUNCH
if not defined SCRCPY_EXE (
    call :FIND_OR_INSTALL_SCRCPY
    if errorlevel 1 goto AFTER_LAUNCH
)
"!SCRCPY_EXE!" !DISPLAY_FLAGS! %BASE_FLAGS% -b "!VIDEO_BITRATE!" --shortcut-mod=!MOUSE_HOTKEY!
if errorlevel 1 (
    echo.
    echo scrcpy stopped with exit code !ERRORLEVEL!.
    echo Unlock your phone and check the USB connection and debugging authorization.
)

:AFTER_LAUNCH
echo.
choice /C RME /N /M "[R] Retry same mode  [M] Main menu  [E] Exit: "
set "SELECTION=!ERRORLEVEL!"
if "!SELECTION!"=="3" exit /b 0
if "!SELECTION!"=="2" (
    set "RETURNED_FROM_LAUNCH=1"
    goto MENU
)
if "!SELECTION!"=="1" goto LAUNCH
goto CHOICE_ERROR

:SETTINGS
cls
echo Launcher settings
echo.
call :GET_HOTKEY_NAME
echo   D. Change default mode ^(current: !DEFAULT_PRESET!^)
echo   T. Change timeout ^(current: !MENU_TIMEOUT! seconds, 0 means wait^)
echo   K. Change mouse-release key ^(current: !HOTKEY_NAME!^)
echo   R. Restore defaults
echo   B. Back to main menu
echo.
choice /C DTKRB /N /M "Select a setting: "
set "SELECTION=!ERRORLEVEL!"
if "!SELECTION!"=="5" goto MENU
if "!SELECTION!"=="4" (
    call :SAVE_SETTINGS 2 3 ralt
    goto SETTINGS
)
if "!SELECTION!"=="3" goto SET_HOTKEY
if "!SELECTION!"=="2" goto SET_TIMEOUT
if "!SELECTION!"=="1" goto SET_DEFAULT
goto CHOICE_ERROR

:SET_DEFAULT
cls
echo Choose the preset to launch when the timer expires.
echo.
call :SHOW_PRESETS
echo   B. Back to settings
echo.
choice /C %DEFAULT_CHOICES% /N /M "Select the default: "
set "SELECTION=!ERRORLEVEL!"
if !SELECTION! LSS 1 goto CHOICE_ERROR
set /a "PRESET_INDEX=SELECTION-1"
for %%I in (!PRESET_INDEX!) do set "MODE=!DEFAULT_CHOICES:~%%I,1!"
if not defined MODE goto CHOICE_ERROR
if "!MODE!"=="B" goto SETTINGS
call :SAVE_SETTINGS !MODE! !MENU_TIMEOUT! !MOUSE_HOTKEY!
goto SETTINGS

:SET_TIMEOUT
set "NEW_TIMEOUT="
set /p "NEW_TIMEOUT=Seconds (0-999, 0 waits indefinitely, Enter cancels): "
if not defined NEW_TIMEOUT goto SETTINGS
call :VALIDATE_TIMEOUT
if errorlevel 1 (
    echo Enter a whole number from 0 to 999 without leading zeros.
    goto SET_TIMEOUT
)
call :SAVE_SETTINGS !DEFAULT_PRESET! !NEW_TIMEOUT! !MOUSE_HOTKEY!
goto SETTINGS

:SET_HOTKEY
cls
echo Choose the key to release the mouse and to use with scrcpy shortcuts.
echo.
set "HOTKEY_INDEX=0"
for %%K in (%HOTKEY_OPTIONS%) do (
    set /a HOTKEY_INDEX+=1
    echo   !HOTKEY_INDEX!. !HOTKEY_NAME_%%K!
)
echo   B. Back to settings
echo.
choice /C 123456B /N /M "Select the mouse-release key: "
set "SELECTION=!ERRORLEVEL!"
if "!SELECTION!"=="7" goto SETTINGS
if !SELECTION! LSS 1 goto CHOICE_ERROR
if !SELECTION! GTR 6 goto CHOICE_ERROR
for /f "tokens=%SELECTION%" %%K in ("%HOTKEY_OPTIONS%") do call :SAVE_SETTINGS !DEFAULT_PRESET! !MENU_TIMEOUT! %%K
goto SETTINGS

:GET_HOTKEY_NAME
for %%K in (!MOUSE_HOTKEY!) do set "HOTKEY_NAME=!HOTKEY_NAME_%%K!"
exit /b 0

:LOAD_SETTINGS
set "READ_SETTINGS_FILE=!CONFIG_DIR!\settings.txt"
if not exist "!READ_SETTINGS_FILE!" set "READ_SETTINGS_FILE=!LEGACY_SETTINGS_FILE!"
if not exist "!READ_SETTINGS_FILE!" exit /b 0
set "SAVED_PRESET="
set "NEW_TIMEOUT="
set "SAVED_HOTKEY="
<"!READ_SETTINGS_FILE!" (
    set /p "SAVED_PRESET="
    set /p "NEW_TIMEOUT="
    set /p "SAVED_HOTKEY="
)
for %%K in (1 2 3 4 5 6 7 8 9 A C F G X) do if /i "!SAVED_PRESET!"=="%%K" set "DEFAULT_PRESET=%%K"
for %%K in (%HOTKEY_OPTIONS%) do if /i "!SAVED_HOTKEY!"=="%%K" set "MOUSE_HOTKEY=%%K"
call :VALIDATE_TIMEOUT
if not errorlevel 1 set "MENU_TIMEOUT=!NEW_TIMEOUT!"
exit /b 0

:VALIDATE_TIMEOUT
if not defined NEW_TIMEOUT exit /b 1
if not "!NEW_TIMEOUT:~3!"=="" exit /b 1
if "!NEW_TIMEOUT:~0,1!"=="0" if not "!NEW_TIMEOUT!"=="0" exit /b 1
set "NON_DIGITS=!NEW_TIMEOUT!"
for %%D in (0 1 2 3 4 5 6 7 8 9) do if defined NON_DIGITS set "NON_DIGITS=!NON_DIGITS:%%D=!"
if defined NON_DIGITS exit /b 1
exit /b 0

:SAVE_SETTINGS
if not exist "!CONFIG_DIR!\." mkdir "!CONFIG_DIR!" 2>nul
set "TEMP_SETTINGS=!CONFIG_DIR!\settings-!RANDOM!-!RANDOM!.tmp"
>"!TEMP_SETTINGS!" (
    echo(%~1
    echo(%~2
    echo(%~3
) || goto SAVE_ERROR
move /y "!TEMP_SETTINGS!" "!CONFIG_DIR!\settings.txt" >nul
if errorlevel 1 goto SAVE_ERROR
set "DEFAULT_PRESET=%~1"
set "MENU_TIMEOUT=%~2"
set "MOUSE_HOTKEY=%~3"
exit /b 0

:SAVE_ERROR
if exist "!TEMP_SETTINGS!" del "!TEMP_SETTINGS!" 2>nul
echo Could not save settings to "!CONFIG_DIR!".
pause
exit /b 1

:SHOW_PRESETS
echo   1. DeX          1920x1080 / 200 DPI  - Full HD
echo   2. DeX          1920x1080 / 160 DPI  - Full HD, compact
echo   3. DeX          1920x1200 / 200 DPI  - 16:10
echo   4. DeX          1920x1200 / 160 DPI  - 16:10, compact
echo   5. No system UI 1920x1080 / 200 DPI  - Full HD
echo   6. No system UI 1920x1200 / 200 DPI  - 16:10
echo   7. Mirror phone screen
echo   8. DeX          2560x1440 / 240 DPI  - QHD ^(1440p^)
echo   9. DeX          3840x2160 / 320 DPI  - 4K UHD
echo   A. DeX          1440x1080 / 200 DPI  - 4:3 at 1080 pixels high
echo   C. DeX          1920x1080 / 160 DPI  - 15 Mbps video
echo   F. DeX          1920x1080 / 160 DPI  - 10 Mbps video
echo   G. DeX          1920x1080 / 160 DPI  - 5 Mbps video
echo   X. Custom DeX   !CUSTOM_RESOLUTION! / !CUSTOM_DPI! DPI  - !CUSTOM_BITRATE! video bitrate
set "DISPLAY_0=--new-display=1920x1080/200"
set "DISPLAY_1=--new-display=1920x1080/160"
set "DISPLAY_2=--new-display=1920x1200/200"
set "DISPLAY_3=--new-display=1920x1200/160"
set "DISPLAY_4=--new-display=1920x1080/200 --no-vd-system-decorations"
set "DISPLAY_5=--new-display=1920x1200/200 --no-vd-system-decorations"
set "DISPLAY_6="
set "DISPLAY_7=--new-display=2560x1440/240"
set "DISPLAY_8=--new-display=3840x2160/320"
set "DISPLAY_9=--new-display=1440x1080/200"
set "DISPLAY_10=!DISPLAY_1!"
set "DISPLAY_11=!DISPLAY_1!"
set "DISPLAY_12=!DISPLAY_1!"
set "DISPLAY_13=--new-display=!CUSTOM_RESOLUTION!/!CUSTOM_DPI!"
exit /b 0

:FIND_OR_INSTALL_SCRCPY
call :FIND_SCRCPY_ON_PATH
if defined SCRCPY_EXE goto CHECK_SCRCPY_UPDATE
for %%P in ("" "scrcpy\" "scrcpy\scrcpy\") do (
    if exist "!LAUNCHER_DIR!%%~Pscrcpy.exe" (
        set "SCRCPY_EXE=!LAUNCHER_DIR!%%~Pscrcpy.exe"
        exit /b 0
    )
)

rem An older console may have opened before WinGet updated the persistent PATH.
call :REFRESH_PATH
call :FIND_SCRCPY_ON_PATH
if defined SCRCPY_EXE goto CHECK_SCRCPY_UPDATE

where.exe /q "$PATH:winget.exe"
if errorlevel 1 (
    echo WinGet is unavailable. Install Microsoft App Installer or extract the
    echo official Windows scrcpy release beside this launcher as scrcpy\scrcpy.exe.
    echo https://github.com/Genymobile/scrcpy/releases
    exit /b 1
)

echo Installing scrcpy using WinGet...
winget.exe install --id Genymobile.scrcpy --exact --source winget --scope user
set "INSTALL_EXIT_CODE=!ERRORLEVEL!"

rem WinGet adds the portable package to PATH. Import those entries for this run.
call :REFRESH_PATH
call :FIND_SCRCPY_ON_PATH
if defined SCRCPY_EXE exit /b 0
echo WinGet returned !INSTALL_EXIT_CODE!, and scrcpy.exe could not be found on PATH.
echo If installation succeeded, reopen the launcher from a new terminal.
echo Manual setup: https://github.com/Genymobile/scrcpy/blob/master/doc/windows.md
exit /b 1

:CHECK_SCRCPY_UPDATE
rem A missing package, unavailable catalog, or missing WinGet must not block launch.
for /f "delims=" %%W in ('where.exe "$PATH:winget.exe" 2^>nul') do (
    "%%W" list --id Genymobile.scrcpy --exact --source winget --upgrade-available --disable-interactivity 2>nul | findstr.exe /i /l /c:" Genymobile.scrcpy " >nul
    if not errorlevel 1 echo A scrcpy update is available through WinGet.
    exit /b 0
)
exit /b 0

:FIND_SCRCPY_ON_PATH
for /f "delims=" %%P in ('where.exe "$PATH:scrcpy.exe" 2^>nul') do (
    set "SCRCPY_EXE=%%P"
    exit /b 0
)
exit /b 1

:REFRESH_PATH
for /f "delims=" %%P in ('powershell.exe -NoProfile -NonInteractive -Command "$machine = [Environment]::GetEnvironmentVariable('Path', 'Machine'); $user = [Environment]::GetEnvironmentVariable('Path', 'User'); ((($env:Path, $machine, $user -join ';') -split ';') | Where-Object { $_ } | Select-Object -Unique) -join ';'"') do set "PATH=%%P"
exit /b 0

:CHOICE_ERROR
echo Failed to read the menu selection.
pause
exit /b 1
