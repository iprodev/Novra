; SPDX-License-Identifier: AGPL-3.0-or-later
;
; Novra's installer for Windows (Inno Setup 6): the app, the engine novrad
; as the system's service (novrad install), and wintun.dll beside it for
; the tunnel device. scripts/windows-release.sh builds what it packs and
; runs it:
;
;   iscc /DVersion=1.2.3 /DArch=x64|arm64 /DSource=<the files> /DOutput=<where> novra.iss
;
; It is not signed: Windows says so before it runs ("More info", then
; "Run anyway").

#ifndef Version
  #define Version "0.0.1"
#endif
#ifndef Source
  #error Source names the directory of the files to pack
#endif
#ifndef Output
  #define Output "."
#endif
#ifndef Arch
  #define Arch "x64"
#endif

[Setup]
AppId={{8C7E2B1A-4F7D-4C5B-9E2A-6E6F7672A001}
AppName=Novra
AppVersion={#Version}
AppVerName=Novra {#Version}
AppPublisher=Hemin Chawroka Yekshava
AppPublisherURL=https://novragate.com
AppSupportURL=https://github.com/iprodev/Novra
AppCopyright=Copyright (C) 2026 Hemin Chawroka Yekshava
VersionInfoVersion={#Version}
DefaultDirName={autopf}\Novra
DisableProgramGroupPage=yes
PrivilegesRequired=admin
#if Arch == "arm64"
ArchitecturesAllowed=arm64
ArchitecturesInstallIn64BitMode=arm64
#else
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
#endif
; Windows 10 1809 or later: the control socket and Wintun need it.
MinVersion=10.0.17763
OutputDir={#Output}
OutputBaseFilename=Novra-windows-{#Arch}-setup
SetupIconFile={#SourcePath}\..\..\app\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\Novra.exe
UninstallDisplayName=Novra
LicenseFile={#Source}\LICENSE.txt
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "ru"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "tr"; MessagesFile: "compiler:Languages\Turkish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#Source}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Novra"; Filename: "{app}\Novra.exe"
Name: "{autodesktop}\Novra"; Filename: "{app}\Novra.exe"; Tasks: desktopicon

[Registry]
; novra:// links open in the app.
Root: HKCR; Subkey: "novra"; ValueType: string; ValueName: ""; ValueData: "URL:Novra"; Flags: uninsdeletekey
Root: HKCR; Subkey: "novra"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""
Root: HKCR; Subkey: "novra\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: """{app}\Novra.exe"",0"
Root: HKCR; Subkey: "novra\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\Novra.exe"" ""%1"""

[Run]
; The engine as the system's service, started now and with Windows.
Filename: "{app}\novrad.exe"; Parameters: "install"; StatusMsg: "Novra engine..."; Flags: runhidden waituntilterminated
Filename: "{app}\Novra.exe"; Description: "{cm:LaunchProgram,Novra}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
; The service goes; the profiles and settings stay in C:\ProgramData\Novra.
Filename: "{app}\novrad.exe"; Parameters: "uninstall"; Flags: runhidden waituntilterminated; RunOnceId: "NovraEngine"

[Code]
// The engine of an install before is stopped, so that its files can be
// replaced; novrad install starts it again.
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Code: Integer;
begin
  if FileExists(ExpandConstant('{app}\novrad.exe')) then
    Exec(ExpandConstant('{sys}\net.exe'), 'stop Novra', '', SW_HIDE, ewWaitUntilTerminated, Code);
  Result := '';
end;
