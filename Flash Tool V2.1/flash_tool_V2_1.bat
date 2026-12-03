@echo off
setlocal
title flash tool by Thomus Shelby
cd /d "%~dp0"

rem Started from the Windows Terminal "Flash Tool" background profile?
set "BGACTIVE="
if /i "%~1"=="--wtbg" set "BGACTIVE=1"

set "VERSION=2.1"

rem Exe name - keep it in this folder or in PATH
set "TOOL=antumbra.exe"

rem Files used by the tool
set "SELF=%~f0"
set "SETTINGS=%~dp0flash_tool_settings.ini"
set "SELFDIR=%~dp0"
set "LOGFOLDER=%~dp0flash_logs"
set "BACKDELAY=4"
set "OPSTART="
set "DBTMP=%TEMP%\flash_tool_pkgs_%RANDOM%.txt"
set "DBTMPU=%TEMP%\flash_tool_pkgsu_%RANDOM%.txt"

rem Layout lines
set "RULE==============================================================================="
set "RULE2=------------------------------------------------------------------------------"
set "SPACES=                                                                                "

rem Appearance defaults
set "FONTNAME=Consolas"
set "FONTSIZE=16"
set "THEME=1"
set "CUSTCOLOR=07"
set "CUSTACCENT=96"
set "BGIMG="
set "BGOPACITY=30"
set "ASKLOG=0"

rem ANSI escape character (Windows 10 / 11 only, used for accent colors)
set "ESC="
ver | findstr /r /c:"10\.0\." >nul && for /f "delims=" %%E in ('forfiles /m "%~nx0" /c "cmd /c echo 0x1B"') do set "ESC=%%E"

rem Saved appearance settings
if exist "%SETTINGS%" (
    for /f "usebackq tokens=1,* delims==" %%A in ("%SETTINGS%") do (
        if /i "%%A"=="FONTNAME" set "FONTNAME=%%B"
        if /i "%%A"=="FONTSIZE" set "FONTSIZE=%%B"
        if /i "%%A"=="THEME" set "THEME=%%B"
        if /i "%%A"=="CUSTCOLOR" set "CUSTCOLOR=%%B"
        if /i "%%A"=="CUSTACCENT" set "CUSTACCENT=%%B"
        if /i "%%A"=="BGIMG" set "BGIMG=%%B"
        if /i "%%A"=="BGOPACITY" set "BGOPACITY=%%B"
        if /i "%%A"=="LOGFOLDER" set "LOGFOLDER=%%B"
        if /i "%%A"=="ASKLOG" set "ASKLOG=%%B"
    )
    call :apply_font
)
call :apply_theme

:menu
call :status
call :boxr "MAIN MENU" "antumbra %S_T%  adb %S_A%  fastboot %S_F%" 38
echo.
call :say "  %AC%MEDIATEK / ANTUMBRA%RS%                   %AC%ANDROID / FASTBOOT%RS%"
call :say "  ------------------------------------  ------------------------------------"
call :say "  [%AC% 1%RS%]  Check partitions                [%AC% 8%RS%]  GSI Flash Utility"
call :say "  [%AC% 2%RS%]  Read all partitions (backup)    [%AC% 9%RS%]  Transsion Debloat"
call :say "  [%AC% 3%RS%]  Read partition (single)"
call :say "  [%AC% 4%RS%]  Write partition (single)        %AC%TOOLS%RS%"
call :say "  [%AC% 5%RS%]  Firmware upgrade                ------------------------------------"
call :say "  [%AC% 6%RS%]  Erase partition                 [%AC%10%RS%]  Logs / screenshots"
call :say "  [%AC% 7%RS%]  Reboot                          [%AC%11%RS%]  Appearance"
call :say "                                        [%AC% 0%RS%]  Exit"
echo.
echo %RULE%
set "CH="
set /p "CH=  Select option > "
if "%CH%"=="1" goto act_pgpt
if "%CH%"=="2" goto act_read
if "%CH%"=="3" goto act_read_one
if "%CH%"=="4" goto act_write_one
if "%CH%"=="5" goto act_scatter
if "%CH%"=="6" goto act_format
if "%CH%"=="7" goto act_reboot
if "%CH%"=="8" goto gsi_menu
if "%CH%"=="9" goto deb_menu
if "%CH%"=="10" goto log_menu
if "%CH%"=="11" goto appearance
if "%CH%"=="0" goto do_exit
goto menu

rem ---------------- commands ----------------

:act_pgpt
call :need_tool || goto menu
call :reset
call :box "CHECK PARTITIONS"
call :say "    1. DA folder -> DA_BR.bin"
call :say "    2. Auth folder -> Sv6.auth  (optional)"
echo %RULE2%
call :pick DA "[1/2] Select DA folder -> DA_BR.bin" "*.bin" || goto pick_fail
call :pick_auth "[2/2]"
echo.
call :tstart "Check partitions"
%TOOL% pgpt -d "%DA%" %AUTHARG%
call :logres "Check partitions"
goto done

:act_read
call :need_tool || goto menu
call :reset
call :box "READ ALL PARTITIONS"
call :say "    1. Backup folder (where to save)"
call :say "    2. DA folder -> DA_BR.bin"
call :say "    3. Auth folder -> Sv6.auth  (optional)"
echo %RULE2%
call :pick BACKUP "[1/3] Select backup folder (save location)" folder || goto pick_fail
call :pick DA "[2/3] Select DA folder -> DA_BR.bin" "*.bin" || goto pick_fail
call :pick_auth "[3/3]"
echo.
call :tstart "Read all partitions"
%TOOL% read-all --skip userdata "%BACKUP%" -d "%DA%" %AUTHARG%
call :logres "Read all partitions (backup to %BACKUP%)"
goto done

:act_read_one
call :need_tool || goto menu
call :reset
call :box "READ PARTITION"
call :say "    1. Partition name (you type it)"
call :say "    2. Backup folder (where to save)"
call :say "    3. DA folder -> DA_BR.bin"
call :say "    4. Auth folder -> Sv6.auth  (optional)"
echo %RULE2%
set /p "PART=  [1/4] Type partition name to read (blank = cancel): "
if not defined PART goto menu
call :pick BACKUP "[2/4] Select backup folder (save location)" folder || goto pick_fail
call :pick DA "[3/4] Select DA folder -> DA_BR.bin" "*.bin" || goto pick_fail
call :pick_auth "[4/4]"
echo.
echo   READ partition: "%PART%"
echo   Save as: "%BACKUP%\%PART%.bin"
echo.
call :tstart "Read partition %PART%"
%TOOL% read "%PART%" "%BACKUP%\%PART%.bin" -d "%DA%" %AUTHARG%
call :logres "Read partition %PART%"
goto done

:act_write_one
call :need_tool || goto menu
call :reset
call :box "WRITE PARTITION"
call :say "    1. Partition name (you type it)"
call :say "    2. Image file to write (.img or .bin)"
call :say "    3. DA folder -> DA_BR.bin"
call :say "    4. Auth folder -> Sv6.auth  (optional)"
echo %RULE2%
set /p "PART=  [1/4] Type partition name to write (blank = cancel): "
if not defined PART goto menu
call :pick IMG "[2/4] Select image file to write" "*.img;*.bin" || goto pick_fail
call :pick DA "[3/4] Select DA folder -> DA_BR.bin" "*.bin" || goto pick_fail
call :pick_auth "[4/4]"
echo.
echo   WRITE file: "%IMG%"
echo   TO partition: "%PART%"
call :confirm || goto menu
echo.
call :tstart "Write partition %PART%"
%TOOL% write "%PART%" "%IMG%" -d "%DA%" %AUTHARG%
call :logres "Write partition %PART%"
goto done

:act_scatter
call :need_tool || goto menu
call :reset
call :box "FIRMWARE UPGRADE"
call :say "    1. Scatter folder -> xml"
call :say "    2. Preloader folder -> bin"
call :say "    3. DA folder -> DA_BR.bin"
call :say "    4. Auth folder -> Sv6.auth  (optional)"
echo %RULE2%
call :pick SCATTER "[1/4] Select scatter folder -> xml" "*.xml" || goto pick_fail
call :pick PRELOADER "[2/4] Select preloader folder -> bin" "*.bin" || goto pick_fail
call :pick DA "[3/4] Select DA folder -> DA_BR.bin" "*.bin" || goto pick_fail
call :pick_auth "[4/4]"
echo.
echo   This will FLASH the device.
call :confirm || goto menu
echo.
call :tstart "Firmware upgrade"
%TOOL% scatter "%SCATTER%" -d "%DA%" %AUTHARG% -p "%PRELOADER%"
call :logres "Firmware upgrade"
goto done

:act_format
call :need_tool || goto menu
call :reset
call :box "ERASE PARTITION"
call :say "    1. DA folder -> DA_BR.bin"
call :say "    2. Auth folder -> Sv6.auth  (optional)"
call :say "    3. Partition name (you type it)"
echo %RULE2%
call :pick DA "[1/3] Select DA folder -> DA_BR.bin" "*.bin" || goto pick_fail
call :pick_auth "[2/3]"
echo.
set "PART="
set /p "PART=  [3/3] Type partition name to erase (blank = cancel): "
if not defined PART goto menu
echo.
echo   ERASE partition: "%PART%"
call :confirm || goto menu
echo.
call :tstart "Erase partition %PART%"
%TOOL% format "%PART%" -d "%DA%" %AUTHARG%
call :logres "Erase partition %PART%"
goto done

:act_reboot
call :need_tool || goto menu
call :reset
call :box "REBOOT"
call :say "    1. DA folder -> DA_BR.bin"
call :say "    2. Auth folder -> Sv6.auth  (optional)"
echo %RULE2%
call :pick DA "[1/2] Select DA folder -> DA_BR.bin" "*.bin" || goto pick_fail
call :pick_auth "[2/2]"
echo.
call :tstart "Reboot"
%TOOL% reboot -d "%DA%" %AUTHARG%
call :logres "Reboot"
goto done

:pick_fail
echo.
echo   A required file was not selected - nothing was run.
set "KEEP=1"
goto menu

:done
call :finish
goto menu

rem ---------------- GSI flash (fastboot) ----------------

:gsi_menu
call :status
call :boxr "GSI FLASH UTILITY" "adb %S_A%  fastboot %S_F%" 23
echo.
call :say "  [%AC% 1%RS%]  Device detection  (ADB / Fastboot)"
call :say "  [%AC% 2%RS%]  Reboot to bootloader"
call :say "  [%AC% 3%RS%]  GSI installation"
call :say "  [%AC% 4%RS%]  Bootloader unlock / relock"
call :say "  [%AC% 5%RS%]  Root image installation  (boot)"
call :say "  [%AC% 6%RS%]  Disable verity / verification  (vbmeta)"
call :say "  [%AC% 7%RS%]  Automated root deployment"
call :say "  [%AC% 8%RS%]  Active slot selection  (A / B)"
call :say "  [%AC% 0%RS%]  Return to main menu"
echo.
echo %RULE%
set "GC="
set /p "GC=  Select option > "
if "%GC%"=="1" goto gsi_check
if "%GC%"=="2" goto gsi_reboot_bl
if "%GC%"=="3" goto gsi_flash
if "%GC%"=="4" goto gsi_unlock
if "%GC%"=="5" goto gsi_root
if "%GC%"=="6" goto gsi_orange
if "%GC%"=="7" goto gsi_autoroot
if "%GC%"=="8" goto gsi_slot
if "%GC%"=="0" goto menu
goto gsi_menu

:gsi_check
call :box "DEVICE DETECTION"
call :need_fb || goto gsi_done
call :tstart "Device detection"
set "FBTXT=no"
call :say "  > fastboot devices"
for /f "delims=" %%L in ('fastboot devices 2^>nul') do (
    echo   %%L
    set "FBTXT=yes"
)
if "%FBTXT%"=="yes" (echo   -^> Fastboot device DETECTED) else (echo   -^> No fastboot device detected)
echo.
set "ADBTXT=skipped"
where adb >nul 2>&1
if errorlevel 1 (
    echo   adb not found - adb check skipped.
    goto gsi_check_log
)
set "ADBTXT=no"
call :say "  > adb devices"
for /f "delims=" %%L in ('adb devices 2^>nul ^| findstr /v /b /c:"List" /c:"*"') do (
    echo   %%L
    set "ADBTXT=yes"
)
if "%ADBTXT%"=="yes" (echo   -^> ADB device DETECTED) else (echo   -^> No adb device detected)
:gsi_check_log
call :opnote "fastboot detected: %FBTXT% / adb detected: %ADBTXT%"
goto gsi_done

:gsi_reboot_bl
call :box "REBOOT TO BOOTLOADER"
call :need_fb || goto gsi_done
call :tstart "Reboot to bootloader"
call :go_bootloader
if errorlevel 2 (set "OPSTART=" & goto gsi_menu)
call :logres "Reboot to bootloader - %BMNAME% method"
goto gsi_done

:gsi_flash
call :reset
set "EMPTYIMG="
call :box "GSI INSTALLATION"
call :need_fb || goto gsi_done
echo     1. vbmeta.img
echo     2. empty_partition.img
echo     3. GSI system image (.img)
echo %RULE2%
call :pick VBMETA "[1/3] Select vbmeta.img" "*.img" || goto gsi_pick_fail
call :pick EMPTYIMG "[2/3] Select empty_partition.img" "*.img" || goto gsi_pick_fail
call :pick GSIIMG "[3/3] Select GSI system image" "*.img" || goto gsi_pick_fail
echo.
echo   vbmeta : "%VBMETA%"
echo   empty  : "%EMPTYIMG%"
echo   system : "%GSIIMG%"
echo.
call :say "  %YL%WARNING: this erases and replaces system, product and system_ext.%RS%"
call :say "  %YL%A factory reset is required afterwards - ALL USER DATA will be lost.%RS%"
call :confirm || goto gsi_menu
echo.
call :tstart "GSI installation"
call :wait_fb 1
if not errorlevel 1 goto gf_inbl
set "STEP=adb devices"
call :say "  [1/11] ADB device detection"
call :adb_allow
if errorlevel 1 goto gsi_fail
set "STEP=adb reboot bootloader"
call :say "  [2/11] adb reboot bootloader"
adb reboot bootloader
if errorlevel 1 goto gsi_fail
timeout /t 4 /nobreak >nul
call :wait_fb 30
if errorlevel 1 goto gsi_fail
timeout /t 3 /nobreak >nul
goto gf_vbmeta
:gf_inbl
call :say "  Fastboot device already detected - steps 1 and 2 skipped."
:gf_vbmeta
set "STEP=flash vbmeta"
call :say "  [3/11] fastboot flash --disable-verity --disable-verification vbmeta"
fastboot flash --disable-verity --disable-verification vbmeta "%VBMETA%"
if errorlevel 1 goto gsi_fail
set "STEP=reboot fastboot"
call :say "  [4/11] fastboot reboot fastboot"
fastboot reboot fastboot
if errorlevel 1 goto gsi_fail
timeout /t 5 /nobreak >nul
call :wait_fb 30
if errorlevel 1 goto gsi_fail
set "STEP=erase system"
call :say "  [5/11] fastboot erase system"
fastboot erase system
if errorlevel 1 goto gsi_fail
set "STEP=flash product"
call :say "  [6/11] fastboot flash product (empty_partition.img)"
fastboot flash product "%EMPTYIMG%"
if errorlevel 1 goto gsi_fail
set "STEP=flash system_ext"
call :say "  [7/11] fastboot flash system_ext (empty_partition.img)"
fastboot flash system_ext "%EMPTYIMG%"
if errorlevel 1 goto gsi_fail
set "STEP=flash system"
call :say "  [8/11] fastboot flash system (GSI image)"
fastboot flash system "%GSIIMG%"
if errorlevel 1 goto gsi_fail
set "STEP=reboot recovery"
call :say "  [9/11] fastboot reboot recovery"
fastboot reboot recovery
if errorlevel 1 goto gsi_fail
call :logres "GSI flashed - finish on the phone in recovery: wipe data / factory reset, then reboot system"
echo.
echo %RULE2%
call :say "  %GR%Flashing finished - the phone is booting into recovery.%RS%"
call :say "  Complete the last two steps on the phone:"
call :say "    [10/11]  Wipe data / factory reset"
call :say "    [11/11]  Reboot system now"
echo %RULE2%
goto gsi_done

:gsi_fail
call :logres "GSI installation FAILED at step: %STEP%"
echo.
call :say "  %RD%Step failed: %STEP% - stopped, remaining steps were NOT run.%RS%"
goto gsi_done

:gsi_unlock
call :box "BOOTLOADER UNLOCK / RELOCK"
call :need_fb || goto gsi_done
echo   1. Unlock bootloader
echo   2. Relock bootloader
echo   0. Back
echo %RULE2%
set "UC="
set /p "UC=  Select option > "
if "%UC%"=="1" goto gsi_do_unlock
if "%UC%"=="2" goto gsi_do_relock
goto gsi_menu

:gsi_do_unlock
echo.
call :say "  %YL%WARNING: unlocking wipes ALL user data.%RS%"
echo   Confirm on the device screen if it asks.
call :confirm || goto gsi_menu
echo.
call :tstart "Bootloader unlock"
call :say "  > fastboot flashing unlock"
fastboot flashing unlock
call :logres "Bootloader unlock"
goto gsi_done

:gsi_do_relock
echo.
call :say "  %YL%WARNING: relocking wipes ALL user data.%RS%"
echo   Only relock with stock, unmodified firmware - a GSI, root or custom
echo   image on the device can leave it unable to boot.
call :confirm || goto gsi_menu
echo.
call :tstart "Bootloader relock"
call :say "  > fastboot flashing relock"
fastboot flashing relock
call :logres "Bootloader relock"
goto gsi_done

:gsi_root
call :reset
call :box "ROOT IMAGE INSTALLATION"
call :need_fb || goto gsi_done
echo     1. Root / boot image (.img)
echo %RULE2%
call :pick ROOTIMG "[1/1] Select root (boot) img" "*.img" || goto gsi_pick_fail
echo.
echo   FLASH boot from: "%ROOTIMG%"
call :confirm || goto gsi_menu
echo.
call :tstart "Root image installation"
call :say "  > fastboot flash boot"
fastboot flash boot "%ROOTIMG%"
call :logres "Root image installation (boot: %ROOTIMG%)"
goto gsi_done

:gsi_orange
call :reset
call :box "DISABLE VERITY / VERIFICATION"
call :need_fb || goto gsi_done
echo     1. vbmeta.img
echo %RULE2%
call :pick VBMETA "[1/1] Select vbmeta.img" "*.img" || goto gsi_pick_fail
echo.
echo   FLASH vbmeta from: "%VBMETA%"
call :confirm || goto gsi_menu
echo.
call :tstart "Disable verity and verification"
set "STEP=reboot fastboot"
call :say "  [1/2] fastboot reboot fastboot"
fastboot reboot fastboot
if errorlevel 1 goto gsi_orange_fail
set "STEP=flash vbmeta"
call :say "  [2/2] fastboot --disable-verity --disable-verification flash vbmeta"
fastboot --disable-verity --disable-verification flash vbmeta "%VBMETA%"
if errorlevel 1 goto gsi_orange_fail
call :logres "Disable verity and verification (vbmeta: %VBMETA%)"
goto gsi_done

:gsi_orange_fail
call :logres "Disable verity and verification FAILED at step: %STEP%"
echo.
call :say "  %RD%Step failed: %STEP% - stopped, remaining steps were NOT run.%RS%"
goto gsi_done

rem ---------------- auto root ----------------

:gsi_autoroot
call :reset
call :box "AUTOMATED ROOT DEPLOYMENT"
call :need_fb || goto gsi_done
echo   Before starting, make sure:
echo     - the bootloader is UNLOCKED
echo     - you have the PATCHED root (boot) img and the STOCK vbmeta img
echo.
echo   Is the bootloader unlocked - are you sure?
echo   Type YES to continue, or NO if it is not unlocked yet.
set "UL="
set /p "UL=  Answer > "
if /i "%UL%"=="YES" goto ar_files
if /i "%UL%"=="NO" goto ar_notunlocked
goto gsi_menu

:ar_notunlocked
echo.
echo   Bootloader is not unlocked - opening the Unlock / Relock bootloader option...
timeout /t 3 /nobreak >nul
goto gsi_unlock

:ar_files
echo.
call :pick ROOTIMG "[1/2] Select PATCHED root (boot) img" "*.img" || goto gsi_pick_fail
call :pick VBMETA "[2/2] Select STOCK vbmeta img" "*.img" || goto gsi_pick_fail
echo.
echo   patched root : "%ROOTIMG%"
echo   stock vbmeta : "%VBMETA%"
echo.
echo   Starting the automatic process - do not unplug the device.
echo %RULE2%
call :tstart "Automated root deployment"
set "STEP=reboot to bootloader"
call :say "  [1/4] Reboot to bootloader"
call :go_bootloader
if errorlevel 2 (set "OPSTART=" & goto gsi_menu)
if errorlevel 1 goto ar_bl_fail
echo.
set "STEP=flash boot"
call :say "  [2/4] fastboot flash boot"
fastboot flash boot "%ROOTIMG%"
if errorlevel 1 goto ar_fail
set "STEP=disable vbmeta"
call :say "  [3/4] fastboot --disable-verity --disable-verification flash vbmeta"
fastboot --disable-verity --disable-verification flash vbmeta "%VBMETA%"
if errorlevel 1 goto ar_fail
set "STEP=reboot"
call :say "  [4/4] fastboot reboot"
fastboot reboot
call :logres "Automated root deployment - %BMNAME% method (boot: %ROOTIMG% / vbmeta: %VBMETA%)"
echo.
call :say "  %GR%Root deployment finished - the device is rebooting.%RS%"
goto ar_savelog

:ar_bl_fail
call :opnote "Could not reach the bootloader - %BMNAME% method" 1
echo.
call :say "  %RD%Could not reach the bootloader - process stopped.%RS%"
goto ar_savelog

:ar_fail
call :logres "Automated root deployment FAILED at step: %STEP%"
echo.
call :say "  %RD%Step failed: %STEP% - process stopped.%RS%"

:ar_savelog
goto gsi_done

rem ---------------- set active slot ----------------

:gsi_slot
call :box "ACTIVE SLOT SELECTION  (A / B)"
call :need_fb || goto gsi_done
call :say "  > fastboot devices"
fastboot devices
call :wait_fb 1
if not errorlevel 1 goto slot_ready
echo.
echo   No fastboot device detected.
where adb >nul 2>&1
if errorlevel 1 goto slot_nodev
call :say "  > adb devices"
adb devices
call :adb_state
if not defined ADBSTATE goto slot_nodev
echo.
echo   adb device found - state: %ADBSTATE%
set "RB="
set /p "RB=  Type Y to reboot it to the bootloader now, or Enter to cancel: "
if /i not "%RB%"=="Y" goto gsi_done
call :say "  > adb reboot bootloader"
adb reboot bootloader
timeout /t 4 /nobreak >nul
call :wait_fb 20 || goto slot_nodev

:slot_ready
echo.
echo   Fastboot device detected.
echo.
echo   Which slot should be ACTIVE?  Are you sure?
set "SL="
set /p "SL=  Type a or b, then press Enter (Enter only = cancel): "
if /i "%SL%"=="a" goto slot_set_a
if /i "%SL%"=="b" goto slot_set_b
echo   No valid slot entered - cancelled.
goto gsi_done

:slot_set_a
set "SL=a"
goto slot_set
:slot_set_b
set "SL=b"

:slot_set
echo.
call :tstart "Active slot selection %SL%"
call :say "  > fastboot --set-active=%SL%"
fastboot --set-active=%SL%
call :logres "Active slot selection %SL%"

:slot_after
echo.
echo   Type C then Enter to check the active slot,
echo   or just press Enter to reboot the device.
set "CK="
set /p "CK=  Choice > "
if /i "%CK%"=="C" goto slot_check
if not defined CK goto slot_reboot
goto slot_after

:slot_check
call :say "  > fastboot getvar current-slot"
fastboot getvar current-slot
goto slot_after

:slot_reboot
call :say "  > fastboot reboot"
fastboot reboot
goto gsi_done

:slot_nodev
echo.
echo   No device found. Connect the device in fastboot mode and try again.
goto gsi_done

:gsi_pick_fail
echo.
echo   A required file was not selected - nothing was run.
set "KEEP=1"
goto gsi_menu

:gsi_done
call :finish
goto gsi_menu

rem ---------------- Transsion debloat (ADB) ----------------

:deb_menu
call :box "TRANSSION DEBLOAT  (ADB method)"
call :say "  %YL%Please enable Developer options in your settings + enable USB debugging.%RS%"
echo.
echo   Press any key when this is done...
pause >nul
call :adb_allow
if errorlevel 1 goto deb_fail

:deb_main
call :status
call :boxr "TRANSSION DEBLOAT" "adb %S_A%" 8
call :deb_scan
if errorlevel 1 goto deb_fail
set "DB_P1=   %DB_STOTAL%"
set "DB_P2=   %DB_SINST%"
set "DB_P3=   %DB_TOTAL%"
set "DB_P4=   %DB_INST%"
echo.
call :say "  Safe list       :  %DB_P1:~-3% packages     installed on this phone :  %GR%%DB_P2:~-3%%RS%"
call :say "  All-in-one list :  %DB_P3:~-3% packages     installed on this phone :  %GR%%DB_P4:~-3%%RS%"
echo.
call :say "  [%AC% 1%RS%]  Safe remove          one click - skips apps that can affect features"
call :say "  [%AC% 2%RS%]  All-in-one remove    one click - removes every app in the list"
call :say "  [%AC% 3%RS%]  Restore              bring all listed apps back"
call :say "  [%AC% 0%RS%]  Return to main menu"
echo.
echo %RULE%
set "DM="
set /p "DM=  Select option > "
if "%DM%"=="1" goto deb_safe
if "%DM%"=="2" goto deb_all
if "%DM%"=="3" goto deb_restore
if "%DM%"=="0" goto menu
goto deb_main

:deb_fail
echo.
set "KEEP=1"
goto menu

:deb_safe
call :box "SAFE REMOVE"
call :say "  Removes the %DB_STOTAL% apps in the safe list for the current user:"
echo   ads, promos, app stores, assistants, wallpapers and Google / Facebook extras.
echo   App data is kept - Restore brings the apps back.
call :confirm || goto deb_main
set "DB_MODE=SAFE"
set "DB_RT=%DB_STOTAL%"
set "DB_OPN=Transsion safe remove"
goto deb_run

:deb_all
call :box "ALL-IN-ONE REMOVE"
call :say "  Removes all %DB_TOTAL% apps in the list for the current user."
call :say "  %YL%This includes extended apps that some features depend on:%RS%"
echo   keyboard, file manager, browser, Phone Master / Manager, cloud, weather,
echo   Google app and Photos. Keep a replacement for the ones you still need.
echo   App data is kept - Restore brings the apps back.
call :confirm || goto deb_main
set "DB_MODE=ALL"
set "DB_RT=%DB_TOTAL%"
set "DB_OPN=Transsion all-in-one remove"
goto deb_run

:deb_run
echo.
call :tstart "%DB_OPN%"
set "DB_ACT=REMOVE"
set "DB_OK=0"
set "DB_SKIP=0"
set "DB_FAIL=0"
set "DB_N=0"
set "DB_CAT="
set "DB_CATSHOWN="
set "DB_RTP=   %DB_RT%"
set "DB_RTP=%DB_RTP:~-3%"
for /f "tokens=1,2 delims=:" %%A in ('findstr /b /c:"::CAT::" /c:"::SAFE::" /c:"::AIO::" "%SELF%"') do call :deb_item "%%A" "%%B"
echo.
echo %RULE2%
call :say "  %GR%Removed%RS% : %DB_OK%     Skipped : %DB_SKIP%     Failed : %DB_FAIL%     of %DB_RT%"
call :opnote "%DB_OPN%: removed %DB_OK% / skipped %DB_SKIP% / failed %DB_FAIL% of %DB_RT%"
call :finish
goto deb_main

:deb_restore
call :box "RESTORE"
call :say "  Brings back every listed app that was removed for the current user."
echo   Apps that are already installed or not on this phone are skipped.
call :confirm || goto deb_main
echo.
call :tstart "Transsion restore"
set "DB_MODE=ALL"
set "DB_ACT=RESTORE"
set "DB_RT=%DB_TOTAL%"
set "DB_OK=0"
set "DB_SKIP=0"
set "DB_FAIL=0"
set "DB_N=0"
set "DB_CAT="
set "DB_CATSHOWN="
set "DB_RTP=   %DB_RT%"
set "DB_RTP=%DB_RTP:~-3%"
for /f "tokens=1,2 delims=:" %%A in ('findstr /b /c:"::CAT::" /c:"::SAFE::" /c:"::AIO::" "%SELF%"') do call :deb_item "%%A" "%%B"
echo.
echo %RULE2%
call :say "  %GR%Restored%RS% : %DB_OK%     Skipped : %DB_SKIP%     Failed : %DB_FAIL%     of %DB_RT%"
call :opnote "Restored %DB_OK% / skipped %DB_SKIP% / failed %DB_FAIL% of %DB_RT%"
call :finish
goto deb_main

:deb_scan
rem reads the app lists from the phone and counts the listed packages that are installed right now
set "DB_TOTAL=0"
set "DB_INST=0"
set "DB_STOTAL=0"
set "DB_SINST=0"
adb exec-out pm list packages > "%DBTMP%" 2>nul
for %%F in ("%DBTMP%") do if %%~zF LSS 10 adb shell pm list packages > "%DBTMP%" 2>nul
for %%F in ("%DBTMP%") do if %%~zF LSS 10 (
    echo   Could not read the app list from the phone.
    exit /b 1
)
adb exec-out pm list packages -u > "%DBTMPU%" 2>nul
for %%F in ("%DBTMPU%") do if %%~zF LSS 10 adb shell pm list packages -u > "%DBTMPU%" 2>nul
for /f "tokens=1,2 delims=:" %%A in ('findstr /b /c:"::SAFE::" /c:"::AIO::" "%SELF%"') do call :deb_scan_one "%%A" "%%B"
exit /b 0

:deb_scan_one
rem args: tag (SAFE or AIO), package name
set /a DB_TOTAL+=1
if "%~1"=="SAFE" set /a DB_STOTAL+=1
call :deb_has "%~2"
if defined DB_INSTD set /a DB_INST+=1
if defined DB_INSTD if "%~1"=="SAFE" set /a DB_SINST+=1
exit /b 0

:deb_has
rem arg: package name - sets DB_INSTD if it is installed now, DB_KNOWN if the phone knows it at all (also removed ones)
set "DB_INSTD="
set "DB_KNOWN="
set "PE=%~1"
set "PE=%PE:.=\.%"
findstr /r /c:"^package:%PE%$" /c:"^package:%PE%[^A-Za-z0-9._]" "%DBTMP%" >nul 2>&1 && set "DB_INSTD=1"
findstr /r /c:"^package:%PE%$" /c:"^package:%PE%[^A-Za-z0-9._]" "%DBTMPU%" >nul 2>&1 && set "DB_KNOWN=1"
exit /b 0

:deb_item
rem args: tag (CAT, SAFE or AIO), then the category title or the package name
if "%~1"=="CAT" goto deb_item_cat
if "%~1"=="AIO" if /i not "%DB_MODE%"=="ALL" exit /b 0
if defined DB_CATSHOWN goto deb_item_run
set "DB_CATSHOWN=1"
echo.
call :say "  %AC%%DB_CAT%%RS%"
:deb_item_run
call :deb_has "%~2"
if /i "%DB_ACT%"=="RESTORE" goto deb_item_restore
if defined DB_INSTD (call :deb_one "%~2") else (call :deb_skip "%~2" "already removed or not on this phone")
exit /b 0
:deb_item_restore
if defined DB_INSTD (call :deb_skip "%~2" "already installed") else if defined DB_KNOWN (call :res_one "%~2") else (call :deb_skip "%~2" "not on this phone")
exit /b 0
:deb_item_cat
set "DB_CAT=%~2"
set "DB_CATSHOWN="
exit /b 0

:deb_skip
rem args: package name, reason - counts it as skipped
set /a DB_N+=1
set /a DB_SKIP+=1
set "DB_NP=   %DB_N%"
call :say "  [%DB_NP:~-3%/%DB_RTP%] %YL%SKIPPED%RS%   %~1 - %~2"
exit /b 0

:deb_one
rem arg: package name - removes it for user 0 and keeps its data
set /a DB_N+=1
set "DB_NP=   %DB_N%"
set "RES="
for /f "delims=" %%R in ('adb shell pm uninstall -k --user 0 %~1 2^>^&1') do set "RES=%%R"
if not defined RES goto deb_one_fail
if not "%RES:Success=%"=="%RES%" goto deb_one_ok
if not "%RES:not installed=%"=="%RES%" goto deb_one_skip
:deb_one_fail
set /a DB_FAIL+=1
call :say "  [%DB_NP:~-3%/%DB_RTP%] %RD%FAILED%RS%    %~1  %RES%"
exit /b 0
:deb_one_ok
set /a DB_OK+=1
call :say "  [%DB_NP:~-3%/%DB_RTP%] %GR%REMOVED%RS%   %~1"
exit /b 0
:deb_one_skip
set /a DB_SKIP+=1
call :say "  [%DB_NP:~-3%/%DB_RTP%] %YL%SKIPPED%RS%   %~1 - already removed or not on this phone"
exit /b 0

:res_one
rem arg: package name - brings it back for user 0
set /a DB_N+=1
set "DB_NP=   %DB_N%"
set "RES="
for /f "delims=" %%R in ('adb shell cmd package install-existing --user 0 %~1 2^>^&1') do set "RES=%%R"
if not defined RES goto res_one_fail
if not "%RES:installed for user=%"=="%RES%" goto res_one_ok
:res_one_fail
set /a DB_FAIL+=1
call :say "  [%DB_NP:~-3%/%DB_RTP%] %RD%FAILED%RS%    %~1  %RES%"
exit /b 0
:res_one_ok
set /a DB_OK+=1
call :say "  [%DB_NP:~-3%/%DB_RTP%] %GR%RESTORED%RS%  %~1"
exit /b 0

rem ---------------- logs / screenshots ----------------

:log_menu
call :box "LOGS / SCREENSHOTS"
echo   After every operation the tool saves, automatically:
echo     - screenshot 1: the screen when the operation is done
echo     - screenshot 2: the flashing time summary
echo     - the entire screen as a text log
echo.
call :say "  Folder : %AC%%LOGFOLDER%%RS%"
if "%ASKLOG%"=="1" (call :say "  Ask folder after every operation : %GR%ON%RS%") else (call :say "  Ask folder after every operation : OFF")
echo %RULE2%
call :say "  [%AC% 1%RS%]  Change folder"
call :say "  [%AC% 2%RS%]  Open folder"
call :say "  [%AC% 3%RS%]  Reset to the default folder"
call :say "  [%AC% 4%RS%]  Ask which folder every time  (ON / OFF)"
call :say "  [%AC% 5%RS%]  Open last full screen log"
call :say "  [%AC% 0%RS%]  Return to main menu"
echo %RULE%
set "LM="
set /p "LM=  Select option > "
if "%LM%"=="1" goto log_change
if "%LM%"=="2" goto log_open
if "%LM%"=="3" goto log_reset
if "%LM%"=="4" goto log_ask
if "%LM%"=="5" goto log_last
if "%LM%"=="0" goto menu
goto log_menu

:log_change
call :pick LOGSEL "Select folder for logs and screenshots" folder || goto log_menu
set "LOGFOLDER=%LOGSEL%"
call :save_settings
goto log_menu

:log_open
if not exist "%LOGFOLDER%" md "%LOGFOLDER%" >nul 2>&1
start "" explorer "%LOGFOLDER%"
goto log_menu

:log_ask
if "%ASKLOG%"=="1" (set "ASKLOG=0") else (set "ASKLOG=1")
call :save_settings
goto log_menu

:log_last
call :open_lastlog
goto log_menu

:log_reset
set "LOGFOLDER=%SELFDIR%flash_logs"
call :save_settings
goto log_menu

:do_exit
del "%DBTMP%" >nul 2>&1
del "%DBTMPU%" >nul 2>&1
exit /b 0

rem ---------------- appearance (theme / font / background) ----------------

:appearance
call :theme_load
call :box "APPEARANCE"
set "BGNAME=none"
if defined BGIMG for %%F in ("%BGIMG%") do set "BGNAME=%%~nxF"
call :say "  [%AC% 1%RS%]  Theme                    current: %THEMENAME%"
call :say "  [%AC% 2%RS%]  Font                     current: %FONTNAME% / %FONTSIZE%"
call :say "  [%AC% 3%RS%]  Background image         current: %BGNAME%"
call :say "  [%AC% 4%RS%]  Remove background image"
call :say "  [%AC% 5%RS%]  Open the tool with the background  (Windows Terminal)"
call :say "  [%AC% 0%RS%]  Return to main menu"
echo %RULE%
set "AP="
set /p "AP=  Select option > "
if "%AP%"=="1" goto theme_menu
if "%AP%"=="2" goto act_font
if "%AP%"=="3" goto bg_set
if "%AP%"=="4" goto bg_remove
if "%AP%"=="5" goto bg_launch
if "%AP%"=="0" goto menu
goto appearance

:theme_menu
call :box "THEME"
call :say "  Current theme: %AC%%THEMENAME%%RS%"
echo.
echo     1  Classic Dark
echo     2  Hacker Green
echo     3  Ocean Blue
echo     4  Midnight Purple
echo     5  Amber Terminal
echo     6  Crimson
echo     7  Light Pro
echo     8  Slate Gray
echo     9  Cyber Cyan
echo     C  Custom - your own colors
echo     0  Back
echo.
if defined BGACTIVE call :say "  %YL%Background image mode: themes change only the accent color.%RS%"
set "TH="
set /p "TH=  Select theme > "
if "%TH%"=="0" goto appearance
if /i "%TH%"=="C" goto theme_custom
set "THPICK="
for %%N in (1 2 3 4 5 6 7 8 9) do if "%TH%"=="%%N" set "THPICK=%%N"
if not defined THPICK goto theme_menu
set "THEME=%THPICK%"
call :apply_theme
call :save_settings
goto theme_menu

:theme_custom
call :box "CUSTOM THEME"
echo   Color digits:  0 Black      1 Blue        2 Green       3 Aqua
echo                  4 Red        5 Purple      6 Yellow      7 White
echo                  8 Gray       9 Light Blue  A Light Green B Light Aqua
echo                  C Light Red  D Light Purple E Light Yellow F Bright White
echo.
set "CB="
set /p "CB=  Background color digit (0-F): "
set "CF="
set /p "CF=  Text color digit (0-F): "
echo %CB%| findstr /r /i "^[0-9A-F]$" >nul || goto theme_custom_bad
echo %CF%| findstr /r /i "^[0-9A-F]$" >nul || goto theme_custom_bad
if /i "%CB%"=="%CF%" goto theme_custom_bad
echo.
echo   Accent color:  1 Cyan   2 Green   3 Yellow   4 Magenta   5 Red   6 Blue   7 White
set "CA="
set /p "CA=  Accent 1-7 (Enter = 1): "
set "ACC=96"
if "%CA%"=="2" set "ACC=92"
if "%CA%"=="3" set "ACC=93"
if "%CA%"=="4" set "ACC=95"
if "%CA%"=="5" set "ACC=91"
if "%CA%"=="6" set "ACC=94"
if "%CA%"=="7" set "ACC=97"
set "CUSTCOLOR=%CB%%CF%"
set "CUSTACCENT=%ACC%"
set "THEME=C"
call :apply_theme
call :save_settings
goto theme_menu

:theme_custom_bad
echo.
echo   Invalid colors - use one digit 0-9 or A-F, different for background and text.
call :autoback
goto theme_menu

:act_font
call :box "FONT"
call :say "  Current font: %FONTNAME%   size: %FONTSIZE%"
echo.
echo   Examples: Consolas, Lucida Console, Courier New, Cascadia Mono
echo   (Press Enter on a question to keep the current value)
echo.
set "NF="
set /p "NF=  Font name: "
if defined NF set "FONTNAME=%NF%"
set "NS="
set /p "NS=  Font size (8-72): "
if not defined NS goto font_apply
echo %NS%| findstr /r "^[0-9][0-9]*$" >nul
if errorlevel 1 goto font_badsize
if %NS% LSS 8 goto font_badsize
if %NS% GTR 72 goto font_badsize
set "FONTSIZE=%NS%"
goto font_apply
:font_badsize
echo   Invalid size - keeping %FONTSIZE%
:font_apply
call :apply_font
call :save_settings
echo.
echo   Font saved: %FONTNAME% / %FONTSIZE%
call :autoback
goto appearance

:bg_set
call :box "BACKGROUND IMAGE"
where wt >nul 2>&1
if errorlevel 1 goto bg_nowt
echo   Pictures are shown by Windows Terminal - the classic console window
echo   cannot display them. This creates a "Flash Tool" Windows Terminal
echo   profile with your picture behind the text.
call :pick BGSEL "Select background image - png, jpg, bmp or gif" "*.png;*.jpg;*.jpeg;*.bmp;*.gif" || goto appearance
set "OP="
set /p "OP=  Image opacity 5-100 percent (Enter = 30): "
if not defined OP set "OP=30"
echo %OP%| findstr /r "^[0-9][0-9]*$" >nul || set "OP=30"
if %OP% LSS 5 set "OP=5"
if %OP% GTR 100 set "OP=100"
set "BGIMG=%BGSEL%"
set "BGOPACITY=%OP%"
call :save_settings
call :run_ps FRAG
echo.
call :say "  %GR%Background saved.%RS%  Terminal profile name: Flash Tool"
echo   Use option 5 in this menu to open the tool with the background.
call :autoback
goto appearance

:bg_nowt
echo.
echo   Windows Terminal was not found. Install "Windows Terminal" from the
echo   Microsoft Store - it is free - to use a background image.
call :autoback
goto appearance

:bg_remove
set "BGIMG="
call :save_settings
rd /s /q "%LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\FlashTool" >nul 2>&1
echo.
echo   Background image removed.
call :autoback
goto appearance

:bg_launch
call :box "OPEN WITH BACKGROUND"
if defined BGIMG goto bgl_ok
echo   No background image is set - use option 3 first.
call :autoback
goto appearance
:bgl_ok
where wt >nul 2>&1
if errorlevel 1 goto bg_nowt
echo   Opening the tool in a new Windows Terminal window...
echo   If the picture does not show or the profile is missing, close all
echo   Windows Terminal windows and try again.
start "" wt.exe -p "Flash Tool"
timeout /t 2 /nobreak >nul
goto do_exit

rem ---------------- appearance helpers ----------------

:theme_load
set "THEMENAME=Classic Dark"
set "COLORCODE=07"
set "ACCENT=96"
if "%THEME%"=="2" (set "THEMENAME=Hacker Green" & set "COLORCODE=0A" & set "ACCENT=92")
if "%THEME%"=="3" (set "THEMENAME=Ocean Blue" & set "COLORCODE=1F" & set "ACCENT=93")
if "%THEME%"=="4" (set "THEMENAME=Midnight Purple" & set "COLORCODE=5F" & set "ACCENT=93")
if "%THEME%"=="5" (set "THEMENAME=Amber Terminal" & set "COLORCODE=06" & set "ACCENT=93")
if "%THEME%"=="6" (set "THEMENAME=Crimson" & set "COLORCODE=04" & set "ACCENT=91")
if "%THEME%"=="7" (set "THEMENAME=Light Pro" & set "COLORCODE=F0" & set "ACCENT=34")
if "%THEME%"=="8" (set "THEMENAME=Slate Gray" & set "COLORCODE=8F" & set "ACCENT=93")
if "%THEME%"=="9" (set "THEMENAME=Cyber Cyan" & set "COLORCODE=0B" & set "ACCENT=97")
if /i "%THEME%"=="C" (set "THEMENAME=Custom" & set "COLORCODE=%CUSTCOLOR%" & set "ACCENT=%CUSTACCENT%")
exit /b 0

:apply_theme
call :theme_load
set "BASEFG=39"
if defined BGACTIVE goto apply_theme_end
color %COLORCODE%
set "FGD=%COLORCODE:~1,1%"
set "MAP=30 34 32 36 31 35 33 37 90 94 92 96 91 95 93 97"
set /a IX=0x%FGD%+1
for /f "tokens=%IX%" %%M in ("%MAP%") do set "BASEFG=%%M"
:apply_theme_end
set "AC="
set "RS="
set "GR="
set "RD="
set "YL="
if not defined ESC exit /b 0
set "AC=%ESC%[%ACCENT%m"
set "RS=%ESC%[%BASEFG%m"
set "GR=%ESC%[32m"
set "RD=%ESC%[31m"
set "YL=%ESC%[33m"
exit /b 0

:save_settings
> "%SETTINGS%" echo # flash tool settings
call :put FONTNAME
call :put FONTSIZE
call :put THEME
call :put CUSTCOLOR
call :put CUSTACCENT
call :put BGOPACITY
call :put LOGFOLDER
call :put ASKLOG
if defined BGIMG call :put BGIMG
exit /b 0

:put
setlocal EnableDelayedExpansion
>>"%SETTINGS%" echo(%~1=!%~1!
endlocal
exit /b 0

:apply_font
call :run_ps FONT
exit /b 0

:run_ps
rem arg: block name (FONT, FRAG or FINISH) - runs the PowerShell block stored at the end of this file
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t='%~1'; $pre='::PS:'+$t+'::'; $s=(Get-Content -LiteralPath '%SELF%' | Where-Object { $_.StartsWith($pre) } | ForEach-Object { $_.Substring($pre.Length) }); Invoke-Expression ($s -join [Environment]::NewLine)"
exit /b 0

rem ---------------- helpers ----------------

:reset
set "BACKUP="
set "SCATTER="
set "PRELOADER="
set "DA="
set "AUTH="
set "AUTHARG="
set "PART="
set "IMG="
set "VBMETA="
set "GSIIMG="
set "ROOTIMG="
exit /b 0

:status
set "S_T=%RD%[NO]%RS%"
set "S_A=%RD%[NO]%RS%"
set "S_F=%RD%[NO]%RS%"
where %TOOL% >nul 2>&1 && set "S_T=%GR%[OK]%RS%"
where adb >nul 2>&1 && set "S_A=%GR%[OK]%RS%"
where fastboot >nul 2>&1 && set "S_F=%GR%[OK]%RS%"
exit /b 0

:need_tool
where %TOOL% >nul 2>&1
if errorlevel 1 (
    echo.
    echo   %TOOL% not found. Put this .bat in the same folder as %TOOL% or add it to PATH.
    set "KEEP=1"
    exit /b 1
)
exit /b 0

:need_fb
where fastboot >nul 2>&1
if errorlevel 1 (
    echo.
    echo   fastboot not found. Install Android platform-tools and add it to PATH,
    echo   or put this .bat in the platform-tools folder.
    exit /b 1
)
exit /b 0

:wait_fb
rem arg: max tries (2 sec each). exit 0 = fastboot device found, 1 = not found
set "WT=0"
:wait_fb_loop
set "FBFOUND="
for /f "delims=" %%L in ('fastboot devices 2^>nul') do set "FBFOUND=1"
if defined FBFOUND exit /b 0
set /a WT+=1
if %WT% GEQ %~1 exit /b 1
echo   Waiting for the device... (%WT%/%~1)
timeout /t 2 /nobreak >nul
goto wait_fb_loop

:adb_state
rem sets ADBSTATE to device / unauthorized / offline, or empty if no adb device
set "ADBSTATE="
where adb >nul 2>&1
if errorlevel 1 exit /b 1
for /f "tokens=2" %%S in ('adb devices 2^>nul ^| findstr /v /b /c:"List" /c:"*"') do set "ADBSTATE=%%S"
exit /b 0

:adb_allow
rem adb method: adb devices, then waits until the device is allowed. exit 0 = authorized, 1 = not
where adb >nul 2>&1
if errorlevel 1 goto aa_noadb
echo.
call :say "  > adb devices"
adb devices
echo.
call :say "  %YL%Please allow USB debugging in your device - tap Allow on the phone screen.%RS%"
set "TRY=0"
:aa_loop
call :adb_state
if /i "%ADBSTATE%"=="device" goto aa_ok
set /a TRY+=1
if not defined ADBSTATE if %TRY% GEQ 4 goto aa_nodev
if %TRY% GEQ 15 goto aa_nodev
if defined ADBSTATE echo   Device state: %ADBSTATE% - waiting for you to allow it...
timeout /t 2 /nobreak >nul
goto aa_loop
:aa_noadb
echo   adb not found. Install Android platform-tools and add it to PATH.
exit /b 1
:aa_nodev
echo   No authorized adb device found. Check the cable and allow USB debugging.
exit /b 1
:aa_ok
echo   adb device authorized.
exit /b 0

:go_bootloader
rem asks ADB or Fastboot method, reboots to bootloader and waits for it
rem exit 0 = bootloader detected, 1 = failed, 2 = cancelled. Sets BMNAME.
set "BMNAME="
echo.
echo   Select how to reboot into the bootloader:
echo.
call :say "  [%AC% 1%RS%]  ADB method (recommended)   adb devices, adb reboot bootloader"
call :say "  [%AC% 2%RS%]  Fastboot method            fastboot devices, fastboot reboot bootloader"
call :say "  [%AC% 0%RS%]  Cancel"
echo.
set "BM="
set /p "BM=  Method > "
if "%BM%"=="1" goto gb_adb
if "%BM%"=="2" goto gb_fb
exit /b 2

:gb_adb
set "BMNAME=ADB"
where adb >nul 2>&1
if errorlevel 1 goto gb_noadb
echo.
call :say "  > adb devices"
adb devices
echo.
call :say "  %YL%Please allow USB debugging in your device - tap Allow on the phone screen.%RS%"
set "TRY=0"
:gb_adb_loop
call :adb_state
if not defined ADBSTATE goto gb_noadbdev
if /i "%ADBSTATE%"=="device" goto gb_adb_ok
echo   Device state: %ADBSTATE% - waiting for you to allow it...
set /a TRY+=1
if %TRY% GEQ 15 goto gb_noadbdev
timeout /t 2 /nobreak >nul
goto gb_adb_loop

:gb_noadb
echo   adb not found. Install Android platform-tools or use the Fastboot method.
exit /b 1

:gb_noadbdev
echo   No authorized adb device found. Check the cable and allow USB debugging.
exit /b 1

:gb_adb_ok
echo   adb device authorized.
call :say "  > adb reboot bootloader"
adb reboot bootloader
if errorlevel 1 exit /b 1
goto gb_wait

:gb_fb
set "BMNAME=Fastboot"
echo.
call :say "  > fastboot devices"
fastboot devices
call :wait_fb 1
if errorlevel 1 goto gb_nofb
call :say "  > fastboot reboot bootloader"
fastboot reboot bootloader
if errorlevel 1 exit /b 1
goto gb_wait

:gb_nofb
echo   No fastboot device detected. Put the device in fastboot mode first.
exit /b 1

:gb_wait
timeout /t 4 /nobreak >nul
echo.
call :say "  > fastboot devices  - waiting for the bootloader"
call :wait_fb 20
if errorlevel 1 goto gb_nobl
fastboot devices
echo.
call :say "  %GR%Bootloader detected%RS% - please wait 3-4 sec for the flashing commands..."
timeout /t 4 /nobreak >nul
exit /b 0

:gb_nobl
echo   Bootloader not detected - stopped.
exit /b 1

:tstart
rem arg: operation name - remembers the start time of the operation
if "%ASKLOG%"=="1" call :askfolder
set "OPNAME=%~1"
set "OPDESC="
set "OPRES=0"
set "OPDATE=%date%"
set "OPSTART=%time%"
exit /b 0

:logres
rem call right after the command: remembers the exit code and a short description
set "OPRES=%errorlevel%"
set "OPDESC=%~1"
exit /b 0

:opnote
rem args: description, optional result code (0 = success)
set "OPDESC=%~1"
set "OPRES=%~2"
if not defined OPRES set "OPRES=0"
exit /b 0

:autoback
rem returns to the menu automatically after a few seconds - no key press needed
set "AB=%~1"
if not defined AB set "AB=%BACKDELAY%"
timeout /t %AB% /nobreak >nul
exit /b 0

:askfolder
rem asks where to save the log + screenshots of this operation (Cancel = keep the current folder)
set "LOGSEL="
for /f "usebackq delims=" %%I in (`powershell -NoProfile -STA -Command "Add-Type -AssemblyName System.Windows.Forms; $d=New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description='Where to save the log and screenshots of this operation'; if($d.ShowDialog((New-Object System.Windows.Forms.Form -Property @{TopMost=$true})) -eq 'OK'){$p=$d.SelectedPath; if($p.EndsWith('\')){$p=$p+'.'}; $p}"`) do set "LOGSEL=%%I"
if defined LOGSEL set "LOGFOLDER=%LOGSEL%"
exit /b 0

:open_logdir
if not exist "%LOGFOLDER%" md "%LOGFOLDER%" >nul 2>&1
start "" explorer "%LOGFOLDER%"
exit /b 0

:open_lastlog
set "LASTLOG="
if exist "%LOGFOLDER%\*_screen_log.txt" for /f "delims=" %%F in ('dir /b /o-d "%LOGFOLDER%\*_screen_log.txt" 2^>nul') do if not defined LASTLOG set "LASTLOG=%LOGFOLDER%\%%F"
if defined LASTLOG (start "" notepad "%LASTLOG%") else (echo   No log saved yet.)
exit /b 0

:t2s
rem arg: time text like 16:51:43.56 - returns T2S in 1/100 sec
set "T=%~1"
set "T=%T: =0%"
if "%T:~8,1%"=="" set "T=%T%.00"
set /a "T2S=(1%T:~0,2%-100)*360000+(1%T:~3,2%-100)*6000+(1%T:~6,2%-100)*100+(1%T:~9,2%-100)"
exit /b 0

:finish
rem end of an operation: saves 2 screenshots + the entire screen as text, then goes back automatically
if not defined OPSTART goto finish_none
set "OPEND=%time%"
set "OPENDDATE=%date%"
call :t2s "%OPSTART%"
set "T_A=%T2S%"
call :t2s "%OPEND%"
set "T_B=%T2S%"
set /a "T_D=T_B-T_A"
if %T_D% LSS 0 set /a "T_D+=8640000"
set /a "T_S=T_D/100"
set /a "T_H=T_S/3600"
set /a "T_M=(T_S%%3600)/60"
set /a "T_SS=T_S%%60"
set /a "T_C=T_D%%100"
set "CC=0%T_C%"
set "OPDUR=%T_H%h %T_M%m %T_SS%.%CC:~-2%s"
if "%OPRES%"=="0" (set "OPRESTXT=SUCCESS") else (set "OPRESTXT=FAILED - exit code %OPRES%")
call :run_ps FINISH
set "OPSTART="
set "KEEP=1"
exit /b 0
:finish_none
set "KEEP=1"
exit /b 0

:box
if defined KEEP (set "KEEP=" & echo.) else cls
echo %RULE%
call :say "  %AC%FLASH TOOL%RS%  v%VERSION%    %~1"
echo %RULE%
exit /b 0

:boxr
rem args: title, right-hand text (with colors), visible length of that text
rem same header as :box, but the right-hand text sits in the top-right corner
if defined KEEP (set "KEEP=" & echo.) else cls
echo %RULE%
set "HL=  FLASH TOOL  v%VERSION%    %~1"
call :strlen "%HL%"
set /a "HP=78-SL-%~3-2"
if %HP% LSS 1 set "HP=1"
call set "HPAD=%%SPACES:~0,%HP%%%"
call :say "  %AC%FLASH TOOL%RS%  v%VERSION%    %~1%HPAD%%~2"
echo %RULE%
exit /b 0

:strlen
rem arg: text - sets SL to its length
setlocal EnableDelayedExpansion
set "S=%~1#"
set "N=0"
for %%P in (4096 2048 1024 512 256 128 64 32 16 8 4 2 1) do (
    if not "!S:~%%P,1!"=="" (
        set /a "N+=%%P"
        set "S=!S:~%%P!"
    )
)
endlocal & set "SL=%N%"
exit /b 0

:say
rem prints text safely, even with the > character
setlocal EnableDelayedExpansion
set "M=%~1"
echo(!M!
endlocal
exit /b 0

:confirm
set "YN="
set /p "YN=  Type YES to continue: "
if /i "%YN%"=="YES" exit /b 0
exit /b 1

:pick_auth
rem arg: step text, for example [2/2]
set "A="
echo.
call :say "  %~1 Auth is optional."
set /p "A=  Type Y to select Auth folder -> Sv6.auth, or just press Enter to skip: "
if not defined A goto auth_skip
call :pick AUTH "%~1 Select Auth folder -> Sv6.auth" "*.auth" && goto auth_set
:auth_skip
echo   Auth skipped - continuing without it.
exit /b 0
:auth_set
set AUTHARG=-a "%AUTH%"
exit /b 0

:pick
rem args: variable name, hint text, pattern or the word folder
set "SEL="
echo.
call :say "  %~2"
if /i "%~3"=="folder" goto pick_dir
for /f "usebackq delims=" %%I in (`powershell -NoProfile -STA -Command "Add-Type -AssemblyName System.Windows.Forms; $d=New-Object System.Windows.Forms.OpenFileDialog; $d.Title='%~2'; $d.Filter='%~3|%~3|All files|*.*'; if($d.ShowDialog((New-Object System.Windows.Forms.Form -Property @{TopMost=$true})) -eq 'OK'){$d.FileName}"`) do set "SEL=%%I"
goto pick_end
:pick_dir
for /f "usebackq delims=" %%I in (`powershell -NoProfile -STA -Command "Add-Type -AssemblyName System.Windows.Forms; $d=New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description='%~2'; if($d.ShowDialog((New-Object System.Windows.Forms.Form -Property @{TopMost=$true})) -eq 'OK'){$p=$d.SelectedPath; if($p.EndsWith('\')){$p=$p+'.'}; $p}"`) do set "SEL=%%I"
:pick_end
if not defined SEL echo   Nothing selected.
if not defined SEL exit /b 1
set "%~1=%SEL%"
echo   OK: "%SEL%"
exit /b 0

rem ---- end of batch code: everything below is PowerShell blocks and the package list, never run by cmd ----
exit /b 0
::PS:FONT::Add-Type -TypeDefinition @"
::PS:FONT::using System;
::PS:FONT::using System.Runtime.InteropServices;
::PS:FONT::public class ConFont {
::PS:FONT::  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
::PS:FONT::  public struct CFI {
::PS:FONT::    public uint cbSize; public uint nFont; public short X; public short Y;
::PS:FONT::    public int FontFamily; public int FontWeight;
::PS:FONT::    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string FaceName;
::PS:FONT::  }
::PS:FONT::  [DllImport("kernel32.dll", SetLastError = true)] public static extern IntPtr GetStdHandle(int n);
::PS:FONT::  [DllImport("kernel32.dll", SetLastError = true)] public static extern bool SetCurrentConsoleFontEx(IntPtr h, bool max, ref CFI i);
::PS:FONT::}
::PS:FONT::"@
::PS:FONT::$i = New-Object ConFont+CFI
::PS:FONT::$i.cbSize = [System.Runtime.InteropServices.Marshal]::SizeOf($i)
::PS:FONT::$i.FontFamily = 54
::PS:FONT::$i.FontWeight = 400
::PS:FONT::$i.FaceName = $env:FONTNAME
::PS:FONT::$i.X = 0
::PS:FONT::$i.Y = [int16]$env:FONTSIZE
::PS:FONT::$ok = [ConFont]::SetCurrentConsoleFontEx([ConFont]::GetStdHandle(-11), $false, [ref]$i)
::PS:FONT::if (-not $ok) { Write-Host '  Could not change the font here (Windows Terminal ignores this - change the font in its Settings).' }
::PS:FRAG::$dir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\FlashTool'
::PS:FRAG::New-Item -ItemType Directory -Force -Path $dir | Out-Null
::PS:FRAG::$self = $env:SELF
::PS:FRAG::$cmd = 'cmd.exe /c ""' + $self + '" --wtbg"'
::PS:FRAG::$p = [ordered]@{ name = 'Flash Tool'; commandline = $cmd; startingDirectory = (Split-Path -Parent $self); backgroundImage = $env:BGIMG; backgroundImageOpacity = [math]::Round(([int]$env:BGOPACITY) / 100, 2); backgroundImageStretchMode = 'uniformToFill' }
::PS:FRAG::$json = @{ profiles = @($p) } | ConvertTo-Json -Depth 5
::PS:FRAG::[System.IO.File]::WriteAllText((Join-Path $dir 'flashtool.json'), $json, (New-Object System.Text.UTF8Encoding($false)))
::PS:FINISH::$ErrorActionPreference = 'Stop'
::PS:FINISH::$raw = $Host.UI.RawUI
::PS:FINISH::$dir = $env:LOGFOLDER
::PS:FINISH::$safe = ($env:OPNAME -replace '[^A-Za-z0-9]+', '_').Trim('_')
::PS:FINISH::if (-not $safe) { $safe = 'operation' }
::PS:FINISH::$base = (Get-Date -Format 'yyyyMMdd_HHmmss') + '_' + $safe
::PS:FINISH::$f1 = Join-Path $dir ($base + '_1_flashing_done.png')
::PS:FINISH::$f2 = Join-Path $dir ($base + '_2_flashing_time.png')
::PS:FINISH::$ft = Join-Path $dir ($base + '_screen_log.txt')
::PS:FINISH::$err = ''
::PS:FINISH::Add-Type -AssemblyName System.Drawing
::PS:FINISH::$pal = @{ Black='0C0C0C'; DarkBlue='0037DA'; DarkGreen='13A10E'; DarkCyan='3A96DD'; DarkRed='C50F1F'; DarkMagenta='881798'; DarkYellow='C19C00'; Gray='CCCCCC'; DarkGray='767676'; Blue='3B78FF'; Green='16C60C'; Cyan='61D6D6'; Red='E74856'; Magenta='B4009E'; Yellow='F9F1A5'; White='F2F2F2' }
::PS:FINISH::function Col([string]$n) { return [System.Drawing.ColorTranslator]::FromHtml('#' + $pal[$n]) }
::PS:FINISH::function Brush([string]$n, $cache) { if (-not $cache.ContainsKey($n)) { $cache[$n] = New-Object System.Drawing.SolidBrush (Col $n) }; return $cache[$n] }
::PS:FINISH::function Read-Chunks([int]$y0, [int]$y1) {
::PS:FINISH::  $w = $raw.BufferSize.Width
::PS:FINISH::  $step = [Math]::Max(1, [int][Math]::Floor(8000 / $w))
::PS:FINISH::  $list = New-Object System.Collections.ArrayList
::PS:FINISH::  for ($y = $y0; $y -le $y1; $y += $step) {
::PS:FINISH::    $e = [Math]::Min($y + $step - 1, $y1)
::PS:FINISH::    $r = New-Object System.Management.Automation.Host.Rectangle 0, $y, ($w - 1), $e
::PS:FINISH::    [void]$list.Add(@{ Y = $y; Cells = $raw.GetBufferContents($r) })
::PS:FINISH::  }
::PS:FINISH::  return ,$list
::PS:FINISH::}
::PS:FINISH::function To-Text($chunks) {
::PS:FINISH::  $sb = New-Object System.Text.StringBuilder
::PS:FINISH::  foreach ($k in $chunks) {
::PS:FINISH::    $c = $k.Cells; $nr = $c.GetLength(0); $nc = $c.GetLength(1)
::PS:FINISH::    for ($y = 0; $y -lt $nr; $y++) {
::PS:FINISH::      $line = New-Object System.Text.StringBuilder
::PS:FINISH::      for ($x = 0; $x -lt $nc; $x++) {
::PS:FINISH::        $cell = $c[$y, $x]
::PS:FINISH::        if ($cell.BufferCellType -eq 'Trailing') { continue }
::PS:FINISH::        $ch = $cell.Character
::PS:FINISH::        if ([int]$ch -eq 0) { $ch = ' ' }
::PS:FINISH::        [void]$line.Append($ch)
::PS:FINISH::      }
::PS:FINISH::      [void]$sb.AppendLine($line.ToString().TrimEnd())
::PS:FINISH::    }
::PS:FINISH::  }
::PS:FINISH::  return $sb.ToString().TrimEnd()
::PS:FINISH::}
::PS:FINISH::function Save-Png($chunks, [int]$firstY, [string]$path) {
::PS:FINISH::  $cw = 9; $chh = 19; $total = 0; $maxc = 0
::PS:FINISH::  foreach ($k in $chunks) {
::PS:FINISH::    $c = $k.Cells; $nr = $c.GetLength(0); $nc = $c.GetLength(1); $total += $nr
::PS:FINISH::    for ($y = 0; $y -lt $nr; $y++) {
::PS:FINISH::      for ($x = $nc - 1; $x -ge $maxc; $x--) {
::PS:FINISH::        $t = $c[$y, $x].Character
::PS:FINISH::        if ($t -ne ' ' -and [int]$t -ne 0) { $maxc = $x + 1; break }
::PS:FINISH::      }
::PS:FINISH::    }
::PS:FINISH::  }
::PS:FINISH::  $w = [Math]::Max($maxc + 2, 40)
::PS:FINISH::  $bmp = New-Object System.Drawing.Bitmap ($w * $cw), ($total * $chh)
::PS:FINISH::  $g = [System.Drawing.Graphics]::FromImage($bmp)
::PS:FINISH::  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
::PS:FINISH::  $font = New-Object System.Drawing.Font('Consolas', 15, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
::PS:FINISH::  $sf = [System.Drawing.StringFormat]::GenericTypographic
::PS:FINISH::  $brushes = @{}
::PS:FINISH::  $def = $null
::PS:FINISH::  foreach ($k in $chunks) {
::PS:FINISH::    $c = $k.Cells; $nr = $c.GetLength(0); $nc = [Math]::Min($c.GetLength(1), $w)
::PS:FINISH::    $y0 = ($k.Y - $firstY) * $chh
::PS:FINISH::    if ($def -eq $null) { $def = [string]$c[0, 0].BackgroundColor; $g.Clear((Col $def)) }
::PS:FINISH::    for ($y = 0; $y -lt $nr; $y++) {
::PS:FINISH::      for ($x = 0; $x -lt $nc; $x++) {
::PS:FINISH::        $cell = $c[$y, $x]
::PS:FINISH::        $bg = [string]$cell.BackgroundColor
::PS:FINISH::        if ($bg -ne $def) { $g.FillRectangle((Brush $bg $brushes), $x * $cw, $y0 + $y * $chh, $cw, $chh) }
::PS:FINISH::        $ch = $cell.Character
::PS:FINISH::        if ($ch -ne ' ' -and [int]$ch -ne 0 -and $cell.BufferCellType -ne 'Trailing') {
::PS:FINISH::          $g.DrawString([string]$ch, $font, (Brush ([string]$cell.ForegroundColor) $brushes), [single]($x * $cw), [single]($y0 + $y * $chh), $sf)
::PS:FINISH::        }
::PS:FINISH::      }
::PS:FINISH::    }
::PS:FINISH::  }
::PS:FINISH::  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
::PS:FINISH::  $g.Dispose(); $bmp.Dispose()
::PS:FINISH::}
::PS:FINISH::try {
::PS:FINISH::  New-Item -ItemType Directory -Force -Path $dir | Out-Null
::PS:FINISH::  $cy = [Math]::Min($raw.CursorPosition.Y, $raw.BufferSize.Height - 1)
::PS:FINISH::  $wy = [Math]::Min($raw.WindowPosition.Y, $cy)
::PS:FINISH::  $all = Read-Chunks 0 $cy
::PS:FINISH::  [System.IO.File]::WriteAllText($ft, (To-Text $all) + [Environment]::NewLine, (New-Object System.Text.UTF8Encoding($false)))
::PS:FINISH::  Save-Png (Read-Chunks $wy $cy) $wy $f1
::PS:FINISH::} catch { $err = $_.Exception.Message }
::PS:FINISH::Clear-Host
::PS:FINISH::$bar = '=' * 76
::PS:FINISH::Write-Host $bar
::PS:FINISH::Write-Host '  FLASH TOOL  -  OPERATION SUMMARY' -ForegroundColor Cyan
::PS:FINISH::Write-Host $bar
::PS:FINISH::Write-Host ''
::PS:FINISH::Write-Host ('  Operation   : ' + $env:OPNAME)
::PS:FINISH::Write-Host ('  Started     : ' + $env:OPDATE + '  ' + $env:OPSTART)
::PS:FINISH::Write-Host ('  Finished    : ' + $env:OPENDDATE + '  ' + $env:OPEND)
::PS:FINISH::Write-Host ('  Flash time  : ' + $env:OPDUR) -ForegroundColor Yellow
::PS:FINISH::if ($env:OPRES -eq '0') { Write-Host ('  Result      : ' + $env:OPRESTXT) -ForegroundColor Green } else { Write-Host ('  Result      : ' + $env:OPRESTXT) -ForegroundColor Red }
::PS:FINISH::if ($env:OPDESC) { Write-Host ('  Details     : ' + $env:OPDESC) }
::PS:FINISH::Write-Host ''
::PS:FINISH::Write-Host ('  Saved in    : ' + $dir)
::PS:FINISH::if ($err) { Write-Host ('  Capture problem: ' + $err) -ForegroundColor Red } else { Write-Host ('  Files       : ' + (Split-Path $f1 -Leaf)); Write-Host ('                ' + (Split-Path $f2 -Leaf)); Write-Host ('                ' + (Split-Path $ft -Leaf)) }
::PS:FINISH::Write-Host $bar
::PS:FINISH::try {
::PS:FINISH::  $cy = [Math]::Min($raw.CursorPosition.Y, $raw.BufferSize.Height - 1)
::PS:FINISH::  $wy = [Math]::Min($raw.WindowPosition.Y, $cy)
::PS:FINISH::  Save-Png (Read-Chunks $wy $cy) $wy $f2
::PS:FINISH::} catch { Write-Host ('  Screenshot 2 problem: ' + $_.Exception.Message) -ForegroundColor Red }
::#::-------------------------------------------------------------------------
::#::  Transsion debloat list - one app per line, grouped by category.
::#::    ::CAT::   starts a group (its title is shown while removing)
::#::    ::SAFE::  removed by Safe remove and by All-in-one remove
::#::    ::AIO::   removed by All-in-one remove only
::#::  To change what Safe remove touches, just change the tag on a line.
::#::-------------------------------------------------------------------------
::CAT::Assistants / AI
::SAFE::com.transsion.aivoiceassistant
::SAFE::com.transsion.folax
::SAFE::com.transsion.kolun.assistant
::AIO::com.transsion.tranvoicecommand
::AIO::com.transsion.smartrecognition
::CAT::Ads / promo / recommendation / telemetry
::SAFE::com.transsion.magazinelockscreen
::SAFE::com.transsion.magazineservice.xos
::SAFE::com.transsion.mtimes
::SAFE::com.transsion.personalizedService.xos
::AIO::com.transsion.tranengine
::SAFE::com.transsion.statisticalsales
::AIO::com.transsion.succ
::SAFE::com.transsion.wezone
::AIO::com.transsion.mol
::SAFE::com.idea.questionnaire
::SAFE::com.transsion.chromecustomization
::SAFE::com.android.google.adservices.api
::CAT::App stores / updaters / push
::SAFE::com.transsnet.store
::SAFE::net.bat.store
::SAFE::com.transsion.plat.appupdate
::SAFE::com.talpa.hiservice
::SAFE::com.transsion.gamecenter
::SAFE::com.transsion.themeshop
::CAT::Cleaners / utilities
::AIO::com.transsion.phonemaster
::AIO::com.transsion.phonemanager
::AIO::com.transsion.applock
::SAFE::com.transsion.agingfunction
::SAFE::com.transsion.manualguide
::SAFE::com.transsion.repaircard
::SAFE::com.transsion.carlcare
::SAFE::com.transsion.globalsearch
::AIO::com.transsion.scanningrecharger
::SAFE::com.transsion.health
::AIO::com.rlk.weathers
::SAFE::com.zaz.translate
::AIO::com.mediatek.mdmconfig
::SAFE::com.transsion.tips
::AIO::com.transsion.filemanagerx
::AIO::com.transsion.dualapp
::AIO::com.xui.xhide
::AIO::com.transsion.tranfacicon
::AIO::com.geniex.vsimhelper
::CAT::Transfer / sharing / connect
::SAFE::com.transsion.mobilecloner
::SAFE::com.transsion.letswitch
::AIO::com.transsion.cloudserver
::SAFE::com.transsion.pcconnect
::SAFE::com.talpa.share
::SAFE::com.transsion.wifiplaytogether
::AIO::com.transsion.audiosmartconnect
::AIO::tech.palm.find
::CAT::Launcher / browser / keyboard / media
::SAFE::com.talpa.hibrowser
::AIO::com.facemoji.lite.transsion
::SAFE::com.transsion.videoplayer.overseas
::SAFE::com.google.android.apps.nbu.files
::SAFE::com.transsion.magicshow
::SAFE::com.trassion.infinix.xclub
::AIO::com.android.chrome
::AIO::com.funbase.xradio
::CAT::Wallpapers / kids mode
::SAFE::com.transsion.livewallpaper.mecha
::SAFE::com.transsion.livewallpaper.saibo
::SAFE::com.transsion.livewallpaper.airship
::SAFE::com.transsion.livewallpaper.spacecraft
::SAFE::com.transsion.livewallpaper.pictorial
::SAFE::com.transsion.childmode
::SAFE::com.transsion.childmode.resoverlay
::CAT::Facebook / Google extras
::SAFE::com.facebook.services
::SAFE::com.facebook.appmanager
::SAFE::com.facebook.system
::SAFE::com.google.android.feedback
::SAFE::com.google.android.projection.gearhead
::SAFE::com.google.android.videos
::SAFE::com.google.android.apps.youtube.music
::SAFE::com.google.android.apps.tachyon
::SAFE::com.google.android.apps.wellbeing
::SAFE::com.google.android.gms.location.history
::SAFE::com.android.hotwordenrollment.xgoogle
::SAFE::com.android.hotwordenrollment.okgoogle
::AIO::com.google.android.apps.photos
::AIO::com.google.android.googlequicksearchbox
::AIO::com.google.android.healthconnect.controller
