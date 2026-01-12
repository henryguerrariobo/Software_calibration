param(
    [string]$KitDir
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($KitDir)) {
    # Si no te pasan KitDir, asumimos que este script está en KitDir\BuildTools
    $KitDir = Split-Path -Parent $PSScriptRoot
}

$zipPython   = Join-Path $KitDir "RuntimeDownloads\python-3.9.13-embed-amd64.zip"
$whlPyserial = Join-Path $KitDir "RuntimeDownloads\pyserial-3.5-py2.py3-none-any.whl"

$destApp    = Join-Path $KitDir "App"
$destPython = Join-Path $destApp "python"
$destSite   = Join-Path $destPython "Lib\site-packages"

Write-Host "Preparando runtime en: $destPython"

if (-not (Test-Path $destApp)) {
    New-Item -ItemType Directory -Path $destApp | Out-Null
}

if (-not (Test-Path $zipPython))   { throw "No existe: $zipPython" }
if (-not (Test-Path $whlPyserial)) { throw "No existe: $whlPyserial" }

# Limpia python anterior
if (Test-Path $destPython) { Remove-Item $destPython -Recurse -Force }

# Extrae Python embebido (ZIP)
New-Item -ItemType Directory -Path $destPython | Out-Null
Expand-Archive -Path $zipPython -DestinationPath $destPython -Force

# Extrae pyserial (WHL = ZIP, pero PS 5.1 no permite Expand-Archive por extensión)
if (Test-Path $destSite) { Remove-Item $destSite -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Path $destSite -Force | Out-Null

Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::ExtractToDirectory($whlPyserial, $destSite)

# Ajusta python39._pth para habilitar site-packages
$pth = Join-Path $destPython "python39._pth"
if (-not (Test-Path $pth)) { throw "No se encontró python39._pth en $destPython" }

$lines = @(
    "python39.zip",
    ".",
    "..",
    ".\Lib\site-packages",
    "",
    "# Uncomment to run site.main() automatically",
    "#import site"
)

Set-Content -Path $pth -Value ($lines -join "`r`n") -Encoding ASCII

Write-Host "OK: runtime preparado."
