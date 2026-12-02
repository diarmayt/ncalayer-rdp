# Убирает стандартный автозапуск NCALayer, чтобы он не успевал занять порт 13579
# раньше Set-NCALayerPort.ps1. Запускать от имени администратора.
# Личную автозагрузку пользователей (shell:startup и HKCU\...\Run) проверьте отдельно под каждым из них.

Remove-Item "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp\*NCALayer*" `
    -Exclude 'NCALayer_RDP.vbs' -Force -ErrorAction SilentlyContinue

$regPaths = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run',
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'
)
foreach ($path in $regPaths) {
    $props = Get-ItemProperty -Path $path -ErrorAction SilentlyContinue
    if (-not $props) { continue }
    $props.PSObject.Properties |
        Where-Object { $_.Name -notlike 'PS*' -and ($_.Name -like '*NCALayer*' -or "$($_.Value)" -like '*NCALayer*') } |
        ForEach-Object {
            Remove-ItemProperty -Path $path -Name $_.Name -Force
            Write-Host "Удалено из автозагрузки: $path -> $($_.Name)"
        }
}
