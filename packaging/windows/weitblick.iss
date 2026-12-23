; Installer for Weitblick on Windows (Inno Setup 6). Compiled by build_installer.ps1, which
; passes AppVersion, NumericVersion, BundleDir, OutputDir and OutputName.
;
; Installs for the current user only, so it needs no administrator rights. Settings and
; statistics in %APPDATA%\Weitblick stay when Weitblick is removed (see README.md).

[Setup]
; Identifies Weitblick for updates and removal; never change it.
AppId={{6A0B7C52-6E0F-4D0B-9C55-3F0C1B8C2E7D}
AppName=Weitblick
AppVersion={#AppVersion}
AppVerName=Weitblick {#AppVersion}
AppPublisher=kvnlnk
AppPublisherURL=https://github.com/kvnlnk/weitblick
VersionInfoVersion={#NumericVersion}
PrivilegesRequired=lowest
DefaultDirName={autopf}\Weitblick
DisableProgramGroupPage=yes
DisableDirPage=auto
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
WizardStyle=modern
SetupIconFile=..\..\assets\icons\app\windows\weitblick.ico
UninstallDisplayIcon={app}\weitblick.exe
UninstallDisplayName=Weitblick
Compression=lzma2/max
SolidCompression=yes
OutputDir={#OutputDir}
OutputBaseFilename={#OutputName}
; The running app is ended through its own --quit (see below), which also removes the tray icon.
CloseApplications=no

[Languages]
Name: "de"; MessagesFile: "compiler:Languages\German.isl"

[InstallDelete]
; Files of the previous version that the new one no longer has.
Type: filesandordirs; Name: "{app}\data"
Type: files; Name: "{app}\*.dll"

[Files]
Source: "{#BundleDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Weitblick"; Filename: "{app}\weitblick.exe"

[Run]
Filename: "{app}\weitblick.exe"; Description: "{cm:LaunchProgram,Weitblick}"; Flags: nowait postinstall

[Code]
const
  RunKey = 'Software\Microsoft\Windows\CurrentVersion\Run';
  ApprovedKey = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run';
  // The name autostart.dart registers.
  RunValue = 'weitblick';

// Ends a running Weitblick and waits for it, so its files can be replaced.
function QuitWeitblick: Boolean;
var
  Exe: String;
  ResultCode: Integer;
begin
  Exe := ExpandConstant('{app}\weitblick.exe');
  Result := not FileExists(Exe) or
    (Exec(Exe, '--quit', '', SW_HIDE, ewWaitUntilTerminated, ResultCode) and (ResultCode = 0));
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  if QuitWeitblick then
    Result := ''
  else
    Result := 'Weitblick läuft noch. Beende es über das Tray-Menü und versuche es noch einmal.';
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Command: String;
begin
  if CurUninstallStep = usUninstall then
  begin
    QuitWeitblick;
    // Only the entry of this installation, not one of a copy unpacked elsewhere.
    if RegQueryStringValue(HKCU, RunKey, RunValue, Command) and
       (CompareText(RemoveQuotes(Command), ExpandConstant('{app}\weitblick.exe')) = 0) then
    begin
      RegDeleteValue(HKCU, RunKey, RunValue);
      RegDeleteValue(HKCU, ApprovedKey, RunValue);
    end;
  end;
end;
