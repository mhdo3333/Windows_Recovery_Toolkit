# Windows_Recovery_Toolkit
Project Brief: Windows Recovery Repair Toolkit
Repository "About" text (350 characters max)
Menu-driven Windows repair toolkit in one batch file: SFC, DISM, CHKDSK, network and Wi-Fi fixes, restore points, boot options, reports and an audit log, with a Dry-Run preview mode. Works on Windows 8 / 8.1 / 10 / 11.
Suggested topics
`windows` `batch-script` `powershell` `windows-repair` `sfc` `dism` `chkdsk` `troubleshooting` `sysadmin-tools` `windows-10` `windows-11`
One-paragraph summary
The Windows Recovery Repair Toolkit puts the common Windows repair and diagnostic commands behind a single menu. It runs as one `.bat` file, asks for administrator rights automatically, and saves reports and an audit log to a folder on the Desktop. Every command result is checked and shown as `[OK]` or `[FAILED]`, and a Dry-Run mode previews what an action would do without changing anything.
Key facts
	
Name	Windows Recovery Repair Toolkit
Version	3.0
Author	M.gelany
Type	Windows batch script (uses PowerShell for some tasks)
Platforms	Windows 8, 8.1, 10, 11
Requirements	PowerShell 3.0+, administrator rights
Main file	`Windows_Recovery_Toolkit_v3.bat`
Output	`Windows_Recovery_Reports` folder on the Desktop
Highlights
18 grouped menus covering repair, diagnostics, networking, Wi-Fi/DNS, disk cleanup, restore points, boot and power, antivirus, software and admin shortcuts
Recommended repair order built in: DISM, then SFC, then CHKDSK
Dry-Run mode and a viewable audit log
Input validation on hosts, drive letters, package IDs and product keys
Network, Wi-Fi and DNS tools work on any Windows display language
Warnings before risky actions (plain-text Wi-Fi export, WinUtil download, Safe Mode with BitLocker, file deletion)
Suggested repository layout
```
/
├── Windows_Recovery_Toolkit_v3.bat
├── README.md
└── LICENSE
```
Suggested first release notes (v3.0)
Merged the original v2.7 feature set with a full review pass
Fixed syntax and quoting problems, the elevation check, Windows 11 detection and cleanup paths
Replaced language-dependent parsing with PowerShell cmdlets
Added Dry-Run gating for all system changes, a unified audit log, and BitLocker warnings
Reduced the 58 flat options to 18 grouped menus with no loss of features
Status note for the repository
Reviewed for syntax and label consistency; not yet tested on every Windows version. Testing in a virtual machine first is recommended, and issue reports are welcome.
