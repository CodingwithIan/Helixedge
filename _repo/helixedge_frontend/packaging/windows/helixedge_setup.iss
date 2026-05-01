; ==============================================================================
; HelixEdge Windows Installer Script — Inno Setup
;
; Prerequisites:
;   1. Build: flutter build windows --release
;   2. Install Inno Setup: https://jrsoftware.org/isdl.php
;   3. Compile: iscc packaging/windows/helixedge_setup.iss
;
; Output:
;   dist/HelixEdge_Setup_1.0.0.exe
; ==============================================================================

#define MyAppName "HelixEdge"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "HelixEdge Team"
#define MyAppURL "https://helixedge.io"
#define MyAppExeName "helixedge_frontend.exe"
#define BuildDir "..\..\build\windows\x64\runner\Release"

[Setup]
AppId={{A7B2C9D4-E5F6-4A3B-8C1D-2E3F4A5B6C7D}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
LicenseFile=
OutputDir=..\..\dist
OutputBaseFilename=HelixEdge_Setup_{#MyAppVersion}
SetupIconFile=
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
DisableProgramGroupPage=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
; Main executable and all DLLs from the Flutter build
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\Uninstall {#MyAppName}"; Filename: "{uninstallexe}"

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: filesandordirs; Name: "{localappdata}\HelixEdge"

[Code]
procedure InitializeWizard();
begin
  WizardForm.WelcomeLabel2.Caption :=
    'HelixEdge: Offline Multiplexed Genomic Surveillance System' + #13#10 + #13#10 +
    'This will install HelixEdge v' + '{#MyAppVersion}' + ' on your computer.' + #13#10 + #13#10 +
    'HelixEdge is a clinical-grade genomic analysis platform designed for ' +
    'edge deployment in resource-constrained environments. It processes ' +
    'multiplexed nanopore sequencing data for rapid pathogen identification ' +
    'and antimicrobial resistance profiling.' + #13#10 + #13#10 +
    'It is recommended that you close all other applications before continuing.';
end;
