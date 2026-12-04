<#
  Spotify-Spicetify-Auto.ps1  (version simple)

  USO (PowerShell normal, NO hace falta administrador):
    .\Spotify-Spicetify-Auto.ps1 -Install     # registra la tarea (se ejecuta al iniciar sesion)
    .\Spotify-Spicetify-Auto.ps1 -Uninstall   # elimina la tarea
    .\Spotify-Spicetify-Auto.ps1 -Force       # salta las revisiones y ejecuta todo ahora mismo
    .\Spotify-Spicetify-Auto.ps1              # lo que ejecuta la tarea

  QUE HACE:
    1. Al iniciar sesion, revisa si Spotify cambio de version. Solo UNA vez al dia.
    2. Si hay version nueva, espera a que cierres Spotify (tu lo cierras a mano).
    3. Cuando Spotify esta cerrado, ejecuta:  spicetify auto
       (hace el backup si hace falta, aplica Spicetify y abre Spotify).
    4. Solo guarda la version como "procesada" si 'spicetify auto' terminó bien.
#>

param(
    [switch]$Install,
    [switch]$Uninstall,
    [switch]$Force
)

# ---------------- CONFIGURACION ----------------
$EsperaMaxHoras = 12      # cuanto espera a que cierres Spotify (si no lo cierras, reintenta en el proximo inicio)
$TimeoutAutoSeg = 180     # segundos maximos que espera a que termine 'spicetify auto'
$RetrasoInicio  = 'PT1M'  # retraso tras iniciar sesion antes de revisar (1 minuto)
# -----------------------------------------------

$TaskName     = "Spotify-Spicetify-Auto"
$BaseDir      = Join-Path $env:LOCALAPPDATA "SpotifyAutoSpicetify"
$ScriptDest   = Join-Path $BaseDir "Spotify-Spicetify-Auto.ps1"
$StateFile    = Join-Path $BaseDir "estado.json"
$LogFile      = Join-Path $BaseDir "log.txt"
$SpotifyExe   = Join-Path $env:APPDATA "Spotify\Spotify.exe"
$SpicetifyExe = Join-Path $env:LOCALAPPDATA "spicetify\spicetify.exe"

function Write-Log($msg) {
    if (-not (Test-Path $BaseDir)) { New-Item -ItemType Directory -Path $BaseDir -Force | Out-Null }
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $msg" | Add-Content -Path $LogFile
}

function Get-SpotifyVersion {
    if (Test-Path $SpotifyExe) { return (Get-Item $SpotifyExe).VersionInfo.FileVersion }
    return $null
}

# El estado es compatible con el de versiones anteriores del script (campo 'versionOk').
function Get-Estado {
    $e = [pscustomobject]@{ versionOk = $null; ultimaRevision = $null }
    if (Test-Path $StateFile) {
        try {
            $j = Get-Content $StateFile -Raw | ConvertFrom-Json
            if ($j.versionOk)       { $e.versionOk = $j.versionOk }
            if ($j.ultimaRevision)  { $e.ultimaRevision = $j.ultimaRevision }
        } catch { Write-Log "estado.json ilegible, se recrea." }
    }
    return $e
}

function Save-Estado($e) {
    if (-not (Test-Path $BaseDir)) { New-Item -ItemType Directory -Path $BaseDir -Force | Out-Null }
    $e | ConvertTo-Json | Set-Content -Path $StateFile -Encoding UTF8
}

function Test-SpotifyAbierto {
    return [bool](Get-Process -Name "Spotify" -ErrorAction SilentlyContinue)
}

# ======================= INSTALAR / DESINSTALAR TAREA =======================

if ($Install) {
    New-Item -ItemType Directory -Path $BaseDir -Force | Out-Null
    Copy-Item -Path $PSCommandPath -Destination $ScriptDest -Force

    $action = New-ScheduledTaskAction -Execute "powershell.exe" `
        -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$ScriptDest`""

    $trigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
    $trigger.Delay = $RetrasoInicio

    # El limite de ejecucion debe cubrir el tiempo que espera a que cierres Spotify
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
        -StartWhenAvailable -MultipleInstances IgnoreNew `
        -ExecutionTimeLimit (New-TimeSpan -Hours ($EsperaMaxHoras + 1))
    $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited

    # -Force reemplaza la tarea anterior (por ejemplo, la que revisaba cada 10 minutos)
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger `
        -Settings $settings -Principal $principal -Force | Out-Null

    # Si no hay version guardada, se asume que el Spotify actual ya esta con Spicetify
    $e = Get-Estado
    if (-not $e.versionOk) {
        $e.versionOk = Get-SpotifyVersion
        Save-Estado $e
    }
    Write-Host "Listo. Tarea '$TaskName' creada: se ejecuta al iniciar sesion y revisa 1 vez al dia." -ForegroundColor Green
    Write-Host "Log: $LogFile"
    return
}

if ($Uninstall) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    Write-Host "Tarea eliminada. (Archivos en $BaseDir se conservan)" -ForegroundColor Yellow
    return
}

# ======================= 1. DETECTAR VERSION NUEVA (1 VEZ AL DIA) =======================

$hoy    = (Get-Date).ToString('yyyy-MM-dd')
$estado = Get-Estado

if (-not $Force -and $estado.ultimaRevision -eq $hoy) { return }   # ya se reviso hoy

$versionActual = Get-SpotifyVersion
if (-not $versionActual) {
    Write-Log "No se encontro Spotify.exe en $SpotifyExe"
    return   # no se marca el dia: se reintenta en el proximo inicio
}

if (-not $Force) {
    if (-not $estado.versionOk) {
        $estado.versionOk = $versionActual
        $estado.ultimaRevision = $hoy
        Save-Estado $estado
        Write-Log "Primera ejecucion, version registrada: $versionActual"
        return
    }
    if ($versionActual -eq $estado.versionOk) {
        $estado.ultimaRevision = $hoy
        Save-Estado $estado
        return   # sin cambios; hoy no se vuelve a revisar
    }
}

Write-Log "Version nueva de Spotify: $($estado.versionOk) -> $versionActual. Esperando a que cierres Spotify..."

# ======================= 2. ESPERAR A QUE CIERRES SPOTIFY =======================

$limite  = (Get-Date).AddHours($EsperaMaxHoras)
$cerrado = $false
while ((Get-Date) -lt $limite) {
    if (-not (Test-SpotifyAbierto)) {
        Start-Sleep -Seconds 5                      # confirmar que de verdad quedo cerrado
        if (-not (Test-SpotifyAbierto)) { $cerrado = $true; break }
    } else {
        Start-Sleep -Seconds 10
    }
}
if (-not $cerrado) {
    Write-Log "Spotify no se cerro en $EsperaMaxHoras h. Se reintentara en el proximo inicio de sesion."
    return   # no se marca el dia ni se guarda la version
}
Write-Log "Spotify cerrado."

# Por si Spotify se actualizo otra vez mientras esperaba
$versionObjetivo = Get-SpotifyVersion
if (-not $versionObjetivo) { $versionObjetivo = $versionActual }

# ======================= 3. EJECUTAR 'spicetify auto' =======================

$exe = $null
$cmd = Get-Command spicetify -ErrorAction SilentlyContinue
if ($cmd) { $exe = $cmd.Source }
if (-not $exe -and (Test-Path $SpicetifyExe)) { $exe = $SpicetifyExe }
if (-not $exe) {
    Write-Log "No se encontro spicetify. Se reintentara en el proximo inicio de sesion."
    return
}

$outF = Join-Path $BaseDir "auto-salida.txt"
$errF = Join-Path $BaseDir "auto-error.txt"
$exito = $false

try {
    $p = Start-Process -FilePath $exe -ArgumentList "auto" -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput $outF -RedirectStandardError $errF
    $null = $p.Handle   # necesario para poder leer ExitCode despues

    if ($p.WaitForExit($TimeoutAutoSeg * 1000)) {
        $p.WaitForExit()
        if ($p.ExitCode -eq 0) {
            $exito = $true
            Write-Log "'spicetify auto' termino correctamente (codigo 0)."
        } else {
            Write-Log "'spicetify auto' termino con error (codigo $($p.ExitCode))."
        }
    } elseif (Test-SpotifyAbierto) {
        # spicetify auto abre Spotify y puede quedarse esperando: si Spotify ya esta abierto, se da por bueno
        $exito = $true
        Write-Log "'spicetify auto' sigue en ejecucion pero Spotify ya esta abierto; se da por correcto."
    } else {
        $p | Stop-Process -Force -ErrorAction SilentlyContinue
        Write-Log "'spicetify auto' excedio $TimeoutAutoSeg s sin abrir Spotify y fue detenido."
    }
} catch {
    Write-Log "Error ejecutando 'spicetify auto': $_"
}

# Pasar la salida de spicetify al log
foreach ($f in @($outF, $errF)) {
    if (Test-Path $f) {
        Get-Content $f -ErrorAction SilentlyContinue | ForEach-Object {
            if ($_ -and $_.Trim()) { Write-Log "spicetify: $_" }
        }
    }
}

# ======================= 4. GUARDAR VERSION SOLO SI SALIO BIEN =======================

if ($exito) {
    $estado.versionOk = $versionObjetivo
    $estado.ultimaRevision = $hoy
    Save-Estado $estado
    Write-Log "Version $versionObjetivo marcada como procesada."
} else {
    Write-Log "NO se guarda la version. Se reintentara en el proximo inicio de sesion."
}
