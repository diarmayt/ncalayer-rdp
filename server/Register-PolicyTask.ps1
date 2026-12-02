# Регистрирует задачу Планировщика, которая при входе любого пользователя
# запускает Set-ChromePolicyPort.ps1 от имени SYSTEM. Запускать один раз от администратора.

$ScriptPath = 'C:\Scripts\Set-ChromePolicyPort.ps1'

$action    = New-ScheduledTaskAction -Execute 'powershell.exe' `
             -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$ScriptPath`""
$trigger   = New-ScheduledTaskTrigger -AtLogOn
$principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$settings  = New-ScheduledTaskSettingsSet -MultipleInstances Parallel -ExecutionTimeLimit (New-TimeSpan -Minutes 5)

Register-ScheduledTask -TaskName 'NCALayer RDP Port - Chrome policy' `
    -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force
