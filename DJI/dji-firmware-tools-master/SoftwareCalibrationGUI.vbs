Set WshShell = CreateObject("WScript.Shell")
WshShell.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ""C:\DJI\dji-firmware-tools-master\SoftwareCalibrationGUI.ps1""", 0

