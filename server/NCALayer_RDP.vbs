' Hidden launcher for Set-NCALayerPort.ps1.
' Put this file into the common Startup folder:
' C:\ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp
CreateObject("WScript.Shell").Run "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File ""C:\Scripts\Set-NCALayerPort.ps1""", 0, False
