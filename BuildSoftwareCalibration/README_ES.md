# Software Calibration - Packaging Kit (Drone Nerds Latam)

Este kit te permite crear un **instalador offline (Setup.exe)** que incluye:
- La interfaz (PowerShell + VBS) para ejecutar comandos.
- **Python embebido (3.9.13 x64)**.
- Dependencia **pyserial 3.5**.
- Tu carpeta completa de `dji-firmware-tools-master`.

## Requisitos (solo en el PC donde vas a construir el instalador)
1. Windows 10/11 x64.
2. Inno Setup 6.x (solo para compilar el instalador).
3. Tu repo/carpeta `dji-firmware-tools-master` ya descargada.

## Estructura final esperada (staging)
Vas a construir una carpeta `App\` así:

App\
  SoftwareCalibrationGUI.ps1
  SoftwareCalibrationGUI.vbs
  SoftwareCalibration.ico
  py.bat
  python\   (python embebido + pyserial)
  comm_og_service_tool.py
  comm_serialtalk.py
  comm_mkdupc.py
  ... (resto del repo)

## Paso a paso
### A) Preparar runtime (python embebido + pyserial)
1. Copia este kit a una carpeta de trabajo, por ejemplo: `C:\Build\SoftwareCalibration`
2. Ejecuta:
   - `powershell -ExecutionPolicy Bypass -File .\BuildTools\prepare_runtime.ps1`
   Esto creará `App\python\` y dejará pyserial instalado en `App\python\Lib\site-packages`.

### B) Poner los archivos de la app
1. Copia estos archivos de `AppFiles\` dentro de `App\`:
   - `SoftwareCalibrationGUI.ps1`
   - `SoftwareCalibrationGUI.vbs`
   - `SoftwareCalibration.ico`
   - `py.bat`
2. Copia TODO el contenido de tu `dji-firmware-tools-master` dentro de `App\` (al mismo nivel de `py.bat`).

### C) Verificar en staging
Ejecuta:
- `powershell -ExecutionPolicy Bypass -File .\BuildTools\verify_runtime.ps1 -AppPath .\App`

Debes ver:
- `Python 3.9.13`
- `pyserial OK: 3.5`

### D) Compilar instalador (Setup.exe)
1. Abre Inno Setup Compiler.
2. Abre el archivo: `BuildTools\InnoSetup\SoftwareCalibration_Setup.iss`
3. Compila. El instalador quedará en: `BuildTools\InnoSetup\Output\SoftwareCalibration_Setup.exe`

## Distribución
- Entregas **SoftwareCalibration_Setup.exe** al técnico.
- El técnico solo instala y usa el acceso directo.

## Notas
- Este paquete usa su propio python embebido por medio de `py.bat` (no depende de Python del sistema).
- La interfaz redacta rutas internas a `[CONFIDENCIAL]` en la salida.

