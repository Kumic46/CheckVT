Add-Type -AssemblyName System.Windows.Forms

$DestDir = Join-Path $PSScriptRoot "Files"
if (!(Test-Path $DestDir)) { New-Item -ItemType Directory -Path $DestDir -Force | Out-Null }

$Dialog = New-Object System.Windows.Forms.OpenFileDialog
$Dialog.Title = "Выберите файлы или архивы для проверки в CheckVT"
$Dialog.InitialDirectory = [Environment]::GetFolderPath("UserProfile") + "\Downloads"
$Dialog.Multiselect = $true
$Dialog.Filter = "Все поддерживаемые (*.zip;*.7z;*.rar;*.tar;*.gz;*.dll;*.exe;*.asi;*.bat;*.ps1;*.jar)|*.zip;*.7z;*.rar;*.tar;*.gz;*.dll;*.exe;*.asi;*.bat;*.ps1;*.jar|Все файлы (*.*)|*.*"

if ($Dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
    foreach ($File in $Dialog.FileNames) {
        Copy-Item -Path $File -Destination $DestDir -Force
        Write-Host "[OK] Скопирован: $(Split-Path $File -Leaf)" -ForegroundColor Green
    }
    Write-Host "`nФайлы успешно добавлены в папку Files!" -ForegroundColor Cyan
} else {
    Write-Host "Выбор отменён." -ForegroundColor Yellow
}
Start-Sleep -Seconds 2