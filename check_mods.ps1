param(
    [ValidateSet("BeamNG", "Minecraft", "Other")]
    [string]$GameMode = "BeamNG",
    [switch]$NoPause
)

$AppDir   = $PSScriptRoot
$ModsRoot = Join-Path $AppDir "CheckMods"
$Target   = Join-Path $ModsRoot $GameMode
$VtExe    = Join-Path $AppDir "vt.exe"
$Local7z  = Join-Path $AppDir "7z.exe"
$7zPath   = if (Test-Path $Local7z) { $Local7z } else { "C:\Program Files\7-Zip\7z.exe" }

if (!(Test-Path $Target)) { New-Item -ItemType Directory -Path $Target -Force | Out-Null }

Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "          CHECK-MODS :: УМНЫЙ АНАЛИЗАТОР ($GameMode)" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan

$Items = @(Get-ChildItem $Target -File)
if ($Items.Count -eq 0) {
    Write-Host "`n[!] Папка CheckMods\$GameMode пуста. Закиньте туда архивы или моды!" -ForegroundColor Yellow
    Pause
    exit
}

$TempWork = Join-Path $env:TEMP ("CheckMods_" + [guid]::NewGuid().ToString().Substring(0,8))
New-Item -ItemType Directory -Path $TempWork -Force | Out-Null

foreach ($Mod in $Items) {
    Write-Host "`n>>> Анализ мода: $($Mod.Name) <<<" -ForegroundColor White
    $ExtractDir = Join-Path $TempWork $Mod.BaseName
    New-Item -ItemType Directory -Path $ExtractDir -Force | Out-Null

    # Распаковка архива / jar через 7-Zip
    if (Test-Path $7zPath) {
        Start-Process -FilePath $7zPath -ArgumentList "x `"$($Mod.FullName)`" -o`"$ExtractDir`" -p`"`" -y" -Wait -NoNewWindow
    } elseif ($Mod.Extension -in ".zip", ".jar") {
        Expand-Archive -Path $Mod.FullName -DestinationPath $ExtractDir -Force
    }

    # --- ВЕТКА 1: BEAMNG.DRIVE ---
    if ($GameMode -eq "BeamNG") {
        # 1. Проверка структуры папок
        $HasVehicles = Test-Path (Join-Path $ExtractDir "vehicles")
        $HasLevels   = Test-Path (Join-Path $ExtractDir "levels")
        if ($HasVehicles -or $HasLevels) {
            Write-Host "  [OK] Структура архива правильная (найдены vehicles/ или levels/)." -ForegroundColor Green
        } else {
            Write-Host "  [?] ВНИМАНИЕ: В корне архива нет папок vehicles/ или levels/. Возможно, мод битый или запакован в лишнюю папку!" -ForegroundColor Yellow
        }

        # 2. Поиск скрытых исполняемых файлов
        $BadBins = @(Get-ChildItem $ExtractDir -Include *.exe,*.dll,*.bat,*.cmd,*.ps1,*.vbs,*.scr -Recurse)
        if ($BadBins.Count -gt 0) {
            Write-Host "  [!] ТРЕВОГА: Внутри мода найдены исполняемые файлы ($($BadBins.Count) шт.):" -ForegroundColor Red
            foreach ($B in $BadBins) {
                Write-Host "      - $($B.Name) -> отправляю в VirusTotal..." -ForegroundColor Red
                $Hash = (Get-FileHash $B.FullName -Algorithm SHA256).Hash
                & $VtExe file $Hash
            }
        } else {
            Write-Host "  [OK] Скрытых .exe / .dll / .bat файлов внутри не обнаружено." -ForegroundColor Green
        }

        # 3. Проверка .lua скриптов на опасные команды
        $LuaFiles = @(Get-ChildItem $ExtractDir -Filter *.lua -Recurse)
        $SuspLua  = @()
        foreach ($Lua in $LuaFiles) {
            $Code = Get-Content $Lua.FullName -Raw -ErrorAction SilentlyContinue
            if ($Code -match "(os\.execute|io\.popen|ffi\.load|https?://)") {
                $SuspLua += "$($Lua.Name) (найден вызов: $($Matches[1]))"
            }
        }
        if ($SuspLua.Count -gt 0) {
            Write-Host "  [!] ВНИМАНИЕ: Подозрительные вызовы в .lua скриптах:" -ForegroundColor Yellow
            foreach ($S in $SuspLua) { Write-Host "      - $S" -ForegroundColor Yellow }
        } else {
            Write-Host "  [OK] Проверено .lua файлов: $($LuaFiles.Count) — опасных вызовов нет." -ForegroundColor Green
        }
    }

    # --- ВЕТКА 2: MINECRAFT ---
    elseif ($GameMode -eq "Minecraft") {
               # 1. Чтение манифеста Fabric / Forge (включая старый mcmod.info для 1.12.2)
        $FabricJson = Get-ChildItem $ExtractDir -Filter "fabric.mod.json" -Recurse | Select-Object -First 1
        $ForgeToml  = Get-ChildItem $ExtractDir -Filter "mods.toml" -Recurse | Select-Object -First 1
        $LegacyInfo = Get-ChildItem $ExtractDir -Filter "mcmod.info" -Recurse | Select-Object -First 1

        if ($FabricJson) {
            try {
                $Meta = Get-Content $FabricJson.FullName -Raw | ConvertFrom-Json
                Write-Host "  [i] Загрузчик: Fabric | Мод: $($Meta.name) (v$($Meta.version)) | MC: $($Meta.depends.minecraft)" -ForegroundColor Cyan
            } catch {}
        } elseif ($ForgeToml) {
            Write-Host "  [i] Загрузчик: Forge / NeoForge 1.13+ (найден mods.toml)" -ForegroundColor Cyan
        } elseif ($LegacyInfo) {
            try {
                $LegacyData = Get-Content $LegacyInfo.FullName -Raw | ConvertFrom-Json
                $ModItem = if ($LegacyData.modList) { $LegacyData.modList[0] } else { $LegacyData[0] }
                Write-Host "  [i] Загрузчик: Forge (Legacy) | Мод: $($ModItem.name) (v$($ModItem.version)) | MC: $($ModItem.mcversion)" -ForegroundColor Cyan
            } catch {
                Write-Host "  [i] Загрузчик: Forge (Legacy, найден mcmod.info)" -ForegroundColor Cyan
            }
        } else {
            Write-Host "  [?] Манифест Fabric/Forge не найден (возможно, это шейдер, датапак или OptiFine)." -ForegroundColor Yellow
        }

        # 2. Поиск Discord-вебхуков и скрытых .exe внутри .jar
        $AllInner = @(Get-ChildItem $ExtractDir -File -Recurse)
        $WebhookFound = $false
        foreach ($F in $AllInner) {
            if ($F.Extension -in ".exe", ".dll", ".bat", ".ps1") {
                Write-Host "  [!] ТРЕВОГА: Внутри .jar найден исполняемый файл: $($F.Name)!" -ForegroundColor Red
            }
            if ($F.Extension -in ".class", ".json", ".txt", ".yml", ".properties") {
                $RawBytes = [System.IO.File]::ReadAllText($F.FullName)
                if ($RawBytes -match "discord\.com/api/webhooks") {
                    $WebhookFound = $true
                }
            }
        }
        if ($WebhookFound) {
            Write-Host "  [!] КРИТИЧЕСКАЯ УГРОЗА: Внутри мода обнаружен Discord Webhook (признак стиллера сессий)!" -ForegroundColor Red
        } else {
            Write-Host "  [OK] Вебхуков Discord и скрытых .exe внутри .jar не найдено." -ForegroundColor Green
        }

        # 3. Проверка самого .jar в VirusTotal по хэшу
        Write-Host "  [i] Проверка хэша $($Mod.Name) в VirusTotal..." -ForegroundColor Cyan
        $Hash = (Get-FileHash $Mod.FullName -Algorithm SHA256).Hash
        $VtOut = (& $VtExe file $Hash 2>&1) | Out-String
        if ($VtOut -match "last_analysis_stats:[\s\S]*?malicious:\s*(\d+)[\s\S]*?suspicious:\s*(\d+)[\s\S]*?undetected:\s*(\d+)") {
            Write-Host "  [VT] Malicious: $($Matches[1]) | Suspicious: $($Matches[2]) | Undetected: $($Matches[3])" -ForegroundColor Green
        } elseif ($VtOut -match "NotFoundError") {
            Write-Host "  [VT] Файла ещё нет в базе VirusTotal (можно прогнать через основной сканер Files)." -ForegroundColor Yellow
        }
    }
}

Remove-Item -Path $TempWork -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "`n================================================================" -ForegroundColor Cyan
Write-Host "Проверка модов завершена!" -ForegroundColor Green
if (-not $NoPause) { Pause }
