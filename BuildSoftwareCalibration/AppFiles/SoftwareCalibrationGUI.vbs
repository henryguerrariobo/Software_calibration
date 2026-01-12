Set oShell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
appDir = fso.GetParentFolderName(WScript.ScriptFullName)

ps1Path = Chr(34) & appDir & "\SoftwareCalibrationGUI.ps1" & Chr(34)

' Ejecuta PowerShell oculto
cmd = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File " & ps1Path

oShell.CurrentDirectory = appDir
oShell.Run cmd, 0, False
