#Requires -Version 5.1
#Requires -RunAsAdministrator

# Windows 10 Optimizer Script - Live System
# WinForge

# Start logging
$dateTime = Get-Date -Format "yyyy-MM-dd-HH-mm-ss"
$ErrorActionPreference = 'Stop'
$desktopPath = [Environment]::GetFolderPath('Desktop')
Start-Transcript -Path "$desktopPath\windows10_optimization_$dateTime.log"

try {
    # Configure window title
    $Host.UI.RawUI.WindowTitle = "Windows 10 Optimizer"
    Clear-Host
    Write-Host "Welcome to Windows 10 Optimizer! WinForge"
    Write-Host "WARNING: This script will modify system settings. It's recommended to create a restore point before continuing."
    if ((Read-Host "Remove apps for the current account and change system services and policies? (yes/no)") -ne 'yes') { return }
    Write-Host "Would you like to create a restore point now? (yes/no)"
    $createRestore = Read-Host

    if ($createRestore -eq 'yes') {
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop
        Checkpoint-Computer -Description "Before Windows 10 Optimization" -RestorePointType "MODIFY_SETTINGS" -WarningAction Stop -ErrorAction Stop
        Write-Host "Restore point created successfully."
    }

    Write-Host "`nStarting optimization process...`n"

    # Remove unwanted preinstalled apps
    Write-Host "Removing preinstalled applications..."
    $appsToRemove = @(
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

    foreach ($app in $appsToRemove) {
        Write-Host "Removing $app"
        Get-AppxPackage -Name $app | Remove-AppxPackage
    }

    # Disable non-essential services
    Write-Host "`nDisabling non-essential services..."
    $servicesToDisable = @(
        "DiagTrack",                # Windows Telemetry
        "dmwappushservice"         # WAP Push Message Routing Service
    )

    foreach ($service in $servicesToDisable) {
        Write-Host "Disabling service: $service"
        if (Get-Service -Name $service -ErrorAction SilentlyContinue) {
            Stop-Service -Name $service -Force
            Set-Service -Name $service -StartupType Disabled
        }
    }

    # Disable telemetry and data collection
    Write-Host "`nConfiguring privacy policies..."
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

    # Uninstall Edge (optional)
    Write-Host "`nWould you like to uninstall Microsoft Edge? (yes/no)"
    $uninstallEdge = Read-Host

    if ($uninstallEdge -eq 'yes') {
        Write-Host "Uninstalling Microsoft Edge..."
        $edgePath = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application"
        if (Test-Path $edgePath) {
            $installerPath = Get-ChildItem -Path $edgePath -Filter "setup.exe" -Recurse | Select-Object -First 1
            if ($installerPath) {
                $process = Start-Process -FilePath $installerPath.FullName -ArgumentList "--uninstall --system-level --force-uninstall" -Wait -PassThru
                if ($process.ExitCode -ne 0) { throw "Edge setup ($($process.ExitCode))" }
            }
        }
    }

    # Uninstall OneDrive (optional)
    Write-Host "`nWould you like to uninstall OneDrive? (yes/no)"
    $uninstallOneDrive = Read-Host

    if ($uninstallOneDrive -eq 'yes') {
        Write-Host "Uninstalling OneDrive..."
        # Use the installed uninstaller, never delete user or sync directories.
        $setup = @(
            "$env:SystemRoot\SysWOW64\OneDriveSetup.exe"
            "$env:SystemRoot\System32\OneDriveSetup.exe"
        ) | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
        if ($setup) {
            $process = Start-Process -FilePath $setup -ArgumentList '/uninstall' -Wait -PassThru
            if ($process.ExitCode -ne 0) {
                Write-Warning "OneDrive uninstall returned exit code $($process.ExitCode)."
            }
        } else {
            Write-Warning "OneDrive uninstaller not found; no files were deleted."
        }
    }

    if ((Read-Host "Empty the Recycle Bin? This permanently deletes its contents. (yes/no)") -eq 'yes') {
        Clear-RecycleBin -Force -ErrorAction SilentlyContinue
    }

    # Run system cleanup
    Write-Host "`nRunning system cleanup..."
    if ((Read-Host "Open Disk Cleanup to choose items? (yes/no)") -eq 'yes') {
        Start-Process -FilePath "$env:SystemRoot\System32\cleanmgr.exe" -Wait
    }

    Write-Host "`nOptimization completed!"
    Write-Host "A log file has been created on your desktop with operation details."
    Write-Host "It's recommended to restart the system to apply all changes."
    Write-Host "`nWould you like to restart the system now? (yes/no)"
    $restart = Read-Host
}
catch {
    Write-Warning "Optimization stopped: $_"
    throw
}
finally {
    Stop-Transcript | Out-Null
}
if ($restart -eq 'yes') {
    Restart-Computer
}
