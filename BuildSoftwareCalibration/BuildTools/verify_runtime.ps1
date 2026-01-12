param(
    [string]$AppPath
)

$ErrorActionPreference = "Stop"

if (-not $AppPath) {
    Write-Host "Uso: .\verify_runtime.ps1 -AppPath C:\Ruta\Instalada\App" -ForegroundColor Yellow
    exit 1
}

$python = Join-Path $AppPath "python\python.exe"
if (-not (Test-Path $python)) {
    throw "No se encontro python.exe embebido en: $python"
}

Write-Host "Verificando Python embebido..."
& $python --version

Write-Host "Verificando pyserial..."
& $python -c "import serial; print('pyserial OK:', serial.__version__)"

Write-Host "OK: runtime verificado."
