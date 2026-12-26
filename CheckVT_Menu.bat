@echo off
chcp 65001 >nul
title CheckVT Launcher :: v2.0
mode con: cols=78 lines=32
color 0B
set "APP_DIR=%~dp0"

:MENU
cls
echo.
echo   ██████╗██╗  ██╗███████╗ ██████╗██╗  ██╗    ██╗   ██╗████████╗
echo  ██╔════╝██║  ██║██╔════╝██╔════╝██║ ██╔╝    ██║   ██║╚══██╔══╝
echo  ██║     ███████║█████╗  ██║     █████╔╝     ██║   ██║   ██║   
echo  ██║     ██╔══██║██╔══╝  ██║     ██╔═██╗     ╚██╗ ██╔╝   ██║   
echo  ╚██████╗██║  ██║███████╗╚██████╗██║  ██╗     ╚████╔╝    ██║   
echo   ╚═════╝╚═╝  ╚═╝╚══════╝ ╚═════╝╚═╝  ╚═╝      ╚═══╝     ╚═╝   
echo  ========================================================================
echo                       УТИЛИТА ПРОВЕРКИ ФАЙЛОВ VIRUSTOTAL
echo  ========================================================================
echo.
echo    [1] Запустить проверку (папка Files + авто-ZIP)
echo    [2] Выбрать и добавить файлы (через окно проводника)
echo    [3] Открыть папку Files вручную
echo    [4] Очистить папку Files (удалить всё внутри)
echo    [5] Проверить статус VPN / доступ к VirusTotal
echo    [6] Ввести / сменить API-ключ VirusTotal
echo    [7] CheckMods :: Проверка модов (BeamNG / Minecraft) [v3.0 Soon]
echo    [0] Выход
echo.
echo  ========================================================================
set /p choice="  Введите номер пункта [0-6]: "

if "%choice%"=="1" goto SCAN
if "%choice%"=="2" goto ADD_FILES
if "%choice%"=="3" goto OPEN_DIR
if "%choice%"=="4" goto CLEAN
if "%choice%"=="5" goto PING_VT
if "%choice%"=="6" goto SET_KEY
if "%choice%"=="7" goto CHECK_MODS
if "%choice%"=="0" exit
goto MENU

:SCAN
cls
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%APP_DIR%scan.ps1"
goto MENU

:ADD_FILES
cls
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%APP_DIR%add_files.ps1"
goto MENU

:OPEN_DIR
if not exist "%APP_DIR%Files" mkdir "%APP_DIR%Files"
start "" "%APP_DIR%Files"
goto MENU

:CLEAN
cls
echo Очистка папки Files...
powershell.exe -NoProfile -Command "Remove-Item -Path '%APP_DIR%Files\*' -Recurse -Force -ErrorAction SilentlyContinue"
echo [OK] Папка успешно очищена!
timeout /t 2 >nul
goto MENU

:PING_VT
cls
echo Проверка соединения с VirusTotal...
powershell.exe -NoProfile -Command "try { $r = Invoke-WebRequest -Uri 'https://virustotal.com' -TimeoutSec 5 -UseBasicParsing; Write-Host '[OK] Сервер живой! Статус: HTTP' $r.StatusCode 'OK' -ForegroundColor Green } catch { Write-Host '[!] Нет доступа к VirusTotal. Включите VPN!' -ForegroundColor Red }"
echo.
pause
goto MENU

:SET_KEY
cls
echo ================================================================
echo               НАСТРОЙКА API-КЛЮЧА VIRUSTOTAL
echo ================================================================
echo.
set /p user_key="  Вставьте ваш API-ключ (или Enter для отмены): "
if "%user_key%"=="" goto MENU
"%APP_DIR%vt.exe" init --apikey %user_key%
echo.
echo [OK] API-ключ успешно сохранён!
timeout /t 2 >nul
goto MENU

:CHECK_MODS
cls
echo ========================================================================
echo                  CHECK-MODS :: УМНАЯ ПРОВЕРКА МОДОВ
echo ========================================================================
echo.
echo    [1] BeamNG.drive (папка CheckMods\BeamNG)
echo    [2] Minecraft    (папка CheckMods\Minecraft)
echo    [3] Открыть папку CheckMods
echo    [0] Назад в главное меню
echo.
set /p mod_choice="  Выберите игру [0-3]: "

if "%mod_choice%"=="1" goto MOD_BEAMNG
if "%mod_choice%"=="2" goto MOD_MC
if "%mod_choice%"=="3" goto MOD_OPEN
if "%mod_choice%"=="0" goto MENU
goto CHECK_MODS

:MOD_BEAMNG
cls
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%APP_DIR%check_mods.ps1" -GameMode BeamNG
pause
goto CHECK_MODS

:MOD_MC
cls
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%APP_DIR%check_mods.ps1" -GameMode Minecraft
pause
goto CHECK_MODS

:MOD_OPEN
if not exist "%APP_DIR%CheckMods" mkdir "%APP_DIR%CheckMods"
start "" "%APP_DIR%CheckMods"
goto CHECK_MODS
