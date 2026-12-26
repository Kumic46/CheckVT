[Setup]
AppName=CheckVT Launcher
AppVersion=1.0.0
DefaultDirName=C:\CheckVT
DefaultGroupName=CheckVT Launcher
OutputDir=E:\CheckVT_Build\Output
OutputBaseFilename=CheckVT_Setup_v1.0.0
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=admin
SignTool=MySignTool2

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "sendtoicon"; Description: "Добавить «CheckVT (карантин)» в меню «Отправить» (ПКМ)"; GroupDescription: "{cm:AdditionalIcons}"

[Dirs]
Name: "{app}\Files"; Permissions: users-full
Name: "{app}\CheckMods"; Permissions: users-full
Name: "{app}\CheckMods\BeamNG"; Permissions: users-full
Name: "{app}\CheckMods\Minecraft"; Permissions: users-full
Name: "{app}\CheckMods\Other"; Permissions: users-full
Name: "{app}\Files"; Permissions: users-full

[Files]
Source: "E:\CheckVT_Build\vt.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "E:\CheckVT_Build\CheckVT_Menu.bat"; DestDir: "{app}"; Flags: ignoreversion
Source: "E:\CheckVT_Build\scan.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "E:\CheckVT_Build\add_files.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "E:\CheckVT_Build\CheckVT_GUI.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "E:\CheckVT_Build\CheckVT_Visual.vbs"; DestDir: "{app}"; Flags: ignoreversion
Source: "E:\CheckVT_Build\7z.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "E:\CheckVT_Build\7z.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "E:\CheckVT_Build\check_mods.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\CheckVT Visual (Оконный режим)"; Filename: "{app}\CheckVT_Visual.vbs"; IconFilename: "{sys}\imageres.dll"; IconIndex: 102
Name: "{group}\CheckVT CLI (Консольное меню)"; Filename: "{app}\CheckVT_Menu.bat"; IconFilename: "{sys}\imageres.dll"; IconIndex: 102
Name: "{autodesktop}\CheckVT Visual"; Filename: "{app}\CheckVT_Visual.vbs"; IconFilename: "{sys}\imageres.dll"; IconIndex: 102; Tasks: desktopicon
Name: "{autodesktop}\CheckVT CLI"; Filename: "{app}\CheckVT_Menu.bat"; IconFilename: "{sys}\imageres.dll"; IconIndex: 102; Tasks: desktopicon
Name: "{usersendto}\CheckVT (карантин)"; Filename: "{app}\Files"; Tasks: sendtoicon

[Run]
Filename: "{app}\CheckVT_Menu.bat"; Description: "Запустить CheckVT Launcher"; Flags: nowait postinstall skipifsilent shellexec

[Code]
var
  ApiKeyPage: TInputQueryWizardPage;

procedure InitializeWizard;
begin
  ApiKeyPage := CreateInputQueryPage(wpSelectTasks,
    'Активация VirusTotal API',
    'Введите API-ключ для работы сканера (как при установке Windows)',
    'Если у вас уже есть бесплатный ключ с virustotal.com — вставьте его ниже.' + #13#10 +
    'Если ключа пока нет ("У меня нет ключа") — просто оставьте поле пустым и нажмите «Далее». Вы сможете ввести ключ позже в меню программы.');
  ApiKeyPage.Add('API-ключ VirusTotal (необязательно):', False);
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  ApiKey: String;
  ResultCode: Integer;
begin
  if CurStep = ssPostInstall then
  begin
    ApiKey := Trim(ApiKeyPage.Values[0]);
    if ApiKey <> '' then
    begin
      Exec(ExpandConstant('{app}\vt.exe'), 'init --apikey ' + ApiKey, ExpandConstant('{app}'), SW_HIDE, ewWaitUntilTerminated, ResultCode);
    end;
  end;
end;

