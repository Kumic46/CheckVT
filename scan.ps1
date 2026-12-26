$TargetDir       = Join-Path $PSScriptRoot "Files"
$VtExe           = Join-Path $PSScriptRoot "vt.exe"
$VtBase          = "https://virustotal.com"
$AutoDeleteLimit = 30

if (!(Test-Path $TargetDir)) { New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null }

# --- УМНАЯ РАСПАКОВКА С ЗАЩИТОЙ ОТ ZIP-БОМБ (DeepUnpack v1.1) ---
$Local7z      = Join-Path $PSScriptRoot "7z.exe"
$7zPath       = if (Test-Path $Local7z) { $Local7z } else { "C:\Program Files\7-Zip\7z.exe" }
$Has7z        = Test-Path $7zPath
$MaxDepth     = 3
$MaxUnpackGB  = 5
$MaxFileCount = 5000

for ($Depth = 1; $Depth -le $MaxDepth; $Depth++) {
    $Filter   = if ($Has7z) { @("*.zip", "*.7z", "*.rar", "*.tar", "*.gz") } else { @("*.zip") }
    $Archives = @(Get-ChildItem $TargetDir -Include $Filter -Recurse)
    
    if ($Archives.Count -eq 0) { break }
    Write-Host "[DeepUnpack] Уровень $Depth : найдено архивов ($($Archives.Count) шт.)..." -ForegroundColor Cyan

    foreach ($Arc in $Archives) {
        if ($Has7z) {
            # Разведка до распаковки: проверяем суммарный вес и число файлов внутри
            $ListOut = (& $7zPath l -slt "`"$($Arc.FullName)`"" 2>&1) | Out-String
            if ($ListOut -match "Wrong password|Can not open encrypted") {
                Write-Host "  [!] ТРЕВОГА: Архив $($Arc.Name) защищён паролем! VT не сможет его проверить!" -ForegroundColor Red
                Rename-Item -Path $Arc.FullName -NewName ($Arc.Name + ".LOCKED") -ErrorAction SilentlyContinue
                continue
            }

            $TotalBytes = 0L
            $InnerFiles = 0
            foreach ($Match in [regex]::Matches($ListOut, "(?m)^Size = (\d+)")) {
                $TotalBytes += [long]$Match.Groups[1].Value
                $InnerFiles++
            }
            $SizeGB = [math]::Round($TotalBytes / 1GB, 2)

            if ($SizeGB -gt $MaxUnpackGB -or $InnerFiles -gt $MaxFileCount) {
                Write-Host "  [!] ОБНАРУЖЕНА ZIP-БОМБА: $($Arc.Name) (внутри $SizeGB ГБ / $InnerFiles файлов)! Распаковка заблокирована!" -ForegroundColor Red
                Rename-Item -Path $Arc.FullName -NewName ($Arc.Name + ".BOMB") -ErrorAction SilentlyContinue
                continue
            }
        }

        $DestFolder = Join-Path $Arc.DirectoryName ($Arc.BaseName + "_unpacked")
        if ($Has7z) {
            $Proc = Start-Process -FilePath $7zPath -ArgumentList "x `"$($Arc.FullName)`" -o`"$DestFolder`" -p`"`" -y" -Wait -NoNewWindow -PassThru
            if ($Proc.ExitCode -eq 2) {
                Write-Host "  [!] ТРЕВОГА: Архив $($Arc.Name) защищён паролем! VT не сможет его проверить!" -ForegroundColor Red
                Rename-Item -Path $Arc.FullName -NewName ($Arc.Name + ".LOCKED") -ErrorAction SilentlyContinue
                continue
            }
        } else {
            Expand-Archive -Path $Arc.FullName -DestinationPath $DestFolder -Force
        }
        Remove-Item -Path $Arc.FullName -Force -ErrorAction SilentlyContinue
    }
}

$Files = @(Get-ChildItem $TargetDir -Include *.dll,*.asi,*.exe,*.scr,*.bat,*.cmd,*.ps1,*.vbs,*.js,*.jar,*.com -Recurse)

if ($Files.Count -eq 0) {
    Write-Host "`n[!] В папке Files нет исполняемых файлов для проверки." -ForegroundColor Yellow
    Pause
    exit
}

Write-Host "`nНайдено файлов для проверки: $($Files.Count). Порог автоудаления: $AutoDeleteLimit+ детектов.`n" -ForegroundColor Green

$CleanCount   = 0
$DeletedCount = 0
$MaybeFPList  = @()
$DangerList   = @()

foreach ($File in $Files) {
    Write-Host "--- Проверка: $($File.Name) ---" -ForegroundColor Cyan
    $Hash = (Get-FileHash $File.FullName -Algorithm SHA256).Hash
    
    $OutText = (& $VtExe file $Hash 2>&1) | Out-String
    
    if ($OutText -match "NotFoundError") {
        Write-Host "Файл новый (нет в базе VT). Загружаю на сканирование..." -ForegroundColor Yellow
        & $VtExe scan file $File.FullName --wait | Out-Null
        Start-Sleep -Seconds 5
        $OutText = (& $VtExe file $Hash 2>&1) | Out-String
    }

    if ($OutText -match "last_analysis_stats:[\s\S]*?malicious:\s*(\d+)[\s\S]*?suspicious:\s*(\d+)[\s\S]*?undetected:\s*(\d+)") {
        $Mal  = [int]$Matches[1]
        $Susp = [int]$Matches[2]
        $Und  = [int]$Matches[3]
        $TotalDetects = $Mal + $Susp

        Write-Host "Malicious: $Mal | Suspicious: $Susp | Undetected: $Und"

        if ($TotalDetects -eq 0) {
            $CleanCount++
        }
        elseif ($TotalDetects -le 2) {
            $MaybeFPList += [PSCustomObject]@{ Label = "$($File.Name) (Malicious: $Mal, Suspicious: $Susp)"; Hash = $Hash }
        }
        elseif ($TotalDetects -ge $AutoDeleteLimit) {
            Remove-Item -Path $File.FullName -Force -ErrorAction SilentlyContinue
            $DeletedCount++
            Write-Host "[X] КРИТИЧЕСКАЯ УГРОЗА ($TotalDetects детектов)! Файл автоматически УДАЛЁН с диска." -ForegroundColor Red
            $DangerList += [PSCustomObject]@{ Label = "$($File.Name) (Malicious: $Mal, Suspicious: $Susp) [УДАЛЁН]"; Hash = $Hash }
        }
        else {
            $DangerList += [PSCustomObject]@{ Label = "$($File.Name) (Malicious: $Mal, Suspicious: $Susp)"; Hash = $Hash }
        }
    }
    else {
        $FirstErr = ($OutText -split "`n" | Where-Object { $_.Trim() -ne "" } | Select-Object -First 1)
        Write-Host "[!] Ошибка от VT: $FirstErr" -ForegroundColor Red
    }

    if ($File -ne $Files[-1]) {
        Start-Sleep -Seconds 16
    }
}

# Проверка оставшегося дневного лимита API
$QuotaText = "Неизвестно"
$VtConfig = Join-Path $env:USERPROFILE ".vt.toml"
if (Test-Path $VtConfig) {
    $ConfigText = Get-Content $VtConfig -Raw
    if ($ConfigText -match 'apikey\s*=\s*"([^"]+)"') {
        $ApiKey = $Matches[1]
        try {
            $Headers = @{ "x-apikey" = $ApiKey }
            $UserInfo = Invoke-RestMethod -Uri "$VtBase/api/v3/users/$ApiKey" -Headers $Headers -Method Get -TimeoutSec 5
            $DailyUsed    = [int]$UserInfo.data.attributes.quotas.api_requests_daily.used
            $DailyAllowed = [int]$UserInfo.data.attributes.quotas.api_requests_daily.allowed
            if ($DailyAllowed -gt 0) {
                $DailyLeft = $DailyAllowed - $DailyUsed
                $QuotaText = "$DailyLeft из $DailyAllowed (использовано: $DailyUsed)"
            }
        } catch {}
    }
}

Write-Host "`n================================================================" -ForegroundColor White
Write-Host "                   ИТОГИ ПРОВЕРКИ (v2.0)                        " -ForegroundColor White
Write-Host "================================================================" -ForegroundColor White
Write-Host "Всего проверено файлов:      $($Files.Count)"
Write-Host "Чистых файлов (0 детектов):  $CleanCount" -ForegroundColor Green
Write-Host "Malicious (Maybe FP, 1-2):   $($MaybeFPList.Count)" -ForegroundColor Yellow
Write-Host "Опасных файлов (3+):         $($DangerList.Count) (Автоудалено: $DeletedCount)" -ForegroundColor Red
Write-Host "Остаток лимита VT на день:   $QuotaText" -ForegroundColor Cyan

$SuspiciousObjects = @()

if ($MaybeFPList.Count -gt 0) {
    Write-Host "`n[?] Вероятные ложные срабатывания (Maybe FP):" -ForegroundColor Yellow
    foreach ($Item in $MaybeFPList) {
        Write-Host "  - $($Item.Label)" -ForegroundColor Yellow
        Write-Host "    Ссылка: $VtBase/gui/file/$($Item.Hash)" -ForegroundColor DarkGray
        $SuspiciousObjects += $Item
    }
}

if ($DangerList.Count -gt 0) {
    Write-Host "`n[!] ВНИМАНИЕ! Опасные файлы:" -ForegroundColor Red
    foreach ($Item in $DangerList) {
        Write-Host "  - $($Item.Label)" -ForegroundColor Red
        Write-Host "    Ссылка: $VtBase/gui/file/$($Item.Hash)" -ForegroundColor DarkGray
        $SuspiciousObjects += $Item
    }
}

Write-Host "================================================================" -ForegroundColor White

if ($SuspiciousObjects.Count -gt 0) {
    $Ans = Read-Host "`nОткрыть веб-отчёты для этих файлов в браузере? [Y - да / Enter - нет]"
    if ($Ans -match "^[YyДд]") {
        foreach ($Obj in $SuspiciousObjects) {
            Start-Process "$VtBase/gui/file/$($Obj.Hash)"
        }
    }
}

Pause