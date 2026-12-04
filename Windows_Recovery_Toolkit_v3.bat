@echo off
setlocal EnableExtensions EnableDelayedExpansion
set "TK_VER=3.1"
set "DEV_NAME=M.gelany"
title Windows Recovery Repair Toolkit v!TK_VER! - By !DEV_NAME!
color 0A

:: ====================================================================
::  WINDOWS RECOVERY REPAIR TOOLKIT v3.1 (HARDENED)
::  Original toolkit (v2.7) by M.gelany, merged and hardened.
::  Compatibility: Windows 8 / 8.1 / 10 / 11 (needs PowerShell 3+)
::  Save as ANSI or UTF-8 WITHOUT BOM, with CRLF line endings.
:: ====================================================================

:: ====================================================================
:: PRE-FLIGHT: PowerShell present
:: ====================================================================
where powershell >nul 2>&1 || goto NOPS

:: ====================================================================
:: ADMIN CHECK AND ELEVATION
:: ====================================================================
fsutil dirty query %systemdrive% >nul 2>&1
if not errorlevel 1 goto ADMIN_OK
echo Requesting Administrator privileges...
set "SELF_PATH=%~f0"
set "SELF_PS=!SELF_PATH:'=''!"
powershell -NoProfile -Command "Start-Process -FilePath 'cmd.exe' -ArgumentList '/c \"\"!SELF_PS!\"\"' -Verb RunAs" >nul 2>&1
exit /b
:ADMIN_OK
pushd "%~dp0"

:: ====================================================================
:: INITIALIZATION
:: ====================================================================
set "DESK="
for /f "usebackq delims=" %%D in (`powershell -NoProfile -Command "[Environment]::GetFolderPath([Environment+SpecialFolder]::Desktop)"`) do set "DESK=%%D"
if not defined DESK set "DESK=%USERPROFILE%\Desktop"
set "REPORT=!DESK!\Windows_Recovery_Reports"
if not exist "!REPORT!" md "!REPORT!" >nul 2>&1
call :LOCK_DIR "!REPORT!"
set "LOG=!REPORT!\Toolkit_Audit.log"
set "DRY_RUN=0"

:: ---- OS detection from the registry (build number is the source of truth)
set "WIN_BUILD=0"
set "WIN_DISP="
set "WIN_PROD="
for /f "tokens=1,2*" %%A in ('reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion" 2^>nul') do (
    if /I "%%A"=="CurrentBuildNumber" set "WIN_BUILD=%%C"
    if /I "%%A"=="DisplayVersion" set "WIN_DISP=%%C"
    if /I "%%A"=="ProductName" set "WIN_PROD=%%C"
)
echo !WIN_BUILD!| findstr /r "^[0-9][0-9]*$" >nul || goto OLDOS
if !WIN_BUILD! LSS 9200 goto OLDOS

set "DETECTED_OS=Windows 8"
if !WIN_BUILD! GEQ 9600 set "DETECTED_OS=Windows 8.1"
if !WIN_BUILD! GEQ 10240 set "DETECTED_OS=Windows 10"
if !WIN_BUILD! GEQ 22000 set "DETECTED_OS=Windows 11"

if !WIN_BUILD! GEQ 22000 if defined WIN_PROD set "WIN_PROD=!WIN_PROD:Windows 10=Windows 11!"
set "HW_OS_INFO=!DETECTED_OS!"
if defined WIN_PROD set "HW_OS_INFO=Microsoft !WIN_PROD!"
if defined WIN_DISP set "HW_OS_INFO=!HW_OS_INFO! !WIN_DISP!"
set "HW_OS_INFO=!HW_OS_INFO! (Build !WIN_BUILD!)"

call :LOGLINE "Toolkit v!TK_VER! started | OS: !HW_OS_INFO!"
goto MENU

:NOPS
echo PowerShell was not found. This toolkit requires Windows 8 or later with PowerShell.
pause
exit /b 1

:OLDOS
echo This toolkit requires Windows 8 / 8.1 / 10 / 11 (detected build !WIN_BUILD!).
pause
exit /b 1

:: ====================================================================
:: MAIN MENU
:: ====================================================================
:MENU
set "DRY_LABEL=OFF"
if "!DRY_RUN!"=="1" set "DRY_LABEL=ON - preview only, no changes are made"
cls
echo ====================================================================
echo          WINDOWS RECOVERY REPAIR TOOLKIT v!TK_VER! [ADMIN]
echo          Developed by: !DEV_NAME!
echo ====================================================================
echo  System  : !HW_OS_INFO!
echo  Dry-Run : !DRY_LABEL!
echo  Reports : "!REPORT!"
echo ====================================================================
echo  [1]  System Repair           [10] Print Spooler
echo  [2]  Diagnostics / Reports   [11] Restart Explorer
echo  [3]  Network Repair          [12] Software (Winget / WinUtil)
echo  [4]  Network Diagnostics     [13] Run Shortcuts and Snap-ins
echo  [5]  Wi-Fi and DNS           [14] Memory Diagnostic
echo  [6]  Disk and Cleanup        [15] Windows Update
echo  [7]  Restore Points          [16] Activation Info
echo  [8]  Boot and Power          [17] Admin CMD
echo  [9]  Virus Scan              [18] System Profile
echo.
echo  [D] Toggle Dry-Run   [L] View Audit Log   [I] About   [Q] Exit
echo ====================================================================
set "sub="
set /p "sub=Select [1-18/D/L/I/Q]: "
call :CLEAN sub
if /I "!sub!"=="Q" goto EXIT
if /I "!sub!"=="D" goto TOGGLE_DRY
if /I "!sub!"=="L" goto LOG_VIEWER
if /I "!sub!"=="I" goto ABOUT

echo !sub!| findstr /r "^[1-9]$ ^[1-9][0-9]$" >nul || goto BADOPT
if !sub! GEQ 1 if !sub! LEQ 18 goto OPT!sub!

:BADOPT
echo Invalid choice. Try again.
call :PAUSE_SHORT
goto MENU

:TOGGLE_DRY
if "!DRY_RUN!"=="1" ( set "DRY_RUN=0" ) else ( set "DRY_RUN=1" )
call :LOGLINE "Dry-run mode set to !DRY_RUN!"
goto MENU

:ABOUT
cls
echo ====================================================================
echo  Windows Recovery Repair Toolkit v!TK_VER!
echo  Developed by !DEV_NAME!
echo  Compatibility: Windows 8 / 8.1 / 10 / 11 (batch plus PowerShell)
echo  Detected: !HW_OS_INFO!
echo ====================================================================
pause
goto MENU

:LOG_VIEWER
cls
echo ====================================================================
echo  TOOLKIT AUDIT LOG: "!LOG!"
echo ====================================================================
if exist "!LOG!" ( more < "!LOG!" ) else ( echo No audit entries yet. )
echo ====================================================================
set "sub="
set /p "sub=[C] Clear log   [B] Back: "
call :CLEAN sub
if /I not "!sub!"=="C" goto MENU
call :CONFIRM "Clear all entries in Toolkit_Audit.log?" || goto LOG_VIEWER
call :GUARD "Clear audit log" || goto LOG_VIEWER
> "!LOG!" echo [!DATE! !TIME!] Audit log cleared by user.
echo Audit log cleared.
call :PAUSE_SHORT
goto LOG_VIEWER

:: ====================================================================
:: SHARED HELPERS (reached only through CALL)
:: ====================================================================

:PAUSE_SHORT
ping -n 3 127.0.0.1 >nul 2>&1
exit /b 0

:LOCK_DIR
set "LDIR=%~1"
if not exist "!LDIR!" exit /b 0
icacls "!LDIR!" /inheritance:r /grant:r "*S-1-5-32-544:(OI)(CI)F" /grant:r "*S-1-5-18:(OI)(CI)F" >nul 2>&1
exit /b 0

:CLEAN
set "val=!%~1!"
set "val=!val:"=!"
if not defined val goto CLEAN_OUT
for /f "tokens=* delims= " %%A in ("!val!") do set "val=%%A"
:CLEAN_T
if not defined val goto CLEAN_OUT
if "!val:~-1!"==" " set "val=!val:~0,-1!" & goto CLEAN_T
:CLEAN_OUT
set "%~1=!val!"
exit /b 0

:LOGLINE
set "L_MSG=%~1"
>>"!LOG!" echo [!DATE! !TIME!] !L_MSG!
exit /b 0

:GUARD
set "G_MSG=%~1"
if "!DRY_RUN!"=="1" goto GUARD_DRY
>>"!LOG!" echo [!DATE! !TIME!] [EXEC] !G_MSG!
exit /b 0
:GUARD_DRY
echo [DRY-RUN] Would run: !G_MSG!
exit /b 1

:CONFIRM
if "!DRY_RUN!"=="1" exit /b 0
echo.
set "ans="
set /p "ans=[CONFIRM] %~1 [Y/N]: "
call :CLEAN ans
if /I "!ans!"=="Y" exit /b 0
echo Action cancelled.
call :PAUSE_SHORT
exit /b 1

:RESULT
set "RC=%errorlevel%"
set "R_MSG=%~1"
if "!RC!"=="0" (echo [OK]) else (echo [FAILED] exit code !RC!)
>>"!LOG!" echo [!DATE! !TIME!] [RESULT] !R_MSG! - exit code !RC!
exit /b !RC!

:ASK_DRIVE
set "drv="
set /p "drv=Enter drive letter (e.g. C): "
call :CLEAN drv
if not defined drv goto ASK_DRIVE_BAD
set "drv=!drv::=!"
echo !drv!| findstr /r "^[A-Za-z]$" >nul 2>&1 && exit /b 0
:ASK_DRIVE_BAD
echo Invalid drive letter.
set "drv="
exit /b 1

:ASK_HOST
set "host="
set /p "host=Enter host or IP: "
call :CLEAN host
if not defined host goto ASK_HOST_BAD
echo !host!| findstr /r "^[A-Za-z0-9:][A-Za-z0-9.:-]*$" >nul 2>&1 || goto ASK_HOST_BAD
echo !host!| findstr /c:".." >nul 2>&1 && goto ASK_HOST_BAD
exit /b 0
:ASK_HOST_BAD
echo Invalid host or IP format.
set "host="
exit /b 1

:MAKE_SAFE_HOSTFILE
set "hf=!host!"
set "hf=!hf::=_!"
set "hf=!hf:/=_!"
set "hf=!hf:\=_!"
set "hf=!hf:.=_!"
exit /b 0

:: ---- Shared actions
:S_SFC
call :GUARD "SFC /scannow" || exit /b 0
sfc /scannow
call :RESULT "SFC /scannow"
exit /b

:S_DISMREST
call :GUARD "DISM RestoreHealth" || exit /b 0
DISM /Online /Cleanup-Image /RestoreHealth /LogPath:"!REPORT!\DISM.log"
call :RESULT "DISM RestoreHealth"
exit /b

:S_CHKDSKSYS
call :GUARD "CHKDSK online scan on system drive" || exit /b 0
chkdsk "%systemdrive%" /scan
call :RESULT "CHKDSK scan"
exit /b

:S_SYSINFO
call :GUARD "Save system info report" || exit /b 0
systeminfo > "!REPORT!\SystemInfo.txt"
call :RESULT "System Info"
exit /b

:S_BATT
call :GUARD "Battery report" || exit /b 0
powercfg /batteryreport /output "!REPORT!\BatteryReport.html"
call :RESULT "Battery report"
exit /b

:S_ENERGY
call :GUARD "Energy / performance report (60 seconds)" || exit /b 0
powercfg /energy /output "!REPORT!\PerformanceReport.html"
call :RESULT "Energy report"
exit /b

:S_DNS
call :GUARD "Flush DNS cache" || exit /b 0
ipconfig /flushdns
call :RESULT "Flush DNS"
exit /b

:S_WINSOCK
call :GUARD "Winsock reset" || exit /b 0
netsh winsock reset
call :RESULT "Winsock reset"
exit /b

:S_TCPIP
call :GUARD "TCP/IP reset" || exit /b 0
netsh int ip reset "!REPORT!\tcpip_reset.log"
call :RESULT "TCP/IP reset"
exit /b

:S_RELEASE
call :GUARD "Release IP" || exit /b 0
ipconfig /release
call :RESULT "IP release"
exit /b

:S_RENEW
call :GUARD "Renew IP" || exit /b 0
ipconfig /renew
call :RESULT "IP renew"
exit /b

:: ====================================================================
:: [1] SYSTEM REPAIR
:: ====================================================================
:OPT1
cls
echo ====================================================================
echo   SYSTEM REPAIR
echo ====================================================================
echo   [1] Full Repair - recommended: DISM, then SFC, then CHKDSK
echo   [2] DISM ScanHealth
echo   [3] DISM RestoreHealth
echo   [4] SFC Scan (/scannow)
echo   [5] SFC Verify only
echo   [6] CHKDSK online scan of the system drive (no reboot)
echo   [7] DISM Component Cleanup
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-7/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" goto REP1
if "!sub!"=="2" goto REP2
if "!sub!"=="3" goto REP3
if "!sub!"=="4" goto REP4
if "!sub!"=="5" goto REP5
if "!sub!"=="6" goto REP6
if "!sub!"=="7" goto REP7
echo Invalid choice.
call :PAUSE_SHORT
goto OPT1

:REP1
echo.
echo Full Repair can take a long time. Do not close this window.
echo [1/3] DISM RestoreHealth...
call :S_DISMREST
echo [2/3] SFC /scannow...
call :S_SFC
echo [3/3] CHKDSK online scan...
call :S_CHKDSKSYS
echo Full Repair finished. A restart is recommended.
pause
goto OPT1

:REP2
echo.
call :GUARD "DISM ScanHealth" || goto OPT1
DISM /Online /Cleanup-Image /ScanHealth /LogPath:"!REPORT!\DISM.log"
call :RESULT "DISM ScanHealth"
pause
goto OPT1

:REP3
echo.
call :S_DISMREST
pause
goto OPT1

:REP4
echo.
call :S_SFC
pause
goto OPT1

:REP5
echo.
call :GUARD "SFC /verifyonly" || goto OPT1
sfc /verifyonly
call :RESULT "SFC /verifyonly"
pause
goto OPT1

:REP6
echo.
call :S_CHKDSKSYS
pause
goto OPT1

:REP7
echo.
call :GUARD "DISM StartComponentCleanup" || goto OPT1
DISM /Online /Cleanup-Image /StartComponentCleanup /LogPath:"!REPORT!\DISM.log"
call :RESULT "DISM ComponentCleanup"
pause
goto OPT1

:: ====================================================================
:: [2] DIAGNOSTICS / REPORTS
:: ====================================================================
:OPT2
cls
echo ====================================================================
echo   DIAGNOSTICS / REPORTS
echo ====================================================================
echo   [1] System Info (saved to file)
echo   [2] Drive Health and Volumes
echo   [3] WinRE Status
echo   [4] Battery Report (laptops only)
echo   [5] Performance / Energy Report (60 seconds)
echo   [6] Full Report Bundle (system info, battery, energy)
echo   [7] Installed Visual C++ Redistributables
echo   [8] Open Reports Folder
echo   [9] Zip Reports Folder
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-9/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" goto DIA1
if "!sub!"=="2" goto DIA2
if "!sub!"=="3" goto DIA3
if "!sub!"=="4" goto DIA4
if "!sub!"=="5" goto DIA5
if "!sub!"=="6" goto DIA6
if "!sub!"=="7" goto DIA7
if "!sub!"=="8" goto DIA8
if "!sub!"=="9" goto DIA9
echo Invalid choice.
call :PAUSE_SHORT
goto OPT2

:DIA1
echo.
call :S_SYSINFO
echo Report: "!REPORT!\SystemInfo.txt"
pause
goto OPT2

:DIA2
echo.
powershell -NoProfile -Command "Get-PhysicalDisk | Format-Table FriendlyName,MediaType,BusType,OperationalStatus,HealthStatus,Size -AutoSize; Get-Volume | Where-Object { $_.DriveLetter } | Format-Table DriveLetter,FileSystemLabel,FileSystem,HealthStatus,SizeRemaining,Size -AutoSize"
call :RESULT "Drive health"
pause
goto OPT2

:DIA3
echo.
reagentc /info
call :RESULT "WinRE info"
pause
goto OPT2

:DIA4
echo.
call :S_BATT
echo (Fails on desktops or PCs without a battery.)
echo Report: "!REPORT!\BatteryReport.html"
pause
goto OPT2

:DIA5
echo.
echo Collecting data for 60 seconds...
call :S_ENERGY
echo Report: "!REPORT!\PerformanceReport.html"
pause
goto OPT2

:DIA6
echo.
call :S_SYSINFO
call :S_BATT
call :S_ENERGY
echo Finished. Files saved to: "!REPORT!"
pause
goto OPT2

:DIA7
echo.
echo Installed Microsoft Visual C++ Redistributables:
for %%K in ("HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall" "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall") do for /f "tokens=2*" %%A in ('reg query "%%~K" /s /v DisplayName 2^>nul ^| findstr /I /C:"Visual C++"') do (set "VCN=%%B" & echo   - !VCN!)
pause
goto OPT2

:DIA8
call :GUARD "Open reports folder" || goto OPT2
start "" "!REPORT!"
goto OPT2

:DIA9
echo.
if not exist "!REPORT!\WiFi_Profiles" goto DIA9_GO
call :CONFIRM "The reports folder contains existing Wi-Fi profile files that may include passwords. Zip it anyway?" || goto OPT2
:DIA9_GO
call :GUARD "Zip reports folder" || goto OPT2
set "ZIP_OUT=!REPORT!.zip"
where tar >nul 2>&1 || goto DIA9_PS
tar -a -cf "!ZIP_OUT!" -C "!REPORT!" .
call :RESULT "Zip reports (tar)"
goto DIA9_DONE
:DIA9_PS
powershell -NoProfile -Command "try { Compress-Archive -Path (Join-Path $env:REPORT '*') -DestinationPath $env:ZIP_OUT -Force -ErrorAction Stop; exit 0 } catch { Write-Host $_.Exception.Message; exit 1 }"
call :RESULT "Zip reports (PowerShell)"
:DIA9_DONE
echo Archive: "!ZIP_OUT!"
pause
goto OPT2

:: ====================================================================
:: [3] NETWORK REPAIR
:: ====================================================================
:OPT3
cls
echo ====================================================================
echo   NETWORK REPAIR
echo ====================================================================
echo   [1] Flush DNS
echo   [2] Reset Winsock (restart required)
echo   [3] Reset TCP/IP (restart required)
echo   [4] Release / Renew IP
echo   [5] Restart active network adapters and renew IP
echo   [6] Full Network Reset (all of the above, then restart)
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-6/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" goto NET1
if "!sub!"=="2" goto NET2
if "!sub!"=="3" goto NET3
if "!sub!"=="4" goto NET4
if "!sub!"=="5" goto NET5
if "!sub!"=="6" goto NET6
echo Invalid choice.
call :PAUSE_SHORT
goto OPT3

:NET1
echo.
call :S_DNS
pause
goto OPT3

:NET2
echo.
call :CONFIRM "Reset the Winsock catalog (requires a restart)?" || goto OPT3
call :S_WINSOCK
echo A restart is required for this to take full effect.
pause
goto OPT3

:NET3
echo.
call :CONFIRM "Reset the TCP/IP stack (requires a restart)?" || goto OPT3
call :S_TCPIP
echo A restart is required for this to take full effect.
pause
goto OPT3

:NET4
echo.
call :S_RELEASE
call :S_RENEW
pause
goto OPT3

:NET5
echo.
call :CONFIRM "Restart all active network adapters? Remote sessions will drop." || goto OPT3
call :GUARD "Restart active network adapters" || goto OPT3
powershell -NoProfile -Command "try { Get-NetAdapter | Where-Object { $_.Status -eq 'Up' } | Restart-NetAdapter -Confirm:$false -ErrorAction Stop; exit 0 } catch { Write-Host $_.Exception.Message; exit 1 }"
call :RESULT "Restart network adapters"
call :S_RENEW
pause
goto OPT3

:NET6
echo.
call :CONFIRM "This briefly disconnects the network. Continue?" || goto OPT3
call :S_RELEASE
call :S_RENEW
call :S_DNS
call :S_WINSOCK
call :S_TCPIP
echo A restart is required to finish the reset.
pause
goto OPT3

:: ====================================================================
:: [4] NETWORK DIAGNOSTICS
:: ====================================================================
:OPT4
cls
echo ====================================================================
echo   NETWORK DIAGNOSTICS
echo ====================================================================
echo   [1] Continuous ping to google.com (opens a new window)
echo   [2] Custom ping (4 packets)
echo   [3] Traceroute
echo   [4] DNS lookup
echo   [5] Save ping, traceroute and DNS tests to files
echo   [6] Combined network log (ipconfig, ping, tracert, nslookup)
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-6/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" goto DGN1
if "!sub!"=="2" goto DGN2
if "!sub!"=="3" goto DGN3
if "!sub!"=="4" goto DGN4
if "!sub!"=="5" goto DGN5
if "!sub!"=="6" goto DGN6
echo Invalid choice.
call :PAUSE_SHORT
goto OPT4

:DGN1
call :GUARD "Continuous ping to google.com" || goto OPT4
start "Ping google.com (close this window to stop)" cmd.exe /k ping -t google.com
goto OPT4

:DGN2
echo.
call :ASK_HOST || goto OPT4
ping !host! -n 4
pause
goto OPT4

:DGN3
echo.
call :ASK_HOST || goto OPT4
tracert !host!
pause
goto OPT4

:DGN4
echo.
call :ASK_HOST || goto OPT4
nslookup !host!
pause
goto OPT4

:DGN5
echo.
call :ASK_HOST || goto OPT4
call :MAKE_SAFE_HOSTFILE
call :GUARD "Save ping, tracert and nslookup for !host!" || goto OPT4
ping !host! -n 4 > "!REPORT!\Ping_!hf!.txt"
call :RESULT "Ping test"
tracert !host! > "!REPORT!\Tracert_!hf!.txt"
call :RESULT "Traceroute"
nslookup !host! > "!REPORT!\Nslookup_!hf!.txt"
call :RESULT "NSLookup"
echo Saved to "!REPORT!"
pause
goto OPT4

:DGN6
echo.
call :ASK_HOST || goto OPT4
call :MAKE_SAFE_HOSTFILE
call :GUARD "Combined network log for !host!" || goto OPT4
( ipconfig /all & ping !host! -n 4 & tracert !host! & nslookup !host! ) > "!REPORT!\NetDiag_!hf!.txt"
call :RESULT "Combined network log"
echo Saved to "!REPORT!\NetDiag_!hf!.txt"
pause
goto OPT4

:: ====================================================================
:: [5] WI-FI AND DNS
:: ====================================================================
:OPT5
cls
echo ====================================================================
echo   WI-FI AND DNS
echo ====================================================================
echo   [1] Wi-Fi Repair (WLAN service, adapter restart, renew IP)
echo   [2] DNS Switcher
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-2/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" goto WIF1
if "!sub!"=="2" goto DNSMENU
echo Invalid choice.
call :PAUSE_SHORT
goto OPT5

:WIF1
echo.
call :CONFIRM "Restart the WLAN service and Wi-Fi adapters (Wi-Fi will disconnect briefly)?" || goto OPT5
call :GUARD "Wi-Fi repair" || goto OPT5
net stop wlansvc /y >nul 2>&1
net start wlansvc
call :RESULT "Restart WLAN AutoConfig service"
ipconfig /flushdns >nul 2>&1
powershell -NoProfile -Command "try { Get-NetAdapter | Where-Object { $_.PhysicalMediaType -match '802.11|Wireless' } | Restart-NetAdapter -Confirm:$false -ErrorAction Stop; exit 0 } catch { Write-Host $_.Exception.Message; exit 1 }"
call :RESULT "Restart Wi-Fi adapters"
call :PAUSE_SHORT
ipconfig /renew >nul 2>&1
echo Windows reconnects to your preferred network automatically.
pause
goto OPT5

:DNSMENU
cls
echo ====================================================================
echo   DNS SWITCHER (applies to all active adapters)
echo ====================================================================
echo   [1] Cloudflare (1.1.1.1)    [2] Google (8.8.8.8)
echo   [3] Quad9 (9.9.9.9)         [4] Automatic (DHCP)
echo   [B] Back
echo ====================================================================
set "sub="
set /p "sub=Select DNS [1-4/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto OPT5
set "DNAME="
set "DNS1="
set "DNS2="
if "!sub!"=="1" set "DNAME=Cloudflare" & set "DNS1=1.1.1.1" & set "DNS2=1.0.0.1"
if "!sub!"=="2" set "DNAME=Google" & set "DNS1=8.8.8.8" & set "DNS2=8.8.4.4"
if "!sub!"=="3" set "DNAME=Quad9" & set "DNS1=9.9.9.9" & set "DNS2=149.112.112.112"
if "!sub!"=="4" set "DNAME=Automatic DHCP"
if not defined DNAME goto DNSMENU
call :GUARD "Set DNS to !DNAME! on active adapters" || goto OPT5
if defined DNS1 goto DNS_STATIC
powershell -NoProfile -Command "try { Get-NetAdapter | Where-Object { $_.Status -eq 'Up' } | ForEach-Object { Set-DnsClientServerAddress -InterfaceIndex $_.ifIndex -ResetServerAddresses -ErrorAction Stop }; exit 0 } catch { Write-Host $_.Exception.Message; exit 1 }"
goto DNS_DONE
:DNS_STATIC
powershell -NoProfile -Command "try { Get-NetAdapter | Where-Object { $_.Status -eq 'Up' } | ForEach-Object { Set-DnsClientServerAddress -InterfaceIndex $_.ifIndex -ServerAddresses @($env:DNS1,$env:DNS2) -ErrorAction Stop }; exit 0 } catch { Write-Host $_.Exception.Message; exit 1 }"
:DNS_DONE
call :RESULT "Set DNS to !DNAME!"
ipconfig /flushdns >nul 2>&1
pause
goto OPT5

:: ====================================================================
:: [6] DISK AND CLEANUP
:: ====================================================================
:OPT6
cls
echo ====================================================================
echo   DISK AND CLEANUP
echo ====================================================================
echo   [1] Check a drive (CHKDSK online scan, NTFS)
echo   [2] Optimize / Defrag a drive (SSD-aware)
echo   [3] Clean Temp and Prefetch files
echo   [4] Reset Microsoft Store cache (wsreset)
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-4/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" goto DSK1
if "!sub!"=="2" goto DSK2
if "!sub!"=="3" goto DSK3
if "!sub!"=="4" goto DSK4
echo Invalid choice.
call :PAUSE_SHORT
goto OPT6

:DSK1
echo.
call :ASK_DRIVE || goto OPT6
call :GUARD "CHKDSK scan on !drv!:" || goto OPT6
chkdsk !drv!: /scan
call :RESULT "CHKDSK !drv!:"
echo (The /scan option works on NTFS only. For FAT/exFAT run: chkdsk !drv!:)
pause
goto OPT6

:DSK2
echo.
call :ASK_DRIVE || goto OPT6
call :GUARD "Defrag / optimize !drv!:" || goto OPT6
defrag !drv!: /O /V
call :RESULT "Optimize !drv!:"
pause
goto OPT6

:DSK3
echo.
call :CONFIRM "Delete files in User Temp, Windows Temp and Prefetch?" || goto OPT6
call :GUARD "Clean Temp and Prefetch folders" || goto OPT6
if not defined TEMP goto DSK3_BAD
if "!TEMP:~3!"=="" goto DSK3_BAD
echo !TEMP!| findstr /I /C:"\Temp" /C:"\Tmp" >nul || goto DSK3_BAD
del /Q /F "%TEMP%\*" >nul 2>&1
for /d %%D in ("%TEMP%\*") do rd /S /Q "%%~D" >nul 2>&1
del /Q /F "%SystemRoot%\Temp\*" >nul 2>&1
for /d %%D in ("%SystemRoot%\Temp\*") do rd /S /Q "%%~D" >nul 2>&1
del /Q /F "%SystemRoot%\Prefetch\*" >nul 2>&1
call :RESULT "Clean Temp and Prefetch"
echo Temp and Prefetch cleanup completed (files in use were skipped).
pause
goto OPT6
:DSK3_BAD
echo The TEMP folder path looks unsafe (!TEMP!). Cleanup aborted.
pause
goto OPT6

:DSK4
echo.
call :GUARD "Reset Microsoft Store cache (wsreset)" || goto OPT6
wsreset.exe
call :RESULT "wsreset"
pause
goto OPT6

:: ====================================================================
:: [7] RESTORE POINTS
:: ====================================================================
:OPT7
cls
echo ====================================================================
echo   RESTORE POINTS
echo ====================================================================
echo   [1] Open System Restore wizard
echo   [2] Create a restore point
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-2/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" goto RST1
if "!sub!"=="2" goto RST2
echo Invalid choice.
call :PAUSE_SHORT
goto OPT7

:RST1
call :GUARD "Open System Restore wizard" || goto OPT7
start "" rstrui.exe
goto OPT7

:RST2
echo.
set "rp_name="
set /p "rp_name=Restore point description (blank for default): "
call :CLEAN rp_name
if not defined rp_name set "rp_name=Manual Toolkit Restore Point"
set "RP_DESC=!rp_name!"
call :GUARD "Create restore point" || goto OPT7
set "SRKEY=HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore"
set "OLDFREQ="
for /f "tokens=3" %%V in ('reg query "!SRKEY!" /v SystemRestorePointCreationFrequency 2^>nul ^| find "REG_DWORD"') do set "OLDFREQ=%%V"
echo Enabling System Restore on %systemdrive% and creating restore point...
reg add "!SRKEY!" /v SystemRestorePointCreationFrequency /t REG_DWORD /d 0 /f >nul 2>&1
powershell -NoProfile -Command "try { Enable-ComputerRestore -Drive ($env:SystemDrive + '\') -ErrorAction Stop; Checkpoint-Computer -Description $env:RP_DESC -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop; exit 0 } catch { Write-Host $_.Exception.Message; exit 1 }"
call :RESULT "Create restore point"
set "RP_DESC="
if defined OLDFREQ goto RST2_RESTORE
reg delete "!SRKEY!" /v SystemRestorePointCreationFrequency /f >nul 2>&1
goto RST2_DONE
:RST2_RESTORE
reg add "!SRKEY!" /v SystemRestorePointCreationFrequency /t REG_DWORD /d !OLDFREQ! /f >nul 2>&1
:RST2_DONE
pause
goto OPT7

:: ====================================================================
:: [8] BOOT AND POWER
:: ====================================================================
:OPT8
cls
echo ====================================================================
echo   BOOT AND POWER  (actions run after a 5 second timer)
echo ====================================================================
echo   [1] Restart into Advanced Startup (WinRE menu)
echo   [2] Restart Windows
echo   [3] Restart into Safe Mode
echo   [4] Restart into WinRE (next boot)
echo   [5] Shut down Windows
echo   [6] Restore Normal Boot (remove Safe Mode flag)
echo   [7] Cancel a pending restart / shutdown
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-7/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" goto BOOT1
if "!sub!"=="2" goto BOOT2
if "!sub!"=="3" goto BOOT3
if "!sub!"=="4" goto BOOT4
if "!sub!"=="5" goto BOOT5
if "!sub!"=="6" goto BOOT6
if "!sub!"=="7" goto BOOT7
echo Invalid choice.
call :PAUSE_SHORT
goto OPT8

:BOOT1
call :CONFIRM "Restart into Advanced Startup? If BitLocker is on, keep your recovery key ready." || goto OPT8
call :GUARD "shutdown /r /o /t 5" || goto OPT8
shutdown /r /o /t 5
call :RESULT "Restart to Advanced Startup"
if errorlevel 1 goto BOOTFAIL
goto BOOTDONE

:BOOT2
call :CONFIRM "Restart Windows in 5 seconds?" || goto OPT8
call :GUARD "shutdown /r /t 5" || goto OPT8
shutdown /r /t 5
call :RESULT "Restart"
if errorlevel 1 goto BOOTFAIL
goto BOOTDONE

:BOOT3
call :CONFIRM "Restart into Safe Mode? Windows stays in Safe Mode until option 6. Keep BitLocker recovery key ready." || goto OPT8
call :GUARD "bcdedit safeboot minimal, then restart" || goto OPT8
bcdedit /set "{current}" safeboot minimal
call :RESULT "bcdedit safeboot minimal"
if errorlevel 1 goto BOOTFAIL
shutdown /r /t 5
call :RESULT "Restart to Safe Mode"
if errorlevel 1 goto BOOTFAIL
goto BOOTDONE

:BOOT4
call :CONFIRM "Set next boot to WinRE and restart? Keep BitLocker recovery key ready." || goto OPT8
call :GUARD "reagentc /boottore, then restart" || goto OPT8
reagentc /boottore
call :RESULT "reagentc boottore"
if errorlevel 1 goto BOOTFAIL
shutdown /r /t 5
call :RESULT "Restart to WinRE"
if errorlevel 1 goto BOOTFAIL
goto BOOTDONE

:BOOT5
call :CONFIRM "Shut down Windows in 5 seconds?" || goto OPT8
call :GUARD "shutdown /s /t 5" || goto OPT8
shutdown /s /t 5
call :RESULT "Shutdown"
if errorlevel 1 goto BOOTFAIL
goto BOOTDONE

:BOOT6
call :CONFIRM "Remove the Safe Mode flag and restore Normal Boot?" || goto OPT8
call :GUARD "bcdedit deletevalue safeboot" || goto OPT8
bcdedit /deletevalue "{current}" safeboot
call :RESULT "bcdedit deletevalue safeboot"
pause
goto OPT8

:BOOT7
call :GUARD "shutdown /a" || goto OPT8
shutdown /a
call :RESULT "Cancel pending shutdown"
pause
goto OPT8

:BOOTDONE
echo The action runs in 5 seconds. Use option 7 here (or run: shutdown /a) to cancel.
pause
goto OPT8

:BOOTFAIL
echo The command failed. Nothing was restarted.
pause
goto OPT8

:: ====================================================================
:: [9] VIRUS SCAN
:: ====================================================================
:OPT9
cls
echo ====================================================================
echo   ANTIVIRUS DETECTION AND SYSTEM SCAN
echo ====================================================================
echo Detecting registered antivirus software...
powershell -NoProfile -Command "$av = @(Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction SilentlyContinue); if ($av.Count -gt 0) { $av | ForEach-Object { Write-Host ('Detected AV: ' + $_.displayName) } } else { Write-Host 'Detected AV: unknown (query returned nothing)' }"
echo.
echo   [1] Quick Scan (Microsoft Defender)
echo   [2] Full Scan (Microsoft Defender)
echo   [3] Windows Defender Offline Scan (reboots PC)
echo   [4] Open Windows Security / Active Antivirus App
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-4/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" goto AV1
if "!sub!"=="2" goto AV2
if "!sub!"=="3" goto AV3
if "!sub!"=="4" goto AV4
echo Invalid choice.
call :PAUSE_SHORT
goto OPT9

:AV1
echo.
call :GUARD "Microsoft Defender Quick Scan" || goto OPT9
powershell -NoProfile -Command "try { Start-MpScan -ScanType QuickScan -ErrorAction Stop; exit 0 } catch { Write-Host $_.Exception.Message; exit 1 }"
call :RESULT "Defender Quick Scan"
pause
goto OPT9

:AV2
echo.
call :CONFIRM "Full Scan can take a long time. Start Microsoft Defender Full Scan?" || goto OPT9
call :GUARD "Microsoft Defender Full Scan" || goto OPT9
powershell -NoProfile -Command "try { Start-MpScan -ScanType FullScan -ErrorAction Stop; exit 0 } catch { Write-Host $_.Exception.Message; exit 1 }"
call :RESULT "Defender Full Scan"
pause
goto OPT9

:AV3
echo.
call :CONFIRM "Offline Scan saves unsaved work and restarts the PC. Continue?" || goto OPT9
call :GUARD "Microsoft Defender Offline Scan (reboot)" || goto OPT9
powershell -NoProfile -Command "try { Start-MpWDOScan -ErrorAction Stop; exit 0 } catch { Write-Host $_.Exception.Message; exit 1 }"
call :RESULT "Defender Offline Scan"
pause
goto OPT9

:AV4
echo.
call :GUARD "Open Windows Security" || goto OPT9
start "" windowsdefender:
call :RESULT "Open Windows Security"
goto OPT9

:: ====================================================================
:: [10] PRINT SPOOLER
:: ====================================================================
:OPT10
cls
echo ====================================================================
echo   PRINT SPOOLER
echo ====================================================================
echo   [1] Restart Print Spooler service
echo   [2] Clear stuck print jobs and restart Print Spooler
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-2/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" goto SPL1
if "!sub!"=="2" goto SPL2
echo Invalid choice.
call :PAUSE_SHORT
goto OPT10

:SPL1
echo.
call :GUARD "Restart Print Spooler" || goto OPT10
net stop spooler >nul 2>&1
net start spooler
call :RESULT "Restart Print Spooler"
pause
goto OPT10

:SPL2
echo.
call :CONFIRM "Clear queued print jobs in System32\spool\PRINTERS and restart Spooler?" || goto OPT10
call :GUARD "Clear print queue and restart Spooler" || goto OPT10
net stop spooler >nul 2>&1
del /Q /F "%SystemRoot%\System32\spool\PRINTERS\*" >nul 2>&1
net start spooler
call :RESULT "Clear print queue and restart Spooler"
pause
goto OPT10

:: ====================================================================
:: [11] RESTART EXPLORER
:: ====================================================================
:OPT11
call :CONFIRM "Restart Windows Explorer (taskbar and open Explorer windows will reset)?" || goto MENU
call :GUARD "Restart explorer.exe" || goto MENU
taskkill /F /IM explorer.exe >nul 2>&1
start "" explorer.exe
call :RESULT "Restart Explorer"
goto MENU

:: ====================================================================
:: [12] SOFTWARE (WINGET / WINUTIL)
:: ====================================================================
:OPT12
cls
echo ====================================================================
echo   SOFTWARE (WINGET / WINUTIL)
echo ====================================================================
echo   [1] Check Winget version and list upgradeable packages
echo   [2] Launch Chris Titus WinUtil (interactive remote script)
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-2/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" goto SW1
if "!sub!"=="2" goto SW2
echo Invalid choice.
call :PAUSE_SHORT
goto OPT12

:SW1
echo.
where winget >nul 2>&1
if errorlevel 1 (
    echo Winget is not installed or not in PATH.
    pause
    goto OPT12
)
call :GUARD "Winget list upgrades" || goto OPT12
winget --version
winget upgrade
call :RESULT "Winget upgrade check"
pause
goto OPT12

:SW2
echo.
call :CONFIRM "This downloads and runs a third-party script from christitus.com. Continue?" || goto OPT12
call :GUARD "Launch WinUtil" || goto OPT12
start "WinUtil" powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://christitus.com/win | iex"
call :RESULT "Launch WinUtil"
goto OPT12

:: ====================================================================
:: [13] RUN SHORTCUTS AND SNAP-INS
:: ====================================================================
:OPT13
cls
echo ====================================================================
echo   RUN SHORTCUTS AND SNAP-INS
echo ====================================================================
echo   [1] Device Manager (devmgmt.msc)
echo   [2] Disk Management (diskmgmt.msc)
echo   [3] Services (services.msc)
echo   [4] Event Viewer (eventvwr.msc)
echo   [5] System Properties (sysdm.cpl)
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-5/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" set "SNAP=devmgmt.msc" & goto SNAP_RUN
if "!sub!"=="2" set "SNAP=diskmgmt.msc" & goto SNAP_RUN
if "!sub!"=="3" set "SNAP=services.msc" & goto SNAP_RUN
if "!sub!"=="4" set "SNAP=eventvwr.msc" & goto SNAP_RUN
if "!sub!"=="5" set "SNAP=sysdm.cpl" & goto SNAP_RUN
echo Invalid choice.
call :PAUSE_SHORT
goto OPT13

:SNAP_RUN
call :GUARD "Open !SNAP!" || goto OPT13
start "" "!SNAP!"
call :RESULT "Open !SNAP!"
goto OPT13

:: ====================================================================
:: [14] MEMORY DIAGNOSTIC
:: ====================================================================
:OPT14
call :CONFIRM "Schedule Windows Memory Diagnostic on next restart (mdsched.exe)?" || goto MENU
call :GUARD "Schedule Windows Memory Diagnostic" || goto MENU
mdsched.exe
call :RESULT "Windows Memory Diagnostic"
goto MENU

:: ====================================================================
:: [15] WINDOWS UPDATE
:: ====================================================================
:OPT15
cls
echo ====================================================================
echo   WINDOWS UPDATE
echo ====================================================================
echo   [1] Open Windows Update settings
echo   [2] Restart Windows Update services (wuauserv, bits, cryptsvc)
echo   [B] Back to main menu
echo ====================================================================
set "sub="
set /p "sub=Select [1-2/B]: "
call :CLEAN sub
if /I "!sub!"=="B" goto MENU
if "!sub!"=="1" goto WU1
if "!sub!"=="2" goto WU2
echo Invalid choice.
call :PAUSE_SHORT
goto OPT15

:WU1
call :GUARD "Open Windows Update settings" || goto OPT15
start "" ms-settings:windowsupdate
call :RESULT "Open Windows Update"
goto OPT15

:WU2
echo.
call :GUARD "Restart Windows Update services" || goto OPT15
net stop wuauserv >nul 2>&1
net stop bits >nul 2>&1
net stop cryptsvc >nul 2>&1
net start cryptsvc
net start bits
net start wuauserv
call :RESULT "Restart Windows Update services"
pause
goto OPT15

:: ====================================================================
:: [16] ACTIVATION INFO
:: ====================================================================
:OPT16
echo.
call :GUARD "Query Windows licensing status" || goto MENU
cscript //nologo "%SystemRoot%\System32\slmgr.vbs" /dli
call :RESULT "Activation info"
pause
goto MENU

:: ====================================================================
:: [17] ADMIN CMD
:: ====================================================================
:OPT17
call :GUARD "Open elevated Command Prompt" || goto MENU
start "Administrator Command Prompt" cmd.exe /k "cd /d \"%~dp0\""
call :RESULT "Open Admin CMD"
goto MENU

:: ====================================================================
:: [18] SYSTEM PROFILE
:: ====================================================================
:OPT18
echo.
call :GUARD "Display hardware and OS summary" || goto MENU
powershell -NoProfile -Command "$cs=Get-CimInstance Win32_ComputerSystem; $os=Get-CimInstance Win32_OperatingSystem; $cpu=Get-CimInstance Win32_Processor | Select-Object -First 1; [PSCustomObject]@{ Computer=$cs.Name; Manufacturer=$cs.Manufacturer; Model=$cs.Model; CPU=$cpu.Name; RAM_GB=[math]::Round($cs.TotalPhysicalMemory/1GB,2); OS=$os.Caption; Build=$os.BuildNumber; LastBoot=$os.LastBootUpTime } | Format-List"
call :RESULT "System Profile"
pause
goto MENU

:: ====================================================================
:: EXIT
:: ====================================================================
:EXIT
call :LOGLINE "Toolkit v!TK_VER! exited."
popd >nul 2>&1
endlocal & exit /b 0
