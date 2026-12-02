# NCALayer RDP Port — запись порта в политику Chrome для всех активных сессий.
# Запускается Планировщиком задач от имени SYSTEM при входе любого пользователя
# (см. Register-PolicyTask.ps1). Нужен, если у пользователей нет прав
# на запись в HKCU\Software\Policies. Порт считается так же, как в Set-NCALayerPort.ps1.

$ExtensionId = 'bccnkkmfhoigmkfpdgailfgcooamenea'
$BasePort    = 13580

# Ждём появления explorer.exe новой сессии: 12 проходов по 5 секунд
for ($i = 0; $i -lt 12; $i++) {
    Get-CimInstance Win32_Process -Filter "Name='explorer.exe'" | ForEach-Object {
        $owner = Invoke-CimMethod -InputObject $_ -MethodName GetOwnerSid
        if (-not $owner.Sid) { return }
        $port = $BasePort + ($_.SessionId % 99)
        $key  = "Registry::HKEY_USERS\$($owner.Sid)\Software\Policies\Google\Chrome\3rdparty\extensions\$ExtensionId\policy"
        New-Item -Path $key -Force | Out-Null
        New-ItemProperty -Path $key -Name 'port' -Value $port -PropertyType DWord -Force | Out-Null
    }
    Start-Sleep -Seconds 5
}
