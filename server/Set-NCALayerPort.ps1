# NCALayer RDP Port — скрипт входа пользователя.
# Запускается через NCALayer_RDP.vbs из общей автозагрузки (не из Планировщика: там теряется SESSIONNAME).
# Назначает сессии отдельный порт, перезапускает NCALayer на этом порту
# и передаёт порт расширению Chrome "NCALayer RDP Port" через политику.

$ExtensionId = 'bccnkkmfhoigmkfpdgailfgcooamenea'
$BasePort    = 13580
$NcaLayerExe = 'C:\Program Files\NCALayer\NCALayer.exe'

Start-Sleep -Seconds 3
$sessionId = (Get-Process -Id $PID).SessionId
$port = $BasePort + ($sessionId % 99)

# 1. Порт для NCALayer (и 1С) через переменную NCALAYERPORT
[Environment]::SetEnvironmentVariable('NCALAYERPORT', "$port", 'User')
$env:NCALAYERPORT = "$port"
if (-not $env:SESSIONNAME) {
    $env:SESSIONNAME = "RDP-Tcp#$sessionId"
}

# 2. Порт для расширения Chrome (managed storage).
#    Обычный пользователь по умолчанию не может писать в HKCU\Software\Policies.
#    В этом случае значение записывает задача Планировщика Set-ChromePolicyPort.ps1 (от SYSTEM).
$policyKey = "HKCU:\Software\Policies\Google\Chrome\3rdparty\extensions\$ExtensionId\policy"
try {
    New-Item -Path $policyKey -Force -ErrorAction Stop | Out-Null
    New-ItemProperty -Path $policyKey -Name 'port' -Value $port -PropertyType DWord -Force -ErrorAction Stop | Out-Null
} catch {
    Write-Warning "Нет прав на запись в $policyKey — порт запишет задача Set-ChromePolicyPort.ps1"
}

# 3. Перезапускаем NCALayer только в текущей сессии
Get-Process -Name 'NCALayer', 'javaw' -ErrorAction SilentlyContinue |
    Where-Object { $_.SessionId -eq $sessionId } |
    Stop-Process -Force
Start-Sleep -Seconds 1
Start-Process $NcaLayerExe
