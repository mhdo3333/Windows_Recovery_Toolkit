# Windows_Recovery_Toolkit
Windows Recovery Repair Toolkit
A menu-driven repair and diagnostics toolkit for Windows 8 / 8.1 / 10 / 11, written as a single batch file (with PowerShell for a few tasks). It brings the usual recovery tools (SFC, DISM, CHKDSK, network resets, restore points, boot options and more) into one place, with logging and a preview mode.
Author: M.gelany  Version: 3.0
> **Status:** The script was reviewed and checked for syntax and label consistency, but it has not been tested on every Windows version. Try it in a virtual machine first, create a restore point before running repairs, and open an issue if something misbehaves.
---
Features
Menu	What it does
1. System Repair	Full Repair (DISM, then SFC, then CHKDSK), DISM scan and restore, SFC scan and verify, component cleanup
2. Diagnostics / Reports	System info, drive and volume health, WinRE status, battery and energy reports, Visual C++ list, open or zip the reports folder
3. Network Repair	Flush DNS, reset Winsock and TCP/IP, release/renew IP, restart adapters, full network reset
4. Network Diagnostics	Continuous ping, custom ping, traceroute, DNS lookup, save test results, combined network log
5. Wi-Fi and DNS	Wi-Fi repair, export saved Wi-Fi passwords, DNS switcher (Cloudflare, Google, Quad9, DHCP)
6. Disk and Cleanup	CHKDSK a drive, optimize/defrag, clean Temp and Prefetch, reset Microsoft Store cache
7. Restore Points	Open System Restore, create a restore point
8. Boot and Power	Advanced Startup, restart, Safe Mode, boot to WinRE, shutdown, restore normal boot, cancel pending restart
9. Virus Scan	Detect antivirus, Defender quick, full and offline scans
10. Print Spooler	Stop the spooler, clear the queue, restart it
11. Restart Explorer	Restart the Windows shell
12. Software	Chris Titus WinUtil, winget install/search, winget upgrade all
13. Run Shortcuts	35 admin tools and snap-ins (services, regedit, Device Manager, Task Manager and more)
14. Memory Diagnostic	Launch Windows Memory Diagnostic
15. Windows Update	Open Windows Update
16. Activation Info	View license status, install a key, activate
17. Admin CMD	Open an administrator command prompt
18. System Profile	OS, CPU, RAM and storage summary
Extras: Dry-Run mode (`D`) to preview actions without changing anything, an audit log (`L`), and automatic result checking (`[OK]` / `[FAILED]`) for every command.
Requirements
Windows 8, 8.1, 10 or 11
PowerShell 3.0 or later (built in on supported Windows versions)
Administrator rights (the script asks for elevation automatically)
Internet access for DISM RestoreHealth (unless you have a local source), winget and WinUtil
Usage
Download `Windows_Recovery_Toolkit_v3.bat`.
Double-click it, or right-click and choose Run as administrator.
Pick a menu number. Submenus have a `B` option to go back.
If you edit the file, save it as ANSI or UTF-8 without BOM, with CRLF line endings.
Dry-Run mode
Press `D` in the main menu to switch it on. Actions that change the system or write files then print what they would do and do nothing. Read-only views still run.
Output
Everything is saved to a `Windows_Recovery_Reports` folder on your Desktop (the real Desktop path, including OneDrive-redirected ones):
`Toolkit_Audit.log`: every action and its result
`SystemInfo.txt`, `BatteryReport.html`, `PerformanceReport.html`
`DISM.log`, `tcpip_reset.log`
Network test files and, if you use them, Wi-Fi exports
Safety notes
Wi-Fi password export writes passwords in plain text to the reports folder. Delete the files afterwards, and avoid sharing the zipped reports folder. The toolkit warns you before both.
WinUtil downloads and runs a script from the internet with administrator rights. Only use it if you trust the source.
Safe Mode and WinRE restarts change boot settings. If BitLocker is on, have your recovery key ready. Use Boot and Power, option 6 to remove the Safe Mode flag.
Temp and Prefetch cleanup deletes files. The toolkit checks the Temp path before deleting.
Network resets disconnect you briefly, and Winsock/TCP/IP resets need a restart.
Use the Activation menu only with product keys you are licensed to use.
Notes
Some Windows features are not available everywhere: `gpedit.msc` and `secpol.msc` need Pro or higher, `winget` needs Windows 10 1809+ or Windows 11, and Steps Recorder is removed on some newer Windows 11 builds. The toolkit tells you when something is missing.
Network adapter, Wi-Fi and DNS tasks use PowerShell cmdlets, so they work on any Windows display language.
Contributing
Issues and pull requests are welcome. When reporting a problem, please include your Windows version and build, the menu option you used, and the relevant lines from `Toolkit_Audit.log`.
License
Add a license file of your choice (for example MIT) before publishing.
Credits
Original toolkit by M.gelany. Version 3.0 merges the original v2.7 features with a review pass that fixed syntax, compatibility and reliability issues.
