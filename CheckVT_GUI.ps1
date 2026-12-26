Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$AppDir          = $PSScriptRoot
$TargetDir       = Join-Path $AppDir "Files"
$VtExe           = Join-Path $AppDir "vt.exe"
$VtBase          = "https://virustotal.com"
$AutoDeleteLimit = 30

if (!(Test-Path $TargetDir)) { New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null }

# Настройка главного окна
$Form = New-Object System.Windows.Forms.Form
$Form.Text = "CheckVT Visual v2.0 :: Проверка и автоудаление угроз"
$Form.Size = New-Object System.Drawing.Size(620, 585)
$Form.StartPosition = "CenterScreen"
$Form.BackColor = [System.Drawing.Color]::FromArgb(24, 24, 28)
$Form.ForeColor = [System.Drawing.Color]::White
$Form.FormBorderStyle = "FixedSingle"
$Form.MaximizeBox = $false

# Заголовок
$Title = New-Object System.Windows.Forms.Label
$Title.Text = "CHECK-VT v2.0 :: СКАНЕР И УДАЛЯТОР УГРОЗ"
$Title.Font = New-Object System.Drawing.Font("Segoe UI", 13, [System.Drawing.FontStyle]::Bold)
$Title.ForeColor = [System.Drawing.Color]::FromArgb(0, 210, 211)
$Title.Location = New-Object System.Drawing.Point(20, 15)
$Title.AutoSize = $true
$Form.Controls.Add($Title)

# Поле вывода логов
$LogBox = New-Object System.Windows.Forms.TextBox
$LogBox.Multiline = $true
$LogBox.ReadOnly = $true
$LogBox.ScrollBars = "Vertical"
$LogBox.BackColor = [System.Drawing.Color]::FromArgb(15, 15, 18)
$LogBox.ForeColor = [System.Drawing.Color]::FromArgb(220, 220, 220)
$LogBox.Font = New-Object System.Drawing.Font("Consolas", 10)
$LogBox.Location = New-Object System.Drawing.Point(20, 115)
$LogBox.Size = New-Object System.Drawing.Size(565, 275)
$Form.Controls.Add($LogBox)

function Write-Log($Text) {
    $LogBox.AppendText("$Text`r`n")
    [System.Windows.Forms.Application]::DoEvents()
}

# Функция создания кнопок
function New-Btn($Text, $X, $Y, $W, $Color) {
    $Btn = New-Object System.Windows.Forms.Button
    $Btn.Text = $Text
    $Btn.Location = New-Object System.Drawing.Point($X, $Y)
    $Btn.Size = New-Object System.Drawing.Size($W, 42)
    $Btn.FlatStyle = "Flat"
    $Btn.FlatAppearance.BorderSize = 0
    $Btn.BackColor = $Color
    $Btn.ForeColor = [System.Drawing.Color]::White
    $Btn.Font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)
    $Form.Controls.Add($Btn)
    return $Btn
}

$BtnAdd   = New-Btn "+ Добавить файлы" 20 55 175 ([System.Drawing.Color]::FromArgb(46, 134, 222))
$BtnScan  = New-Btn "▶ Начать проверку" 205 55 185 ([System.Drawing.Color]::FromArgb(16, 172, 132))
$BtnClean = New-Btn "🗑 Очистить Files" 400 55 185 ([System.Drawing.Color]::FromArgb(238, 82, 83))

$BtnVpn   = New-Btn "Проверить доступ к VT (VPN)" 20 400 275 ([System.Drawing.Color]::FromArgb(52, 73, 94))
$BtnDir   = New-Btn "Открыть папку Files" 310 400 275 ([System.Drawing.Color]::FromArgb(52, 73, 94))
$BtnKey   = New-Btn "🔑 Ввести / сменить API-ключ VirusTotal" 20 448 565 ([System.Drawing.Color]::FromArgb(142, 68, 173))

# Событие: Ввод API-ключа
$BtnKey.Add_Click({
    $KeyForm = New-Object System.Windows.Forms.Form
    $KeyForm.Text = "Настройка API-ключа"
    $KeyForm.Size = New-Object System.Drawing.Size(440, 175)
    $KeyForm.StartPosition = "CenterParent"
    $KeyForm.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 36)
    $KeyForm.ForeColor = [System.Drawing.Color]::White
    $KeyForm.FormBorderStyle = "FixedDialog"
    $KeyForm.MaximizeBox = $false; $KeyForm.MinimizeBox = $false

    $Lbl = New-Object System.Windows.Forms.Label
    $Lbl.Text = "Вставьте ваш API-ключ из профиля virustotal.com:"
    $Lbl.Location = New-Object System.Drawing.Point(15, 15)
    $Lbl.AutoSize = $true
    $KeyForm.Controls.Add($Lbl)

    $TxtKey = New-Object System.Windows.Forms.TextBox
    $TxtKey.Location = New-Object System.Drawing.Point(15, 42)
    $TxtKey.Size = New-Object System.Drawing.Size(395, 25)
    $TxtKey.BackColor = [System.Drawing.Color]::FromArgb(15, 15, 18)
    $TxtKey.ForeColor = [System.Drawing.Color]::Cyan
    $TxtKey.Font = New-Object System.Drawing.Font("Consolas", 10)
    $KeyForm.Controls.Add($TxtKey)

    $BtnSave = New-Object System.Windows.Forms.Button
    $BtnSave.Text = "Сохранить ключ"
    $BtnSave.Location = New-Object System.Drawing.Point(15, 82)
    $BtnSave.Size = New-Object System.Drawing.Size(180, 35)
    $BtnSave.FlatStyle = "Flat"; $BtnSave.FlatAppearance.BorderSize = 0
    $BtnSave.BackColor = [System.Drawing.Color]::FromArgb(16, 172, 132)
    $BtnSave.Add_Click({
        $CleanKey = $TxtKey.Text.Trim()
        if ($CleanKey -ne "") {
            & $VtExe init --apikey $CleanKey | Out-Null
            Write-Log "[OK] Новый API-ключ VirusTotal успешно сохранён!"
            $KeyForm.Close()
        }
    })
    $KeyForm.Controls.Add($BtnSave)

    $BtnGet = New-Object System.Windows.Forms.Button
    $BtnGet.Text = "Где взять ключ?"
    $BtnGet.Location = New-Object System.Drawing.Point(210, 82)
    $BtnGet.Size = New-Object System.Drawing.Size(200, 35)
    $BtnGet.FlatStyle = "Flat"; $BtnGet.FlatAppearance.BorderSize = 0
    $BtnGet.BackColor = [System.Drawing.Color]::FromArgb(52, 73, 94)
    $BtnGet.Add_Click({ Start-Process "$VtBase/gui/join-us" })
    $KeyForm.Controls.Add($BtnGet)

    [void]$KeyForm.ShowDialog()
})

# Событие: Добавить файлы
$BtnAdd.Add_Click({
    $Dialog = New-Object System.Windows.Forms.OpenFileDialog
    $Dialog.Multiselect = $true
    $Dialog.InitialDirectory = [Environment]::GetFolderPath("UserProfile") + "\Downloads"
    $Dialog.Filter = "Все поддерживаемые (*.zip;*.7z;*.rar;*.tar;*.gz;*.dll;*.exe;*.asi;*.bat;*.ps1;*.jar)|*.zip;*.7z;*.rar;*.tar;*.gz;*.dll;*.exe;*.asi;*.bat;*.ps1;*.jar|Все файлы (*.*)|*.*"
    if ($Dialog.ShowDialog() -eq "OK") {
        foreach ($F in $Dialog.FileNames) {
            Copy-Item -Path $F -Destination $TargetDir -Force
            Write-Log "[+] Добавлен: $(Split-Path $F -Leaf)"
        }
    }
})

# Событие: Очистить
$BtnClean.Add_Click({
    Remove-Item -Path "$TargetDir\*" -Recurse -Force -ErrorAction SilentlyContinue
    $LogBox.Clear()
    Write-Log "[OK] Папка Files полностью очищена."
})

# Событие: Открыть папку
$BtnDir.Add_Click({ Start-Process $TargetDir })

# Событие: Проверка VPN
$BtnVpn.Add_Click({
    Write-Log "`r`nПроверка соединения с VirusTotal..."
    try {
        $r = Invoke-WebRequest -Uri $VtBase -TimeoutSec 5 -UseBasicParsing
        Write-Log "[OK] Сервер живой! Статус: HTTP $($r.StatusCode) OK"
    } catch {
        Write-Log "[!] Нет доступа к VirusTotal. Включите VPN!"
    }
})

# Событие: Сканирование
$BtnScan.Add_Click({
    $BtnScan.Enabled = $false
    $LogBox.Clear()
    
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
        Write-Log "[DeepUnpack] Уровень $Depth : найдено архивов ($($Archives.Count) шт.)..."

        foreach ($Arc in $Archives) {
            if ($Has7z) {
                $ListOut = (& $7zPath l -slt $Arc.FullName 2>&1) | Out-String
                if ($ListOut -match "Wrong password|Can not open encrypted") {
                    Write-Log "  [!] ТРЕВОГА: Архив $($Arc.Name) защищён паролем! VT не сможет его проверить!"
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
                    Write-Log "  [!] ОБНАРУЖЕНА ZIP-БОМБА: $($Arc.Name) (внутри $SizeGB ГБ / $InnerFiles файлов)! Распаковка заблокирована!"
                    Rename-Item -Path $Arc.FullName -NewName ($Arc.Name + ".BOMB") -ErrorAction SilentlyContinue
                    continue
                }
            }

            $DestFolder = Join-Path $Arc.DirectoryName ($Arc.BaseName + "_unpacked")
            if ($Has7z) {
                $Proc = Start-Process -FilePath $7zPath -ArgumentList "x `"$($Arc.FullName)`" -o`"$DestFolder`" -p`"`" -y" -Wait -NoNewWindow -PassThru
                if ($Proc.ExitCode -eq 2) {
                    Write-Log "  [!] ТРЕВОГА: Архив $($Arc.Name) защищён паролем! VT не сможет его проверить!"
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
        Write-Log "[!] В папке Files нет файлов для проверки. Нажмите '+ Добавить файлы'."
        $BtnScan.Enabled = $true
        return
    }

    Write-Log "Найдено файлов: $($Files.Count). Порог автоудаления: $AutoDeleteLimit+ детектов.`r`n"
    $Clean = 0; $Deleted = 0; $MaybeFP = @(); $Danger = @(); $SuspiciousObjects = @()

    foreach ($File in $Files) {
        Write-Log "Проверка: $($File.Name)..."
        $Hash = (Get-FileHash $File.FullName -Algorithm SHA256).Hash
        $OutText = (& $VtExe file $Hash 2>&1) | Out-String

        if ($OutText -match "NotFoundError") {
            Write-Log "  -> Новый файл, загружаю на сканирование..."
            & $VtExe scan file $File.FullName --wait | Out-Null
            Start-Sleep -Seconds 5
            $OutText = (& $VtExe file $Hash 2>&1) | Out-String
        }

        if ($OutText -match "last_analysis_stats:[\s\S]*?malicious:\s*(\d+)[\s\S]*?suspicious:\s*(\d+)[\s\S]*?undetected:\s*(\d+)") {
            $Mal = [int]$Matches[1]; $Susp = [int]$Matches[2]; $Und = [int]$Matches[3]
            $Total = $Mal + $Susp
            Write-Log "  -> Malicious: $Mal | Suspicious: $Susp | Undetected: $Und"

            if ($Total -eq 0) {
                $Clean++
            }
            elseif ($Total -le 2) {
                $Obj = [PSCustomObject]@{ Label = "$($File.Name) (Malicious: $Mal, Suspicious: $Susp)"; Hash = $Hash }
                $MaybeFP += $Obj
                $SuspiciousObjects += $Obj
            }
            elseif ($Total -ge $AutoDeleteLimit) {
                Remove-Item -Path $File.FullName -Force -ErrorAction SilentlyContinue
                $Deleted++
                Write-Log "  [X] КРИТИЧЕСКАЯ УГРОЗА ($Total детектов)! Файл УДАЛЁН с диска."
                $Obj = [PSCustomObject]@{ Label = "$($File.Name) (Malicious: $Mal, Suspicious: $Susp) [УДАЛЁН]"; Hash = $Hash }
                $Danger += $Obj
                $SuspiciousObjects += $Obj
            }
            else {
                $Obj = [PSCustomObject]@{ Label = "$($File.Name) (Malicious: $Mal, Suspicious: $Susp)"; Hash = $Hash }
                $Danger += $Obj
                $SuspiciousObjects += $Obj
            }
        } else {
            $FirstErr = ($OutText -split "`n" | Where-Object { $_.Trim() -ne "" } | Select-Object -First 1)
            Write-Log "  [!] Ошибка от VT: $FirstErr"
        }

        if ($File -ne $Files[-1]) {
            Write-Log "  (Пауза 16 сек. для лимита API...)"
            for ($i = 0; $i -lt 160; $i++) {
                Start-Sleep -Milliseconds 100
                [System.Windows.Forms.Application]::DoEvents()
            }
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
Write-Log "rn============= ИТОГИ ПРОВЕРКИ (v2.0) ============="
Write-Log "Всего: $($Files.Count) | Чистых: $Clean | Maybe FP: $($MaybeFP.Count) | Опасных: $($Danger.Count) (Удалено: $Deleted)"
Write-Log "Остаток лимита VT на день: $QuotaText"
if ($MaybeFP.Count -gt 0) {
Write-Log "rn[?] Вероятные ложные срабатывания (Maybe FP):"
foreach ($M in $MaybeFP) { Write-Log "  - $($M.Label)" }
}
if ($Danger.Count -gt 0) {
Write-Log "rn[!] ОПАСНЫЕ ФАЙЛЫ:"
foreach ($D in $Danger) { Write-Log "  - $($D.Label)" }
}
$BtnScan.Enabled = $true
if ($SuspiciousObjects.Count -gt 0) {
$Msg = "Найдены срабатывания ($($SuspiciousObjects.Count) шт.). Открыть их подробные отчёты на сайте VirusTotal в браузере?"
$Res = [System.Windows.Forms.MessageBox]::Show($Msg, "CheckVT — Детальный отчёт", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Warning)
if ($Res -eq [System.Windows.Forms.DialogResult]::Yes) {
foreach ($Obj in $SuspiciousObjects) {
Start-Process "$VtBase/gui/file/$($Obj.Hash)"
}
}
}
})
$BtnMods = New-Btn "🎮 CheckMods :: Умная проверка модов (BeamNG / Minecraft)" 20 496 565 ([System.Drawing.Color]::FromArgb(41, 128, 185))

$BtnMods.Add_Click({
    $ModsRoot = Join-Path $AppDir "CheckMods"
    if (!(Test-Path $ModsRoot)) {
        New-Item -ItemType Directory -Path "$ModsRoot\BeamNG", "$ModsRoot\Minecraft", "$ModsRoot\Other" -Force | Out-Null
    }

    $ModForm = New-Object System.Windows.Forms.Form
    $ModForm.Text = "CheckMods :: Выбор игры"
    $ModForm.Size = New-Object System.Drawing.Size(400, 215)
    $ModForm.StartPosition = "CenterParent"
    $ModForm.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 36)
    $ModForm.ForeColor = [System.Drawing.Color]::White
    $ModForm.FormBorderStyle = "FixedDialog"
    $ModForm.MaximizeBox = $false; $ModForm.MinimizeBox = $false

    $Lbl = New-Object System.Windows.Forms.Label
    $Lbl.Text = "Выберите игру для анализа модов из папки CheckMods:"
    $Lbl.Location = New-Object System.Drawing.Point(15, 15)
    $Lbl.AutoSize = $true
    $ModForm.Controls.Add($Lbl)

    function Run-ModCheck([string]$Mode) {
        $ModForm.Close()
        $LogBox.Clear()
        Write-Log "================ CHECK-MODS ($Mode) ================"
        $ModScript = Join-Path $AppDir "check_mods.ps1"
        if (!(Test-Path $ModScript)) {
            Write-Log "[!] Файл check_mods.ps1 не найден рядом с программой!"
            return
        }
        $Target = Join-Path $ModsRoot $Mode
        if (@(Get-ChildItem $Target -File).Count -eq 0) {
            Write-Log "[!] Папка CheckMods\$Mode пуста. Положите туда архивы модов!"
            return
        }
        Write-Log "Запуск анализатора $Mode...`r`n"
        $Output = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $ModScript -GameMode $Mode -NoPause 2>&1) | Out-String
        foreach ($Line in ($Output -split "`r?`n")) {
            if ($Line -notmatch "Press Enter to continue" -and $Line.Trim() -ne "") {
                Write-Log $Line
            }
        }
    }

    $BtnBeam = New-Object System.Windows.Forms.Button
    $BtnBeam.Text = "🚗 Проверить BeamNG.drive"
    $BtnBeam.Location = New-Object System.Drawing.Point(15, 45)
    $BtnBeam.Size = New-Object System.Drawing.Size(355, 36)
    $BtnBeam.FlatStyle = "Flat"; $BtnBeam.FlatAppearance.BorderSize = 0
    $BtnBeam.BackColor = [System.Drawing.Color]::FromArgb(230, 126, 34)
    $BtnBeam.Add_Click({ Run-ModCheck "BeamNG" })
    $ModForm.Controls.Add($BtnBeam)

    $BtnMC = New-Object System.Windows.Forms.Button
    $BtnMC.Text = "⛏ Проверить Minecraft"
    $BtnMC.Location = New-Object System.Drawing.Point(15, 88)
    $BtnMC.Size = New-Object System.Drawing.Size(355, 36)
    $BtnMC.FlatStyle = "Flat"; $BtnMC.FlatAppearance.BorderSize = 0
    $BtnMC.BackColor = [System.Drawing.Color]::FromArgb(39, 174, 96)
    $BtnMC.Add_Click({ Run-ModCheck "Minecraft" })
    $ModForm.Controls.Add($BtnMC)

    $BtnOpenMods = New-Object System.Windows.Forms.Button
    $BtnOpenMods.Text = "📁 Открыть папку CheckMods"
    $BtnOpenMods.Location = New-Object System.Drawing.Point(15, 131)
    $BtnOpenMods.Size = New-Object System.Drawing.Size(355, 34)
    $BtnOpenMods.FlatStyle = "Flat"; $BtnOpenMods.FlatAppearance.BorderSize = 0
    $BtnOpenMods.BackColor = [System.Drawing.Color]::FromArgb(52, 73, 94)
    $BtnOpenMods.Add_Click({ Start-Process $ModsRoot })
    $ModForm.Controls.Add($BtnOpenMods)

    [void]$ModForm.ShowDialog()
})
Write-Log "CheckVT v2.0 готов! Порог автоудаления: $AutoDeleteLimit+ детектов."
[void]$Form.ShowDialog()