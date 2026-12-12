; Wobble Wheels Windows installer (release plan, phase R4). Inno Setup 6.
;
; Per-user install to %LOCALAPPDATA%\Programs\Wobble Wheels, so no administrator
; prompt. Start menu shortcut, optional desktop shortcut, an entry in
; Settings > Apps with a working uninstaller, and "Launch Wobble Wheels" ticked
; on the last page. A fixed AppId makes a new version upgrade the old one in
; place. Saved settings and stars live in the user's AppData and survive both
; upgrades and uninstalls.
;
; Built by .github/workflows/windows-installer.yml:
;   ISCC.exe /DAppVersion=0.1.0 /DSourceDir=..\..\export\windows
;            /DOutputDir=..\..\export\installer packaging\windows\wobble-wheels.iss
; Optional: /DIconFile=icon.ico (packaging/windows/icon.ico, made by tools/make_icons.sh).

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\..\export\windows"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\export\installer"
#endif

#define AppName "Wobble Wheels"
#define AppExe "WobbleWheels.exe"
#define AppPublisher "aasimmk"
#define AppUrl "https://github.com/aasimmk/wobble-wheels"

[Setup]
; Never change this GUID: it is how Windows knows a new version replaces the old.
AppId={{6085E2AF-099C-4454-81D6-313D3A785943}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL={#AppUrl}
AppSupportURL={#AppUrl}/issues
AppUpdatesURL={#AppUrl}/releases
VersionInfoVersion={#AppVersion}.0
VersionInfoProductName={#AppName}

; Per-user install: {autopf} resolves to %LOCALAPPDATA%\Programs here.
PrivilegesRequired=lowest
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
UninstallDisplayName={#AppName}
UninstallDisplayIcon={app}\{#AppExe}

ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0

; One page: the shortcut choice and the Install button. No licence, folder,
; Start menu or "ready" pages for a parent to click through.
WizardStyle=modern
WizardSizePercent=120
DisableWelcomePage=yes
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
DisableFinishedPage=no
#ifdef IconFile
SetupIconFile={#IconFile}
#endif

; Close a running copy before upgrading, then start it again if it was open.
CloseApplications=yes
RestartApplications=no

OutputDir={#OutputDir}
OutputBaseFilename=WobbleWheels-{#AppVersion}-windows-setup
Compression=lzma2/max
SolidCompression=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Put Wobble Wheels on the desktop"; GroupDescription: "Shortcuts:"; Flags: unchecked

[Files]
; The export embeds the game data in the .exe, so this is the whole game.
Source: "{#SourceDir}\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\*.dll"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist
Source: "{#SourceDir}\*.pck"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist
; Licence and notices, copied next to the .exe by the release build.
Source: "{#SourceDir}\*.txt"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist
Source: "{#SourceDir}\*.md"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "Launch Wobble Wheels"; Flags: nowait postinstall skipifsilent
