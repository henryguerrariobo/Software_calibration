try {
    $ErrorActionPreference = "Stop"

    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    # =======================
# CONFIG (CONFIDENCIAL)
# =======================
$script:ToolDir = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($script:ToolDir)) {
    if ($PSCommandPath) { $script:ToolDir = Split-Path -Parent $PSCommandPath }
    elseif ($MyInvocation.MyCommand.Path) { $script:ToolDir = Split-Path -Parent $MyInvocation.MyCommand.Path }
    else { $script:ToolDir = (Get-Location).Path }
}

$script:EstimatedSeconds = 60

# Icono (asegura que exista; si no existe, no rompe la app)
$script:IconPath = Join-Path $script:ToolDir "SoftwareCalibration.ico"

    # Estado
    $script:running = $false
    $script:elapsed = 0
    $script:proc = $null
    $script:outPath = $null
    $script:errPath = $null

    # =======================
    # UTILIDADES
    # =======================
    function Redact([string]$text) {
        if ([string]::IsNullOrWhiteSpace($text)) { return $text }
        $escaped = [regex]::Escape($script:ToolDir)
        return ($text -replace $escaped, "[CONFIDENCIAL]")
    }

    function AppendLine([string]$line) {
        if ([string]::IsNullOrWhiteSpace($line)) { return }
        try { $script:out.AppendText((Redact $line) + "`r`n") } catch {}
    }

    function GetTempBase {
        $t = $env:TEMP
        if (-not [string]::IsNullOrWhiteSpace($t)) { return $t }
        $t2 = [System.IO.Path]::GetTempPath()
        if (-not [string]::IsNullOrWhiteSpace($t2)) { return $t2 }
        return "C:\Windows\Temp"
    }

    function CleanupTempFiles {
        if ($script:outPath -and (Test-Path $script:outPath)) {
            Remove-Item -Path $script:outPath -Force -ErrorAction SilentlyContinue | Out-Null
        }
        if ($script:errPath -and (Test-Path $script:errPath)) {
            Remove-Item -Path $script:errPath -Force -ErrorAction SilentlyContinue | Out-Null
        }
        $script:outPath = $null
        $script:errPath = $null
    }

    function ResetUi {
        try { $script:progressTimer.Stop() } catch {}
        try { $script:pollTimer.Stop() } catch {}
        $script:running = $false
        $script:elapsed = 0
        try { $script:progress.Value = 0 } catch {}
        try { $script:status.Text = "Iniciando." } catch {}
        $script:proc = $null
        CleanupTempFiles
    }

    # =======================
    # FORM (UI)
    # =======================
    $script:form = New-Object System.Windows.Forms.Form
    $script:form.Text = "Software Calibration"
    $script:form.StartPosition = "CenterScreen"
    $script:form.Size = New-Object System.Drawing.Size(900, 600)
    $script:form.MinimumSize = New-Object System.Drawing.Size(900, 600)
    $script:form.BackColor = [System.Drawing.Color]::FromArgb(16, 24, 32)
    $script:form.ForeColor = [System.Drawing.Color]::White
    $script:form.FormBorderStyle = "FixedSingle"
    $script:form.MaximizeBox = $false

    # Icono de ventana (solo si el archivo existe)
    if (Test-Path $script:IconPath) {
        $script:form.Icon = New-Object System.Drawing.Icon($script:IconPath)
    }

    $title = New-Object System.Windows.Forms.Label
    $title.Text = "SOFTWARE CALIBRATION"
    $title.AutoSize = $false
    $title.SetBounds(10, 12, 880, 40)
    $title.TextAlign = "MiddleCenter"
    $title.Font = New-Object System.Drawing.Font("Segoe UI", 20, [System.Drawing.FontStyle]::Bold)
    $title.ForeColor = [System.Drawing.Color]::Gold
    $script:form.Controls.Add($title)

    # SUBTITULO (AQUI ESTA EL TEXTO EXACTO QUE QUIERES)
    $subtitle = New-Object System.Windows.Forms.Label
    $subtitle.Text = "Calibracion de Camara y Gimbal"
    $subtitle.AutoSize = $false
    $subtitle.SetBounds(10, 55, 880, 22)
    $subtitle.TextAlign = "MiddleCenter"
    $subtitle.Font = New-Object System.Drawing.Font("Segoe UI", 11)
    $subtitle.ForeColor = [System.Drawing.Color]::Cyan
    $script:form.Controls.Add($subtitle)

    $lblCmd = New-Object System.Windows.Forms.Label
    $lblCmd.Text = "Ingrese Comando"
    $lblCmd.AutoSize = $true
    $lblCmd.SetBounds(20, 95, 220, 22)
    $lblCmd.Font = New-Object System.Drawing.Font("Segoe UI", 11, [System.Drawing.FontStyle]::Bold)
    $script:form.Controls.Add($lblCmd)

    $script:txtCmd = New-Object System.Windows.Forms.TextBox
    $script:txtCmd.SetBounds(20, 120, 650, 26)
    $script:txtCmd.Font = New-Object System.Drawing.Font("Consolas", 10)
    $script:txtCmd.Text = ""
    $script:form.Controls.Add($script:txtCmd)

    $script:btnRun = New-Object System.Windows.Forms.Button
    $script:btnRun.Text = "Ejecutar"
    $script:btnRun.SetBounds(680, 118, 95, 30)
    $script:btnRun.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
    $script:btnRun.BackColor = [System.Drawing.Color]::FromArgb(34, 52, 68)
    $script:btnRun.ForeColor = [System.Drawing.Color]::White
    $script:btnRun.FlatStyle = "Flat"
    $script:form.Controls.Add($script:btnRun)

    $script:btnClear = New-Object System.Windows.Forms.Button
    $script:btnClear.Text = "Limpiar"
    $script:btnClear.SetBounds(785, 118, 85, 30)
    $script:btnClear.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
    $script:btnClear.BackColor = [System.Drawing.Color]::FromArgb(34, 52, 68)
    $script:btnClear.ForeColor = [System.Drawing.Color]::White
    $script:btnClear.FlatStyle = "Flat"
    $script:form.Controls.Add($script:btnClear)

    $script:progress = New-Object System.Windows.Forms.ProgressBar
    $script:progress.SetBounds(20, 158, 850, 18)
    $script:progress.Minimum = 0
    $script:progress.Maximum = 100
    $script:progress.Value = 0
    $script:form.Controls.Add($script:progress)

    $script:status = New-Object System.Windows.Forms.Label
    $script:status.Text = "Iniciando."
    $script:status.AutoSize = $false
    $script:status.SetBounds(20, 180, 850, 20)
    $script:status.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $script:status.ForeColor = [System.Drawing.Color]::Gainsboro
    $script:form.Controls.Add($script:status)

    $script:out = New-Object System.Windows.Forms.TextBox
    $script:out.SetBounds(20, 210, 850, 300)
    $script:out.Multiline = $true
    $script:out.ReadOnly = $true
    $script:out.ScrollBars = "Vertical"
    $script:out.Font = New-Object System.Drawing.Font("Consolas", 10)
    $script:out.BackColor = [System.Drawing.Color]::FromArgb(10, 14, 20)
    $script:out.ForeColor = [System.Drawing.Color]::Gainsboro
    $script:form.Controls.Add($script:out)

    $footer = New-Object System.Windows.Forms.Label
    $footer.Text = "By UAS Systems 2026 - v1.0"
    $footer.AutoSize = $false
    $footer.SetBounds(10, 530, 880, 20)
    $footer.TextAlign = "MiddleCenter"
    $footer.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    $footer.ForeColor = [System.Drawing.Color]::LightGreen
    $script:form.Controls.Add($footer)

    # =======================
    # TIMERS
    # =======================
    $script:progressTimer = New-Object System.Windows.Forms.Timer
    $script:progressTimer.Interval = 1000
    $script:progressTimer.Add_Tick({
        if (-not $script:running) { return }
        $script:elapsed++
        $pct = [math]::Min(100, [math]::Round(($script:elapsed / $script:EstimatedSeconds) * 100))
        $script:progress.Value = [int]$pct
        if ($pct -ge 100) { $script:progress.Value = 100 }
    })

    $script:pollTimer = New-Object System.Windows.Forms.Timer
    $script:pollTimer.Interval = 300
    $script:pollTimer.Add_Tick({
        if (-not $script:running) { return }
        if ($null -eq $script:proc) { return }

        try {
            if ($script:proc.HasExited) {
                $script:pollTimer.Stop()
                $script:progressTimer.Stop()
                $script:running = $false
                $script:progress.Value = 100

                $exit = $script:proc.ExitCode

                $stdout = $null
                $stderr = $null

                if ($script:outPath -and (Test-Path $script:outPath)) {
                    $stdout = Get-Content -Path $script:outPath -Raw -ErrorAction SilentlyContinue
                }
                if ($script:errPath -and (Test-Path $script:errPath)) {
                    $stderr = Get-Content -Path $script:errPath -Raw -ErrorAction SilentlyContinue
                }

                if ($stdout -or $stderr) {
                    AppendLine ""
                    AppendLine "Salida:"
                    AppendLine "----------------------------------------"
                    if ($stdout) { $script:out.AppendText((Redact $stdout) + "`r`n") }
                    if ($stderr) { $script:out.AppendText((Redact $stderr) + "`r`n") }
                }

                CleanupTempFiles

                if ($exit -eq 0) {
                    $script:status.Text = "Finalizado. Codigo: 0"
                } else {
                    $script:status.Text = "Finalizado con errores. Codigo: $exit"
                }
                AppendLine ("Finalizado. Codigo: " + $exit)

                $script:btnRun.Enabled = $true
                $script:btnClear.Enabled = $true
                $script:txtCmd.Enabled = $true
                $script:txtCmd.Focus()

                $script:proc = $null
            }
        } catch {
            AppendLine ("ERROR interno: " + $_.Exception.Message)
            $script:status.Text = "Error al ejecutar."
            $script:btnRun.Enabled = $true
            $script:btnClear.Enabled = $true
            $script:txtCmd.Enabled = $true
            $script:txtCmd.Focus()
            $script:proc = $null
            $script:running = $false
            try { $script:pollTimer.Stop() } catch {}
            try { $script:progressTimer.Stop() } catch {}
            CleanupTempFiles
        }
    })

    # =======================
    # EJECUCION
    # =======================
    function RunCommand {
        if ($script:running) { return }

        $command = $script:txtCmd.Text.Trim()
        if ([string]::IsNullOrWhiteSpace($command)) {
            [System.Windows.Forms.MessageBox]::Show(
                "Pegue el comando completo en 'Ingrese Comando' y presione Ejecutar.",
                "Software Calibration",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Information
            ) | Out-Null
            return
        }

        if ([string]::IsNullOrWhiteSpace($script:ToolDir) -or -not (Test-Path -Path $script:ToolDir -PathType Container)) {
            $script:out.Clear()
            AppendLine "ERROR: No se pudo acceder al software de calibracion."
            AppendLine "Contacte al administrador del sistema."
            return
        }

        $tempBase = GetTempBase
        $guid = [guid]::NewGuid().ToString()
        $script:outPath = [System.IO.Path]::Combine($tempBase, "SoftwareCalibration_OUT_$guid.log")
        $script:errPath = [System.IO.Path]::Combine($tempBase, "SoftwareCalibration_ERR_$guid.log")

        $script:out.Clear()
        AppendLine "Ejecutando..."
        $script:status.Text = "En ejecucion..."
        $script:btnRun.Enabled = $false
        $script:btnClear.Enabled = $false
        $script:txtCmd.Enabled = $false
        $script:progress.Value = 0
        $script:elapsed = 0

        try {
            # Redireccion dentro de CMD (PS 5.1 compatible)
            $cmdLine = "chcp 65001>nul & (" + $command + ") 1> """ + $script:outPath + """ 2> """ + $script:errPath + """"

            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $psi.FileName = "cmd.exe"
            $psi.Arguments = "/c `"$cmdLine`""
            $psi.WorkingDirectory = $script:ToolDir
            $psi.UseShellExecute = $false
            $psi.CreateNoWindow = $true

            $p = New-Object System.Diagnostics.Process
            $p.StartInfo = $psi
            [void]$p.Start()

            $script:proc = $p
            $script:running = $true
            $script:progressTimer.Start()
            $script:pollTimer.Start()
        }
        catch {
            AppendLine ("ERROR al iniciar ejecucion: " + $_.Exception.Message)
            $script:status.Text = "Error al ejecutar."
            $script:btnRun.Enabled = $true
            $script:btnClear.Enabled = $true
            $script:txtCmd.Enabled = $true
            $script:txtCmd.Focus()
            CleanupTempFiles
            $script:proc = $null
            $script:running = $false
        }
    }

    # Eventos
    $script:btnRun.Add_Click({ RunCommand })

    $script:btnClear.Add_Click({
        if ($script:running) { return }
        $script:txtCmd.Text = ""
        $script:out.Clear()
        ResetUi
        $script:txtCmd.Focus()
    })

    $script:txtCmd.Add_KeyDown({
        if ($_.KeyCode -eq "Enter") {
            $_.SuppressKeyPress = $true
            RunCommand
        }
    })

    [void]$script:form.ShowDialog()
}
catch {
    try {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show(
            ("Error al iniciar la aplicacion:`r`n" + $_.Exception.Message),
            "Software Calibration",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    } catch {
        # Si incluso MessageBox falla, no hay mas que hacer en modo oculto.
    }
}
