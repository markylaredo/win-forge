#Requires -Version 5.1
#Requires -RunAsAdministrator

# Script Optimizador de Windows 10 - Sistema en Vivo
# WinForge

# Iniciar registro
$fechaHora = Get-Date -Format "yyyy-MM-dd-HH-mm-ss"
$ErrorActionPreference = 'Stop'
$desktopPath = [Environment]::GetFolderPath('Desktop')
Start-Transcript -Path "$desktopPath\windows10_optimizacion_$fechaHora.log"

try {
    # Configurar titulo de la ventana
    $Host.UI.RawUI.WindowTitle = "Optimizador de Windows 10"
    Clear-Host
    Write-Host "Bienvenido al Optimizador de Windows 10! WinForge"
    Write-Host "ADVERTENCIA: Este script modificara configuraciones del sistema. Se recomienda crear un punto de restauracion antes de continuar."
    if ((Read-Host "Eliminar aplicaciones de la cuenta actual y cambiar servicios y politicas del equipo? (si/no)") -ne 'si') { return }
    Write-Host "Desea crear un punto de restauracion ahora? (si/no)"
    $crearRestore = Read-Host

    if ($crearRestore -eq 'si') {
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop
        Checkpoint-Computer -Description "Antes de Optimizacion Windows 10" -RestorePointType "MODIFY_SETTINGS" -WarningAction Stop -ErrorAction Stop
        Write-Host "Punto de restauracion creado exitosamente."
    }

    Write-Host "`nIniciando proceso de optimizacion...`n"

    # Eliminar aplicaciones preinstaladas no deseadas
    Write-Host "Eliminando aplicaciones preinstaladas..."
    $appsAEliminar = @(
        "Microsoft.BingNews",
        "Microsoft.BingWeather",
        "Microsoft.GetHelp",
        "Microsoft.Getstarted",
        "Microsoft.MicrosoftOfficeHub",
        "Microsoft.MicrosoftSolitaireCollection",
        "Microsoft.People",
        "Microsoft.WindowsFeedbackHub",
        "Microsoft.WindowsMaps",
        "Microsoft.WindowsSoundRecorder",
        "Microsoft.YourPhone",
        "Microsoft.ZuneMusic",
        "Microsoft.ZuneVideo",
        "microsoft.windowscommunicationsapps"
    )

    foreach ($app in $appsAEliminar) {
        Write-Host "Removiendo $app"
        Get-AppxPackage -Name $app | Remove-AppxPackage
    }

    # Deshabilitar servicios no esenciales
    Write-Host "`nDeshabilitando servicios no esenciales..."
    $serviciosADeshabilitar = @(
        "DiagTrack",                # Telemetria de Windows
        "dmwappushservice"         # Servicio de mensajes WAP Push
    )

    foreach ($servicio in $serviciosADeshabilitar) {
        Write-Host "Deshabilitando servicio: $servicio"
        if (Get-Service -Name $servicio -ErrorAction SilentlyContinue) {
            Stop-Service -Name $servicio -Force
            Set-Service -Name $servicio -StartupType Disabled
        }
    }

    # Deshabilitar telemetria y recopilacion de datos
    Write-Host "`nConfigurando politicas de privacidad..."
    $registryPaths = @{
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" = @{
            "AllowTelemetry" = 0
        }
        "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" = @{
            "AllowTelemetry" = 0
        }
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" = @{
            "ContentDeliveryAllowed" = 0
            "OemPreInstalledAppsEnabled" = 0
            "PreInstalledAppsEnabled" = 0
            "SilentInstalledAppsEnabled" = 0
            "SystemPaneSuggestionsEnabled" = 0
        }
        "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" = @{
            "DisableWindowsConsumerFeatures" = 1
        }
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Privacy" = @{
            "TailoredExperiencesWithDiagnosticDataEnabled" = 0
        }
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo" = @{
            "Enabled" = 0
        }
    }

    foreach ($path in $registryPaths.Keys) {
        if (!(Test-Path $path)) {
            New-Item -Path $path -Force | Out-Null
        }

        $registryPaths[$path].Keys | ForEach-Object {
            Set-ItemProperty -Path $path -Name $_ -Value $registryPaths[$path][$_]
        }
    }

    # Desinstalar Edge (opcional)
    Write-Host "`nDesea desinstalar Microsoft Edge? (si/no)"
    $desinstalarEdge = Read-Host

    if ($desinstalarEdge -eq 'si') {
        Write-Host "Desinstalando Microsoft Edge..."
        $edgePath = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application"
        if (Test-Path $edgePath) {
            $installerPath = Get-ChildItem -Path $edgePath -Filter "setup.exe" -Recurse | Select-Object -First 1
            if ($installerPath) {
                $process = Start-Process -FilePath $installerPath.FullName -ArgumentList "--uninstall --system-level --force-uninstall" -Wait -PassThru
                if ($process.ExitCode -ne 0) { throw "Edge setup ($($process.ExitCode))" }
            }
        }
    }

    # Desinstalar OneDrive (opcional)
    Write-Host "`nDesea desinstalar OneDrive? (si/no)"
    $desinstalarOneDrive = Read-Host

    if ($desinstalarOneDrive -eq 'si') {
        Write-Host "Desinstalando OneDrive..."
        # Use the installed uninstaller, never delete user or sync directories.
        $setup = @(
            "$env:SystemRoot\SysWOW64\OneDriveSetup.exe"
            "$env:SystemRoot\System32\OneDriveSetup.exe"
        ) | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
        if ($setup) {
            $process = Start-Process -FilePath $setup -ArgumentList '/uninstall' -Wait -PassThru
            if ($process.ExitCode -ne 0) {
                Write-Warning "La desinstalacion de OneDrive devolvio el codigo $($process.ExitCode)."
            }
        } else {
            Write-Warning "No se encontro el desinstalador de OneDrive; no se eliminaron archivos."
        }
    }

    if ((Read-Host "Vaciar la papelera? Esto elimina permanentemente su contenido. (si/no)") -eq 'si') {
        Clear-RecycleBin -Force -ErrorAction SilentlyContinue
    }

    # Ejecutar limpieza del sistema
    Write-Host "`nEjecutando limpieza del sistema..."
    if ((Read-Host "Abrir el Liberador de espacio para elegir elementos? (si/no)") -eq 'si') {
        Start-Process -FilePath "$env:SystemRoot\System32\cleanmgr.exe" -Wait
    }

    Write-Host "`nOptimizacion completada!"
    Write-Host "Se ha creado un archivo de registro en el escritorio con los detalles de las operaciones realizadas."
    Write-Host "Se recomienda reiniciar el sistema para aplicar todos los cambios."
    Write-Host "`nDesea reiniciar el sistema ahora? (si/no)"
    $reiniciar = Read-Host
}
catch {
    Write-Warning "Optimization stopped: $_"
    throw
}
finally {
    Stop-Transcript | Out-Null
}
if ($reiniciar -eq 'si') {
    Restart-Computer
}
