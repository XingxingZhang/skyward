#ifndef Version
  #error Pass /DVersion=<game version> to ISCC
#endif
#define NameOfGame "凌空 SKYWARD II"
[Setup]
AppId=XingxingZhang.SkywardII
AppName={#NameOfGame}
AppVersion={#Version}
AppPublisher=XingxingZhang
AppPublisherURL=https://github.com/XingxingZhang/skyward
VersionInfoVersion={#FileVersion}
DefaultDirName={localappdata}\Programs\Skyward II
PrivilegesRequired=lowest
MinVersion=10.0
ArchitecturesAllowed=x64os arm64
ArchitecturesInstallIn64BitMode=x64os arm64
DisableProgramGroupPage=yes
DisableDirPage=auto
DisableWelcomePage=no
DisableReadyPage=yes
WizardStyle=modern
WizardImageFile=cover.bmp
WizardSmallImageFile=mark.bmp
WizardImageStretch=yes
SetupIconFile=Skyward.ico
UninstallDisplayIcon={app}\Skyward-II.exe
OutputDir=..\..\dist
OutputBaseFilename=Skyward-Setup-v{#Version}
Compression=lzma2/normal
SolidCompression=no
RestartApplications=no

[Languages]
Name: "zh"; MessagesFile: "ChineseSimplified.isl"

[Messages]
WelcomeLabel1=欢迎安装凌空 SKYWARD II
WelcomeLabel2=安装向导会为这台电脑选择 x64 或 ARM64 版本。%n%n游戏可离线运行，无需安装 Godot。更新游戏时会保留本机的飞行记录和设置。

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"

[Files]
Source: "..\Skyward-Encoder.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\dist\x64\Skyward-II.exe"; DestDir: "{app}"; Check: not IsArm64; Flags: ignoreversion
Source: "..\..\dist\ARM64\Skyward-II.exe"; DestDir: "{app}"; Check: IsArm64; Flags: ignoreversion
Source: "..\GODOT-LICENSE.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\GODOT-COPYRIGHT.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\OFL-NotoSansSC.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\飞行指南.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\{#NameOfGame}"; Filename: "{app}\Skyward-II.exe"; WorkingDir: "{app}"
Name: "{userdesktop}\{#NameOfGame}"; Filename: "{app}\Skyward-II.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\Skyward-II.exe"; WorkingDir: "{app}"; Description: "启动凌空 SKYWARD II"; Flags: nowait postinstall skipifsilent
