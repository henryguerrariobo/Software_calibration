; Inno Setup Script - Software Calibration (UAS Systems)
; Requiere: Inno Setup 6.x

#define AppName "Software Calibration"
#define AppPublisher "Installer"
#define AppVersion "1.0.1"

[Setup]
AppId={{D4BEF7B2-8E9D-4B8A-A9B8-3E8D2F8B2C4A}}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={autopf32}\UAS Systems\Software Calibration
DefaultGroupName=UAS Systems
DisableProgramGroupPage=yes
OutputDir=Output
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
SetupIconFile=..\..\App\SoftwareCalibration.ico
UninstallDisplayIcon={app}\SoftwareCalibration.ico
OutputBaseFilename=SoftwareCalibration_Setup_1.0.1


[Files]
Source: "..\..\App\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs


[Icons]
Name: "{commondesktop}\Software Calibration"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ""{app}\SoftwareCalibrationGUI.ps1"""; WorkingDir: "{app}"; IconFilename: "{app}\SoftwareCalibration.ico"
Name: "{group}\Software Calibration"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ""{app}\SoftwareCalibrationGUI.ps1"""; WorkingDir: "{app}"; IconFilename: "{app}\SoftwareCalibration.ico"

[Run]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ""{app}\SoftwareCalibrationGUI.ps1"""; Description: "Abrir Software Calibration"; Flags: nowait postinstall skipifsilent

