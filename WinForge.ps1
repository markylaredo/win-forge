#Requires -Version 5.1
param(
    [ValidatePattern('^[C-Z]$')]
    [string]$ScratchDisk,
    [switch]$CompactInstall,
    [switch]$ResetBase,
    [string]$OscdimgPath,
    [ValidateSet('Balanced','Gaming','Enterprise','UltraLite')]
    [string]$Profile = 'Balanced',
    [string[]]$KeepApp = @(),
    [switch]$Preview,
    [ValidateSet('en','es')]
    [string]$Language = 'en'
)

$ErrorActionPreference = 'Stop'
$plan = & "$PSScriptRoot\src\Get-WinForgePlan.ps1" -Profile $Profile -KeepApp $KeepApp -CompactInstall:$CompactInstall -ResetBase:$ResetBase
if ($Preview) {
    return $plan
}

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'WinForge requires an elevated Windows PowerShell session for building. Use -Preview to view the app list.'
}

$spanish = $Language -eq 'es'
# Each build owns its own paths, including its transcript and registry names.
$scratchRoot = if ($ScratchDisk) { "${ScratchDisk}:\" } else { $PSScriptRoot }
$runId = [Guid]::NewGuid().ToString('N')
$ScratchDisk = Join-Path $scratchRoot "winforge-build-$runId"
New-Item -ItemType Directory -Path $ScratchDisk | Out-Null
$logPath = Join-Path $ScratchDisk 'winforge.log'
$mountPath = Join-Path $ScratchDisk 'scratchdir'
$mountAttempted = $false
$loadedHives = @()
$transcriptStarted = $false

function Invoke-CheckedNative {
    param([string]$FilePath, [string[]]$Arguments)
    & $FilePath @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$FilePath failed (exit code $LASTEXITCODE)."
    }
}

function Read-ImageIndex {
    param([string]$ImagePath)
    $indexPrompt = if ($spanish) { 'Indice de imagen' } else { 'Image index' }
    $images = @(Get-WindowsImage -ImagePath $ImagePath)
    if ($images.Count -eq 0) { throw "No images found: $ImagePath" }
    $images | Select-Object ImageIndex, ImageName | Format-Table -AutoSize | Out-Host
    do {
        $selectedIndex = 0
        $answer = Read-Host $indexPrompt
        $valid = [int]::TryParse($answer, [ref]$selectedIndex) -and ($images.ImageIndex -contains $selectedIndex)
    } until ($valid)
    return $selectedIndex
}

try {
    Start-Transcript -Path $logPath | Out-Null
    $transcriptStarted = $true
    Write-Host "WinForge: $ScratchDisk"
    Write-Host "WinForge / $Profile"
    $plan.RemoveIfPresent | Out-Host

    $hostArchitecture = $Env:PROCESSOR_ARCHITECTURE
    if (-not $OscdimgPath) {
        $programFiles = if (${env:ProgramFiles(x86)}) { ${env:ProgramFiles(x86)} } else { $env:ProgramFiles }
        $ADKDepTools = Join-Path $programFiles "Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\$hostArchitecture\Oscdimg"
        $OscdimgPath = Join-Path $ADKDepTools 'oscdimg.exe'
    }
    if (-not (Test-Path -LiteralPath $OscdimgPath -PathType Leaf)) {
        throw "Install the Microsoft Windows ADK Deployment Tools, or specify -OscdimgPath."
    }
    $OSCDIMG = (Resolve-Path -LiteralPath $OscdimgPath).ProviderPath

    New-Item -ItemType Directory -Path "$ScratchDisk\tiny10" | Out-Null

    $prompt = if ($spanish) { 'Unidad de la ISO montada (C-Z)' } else { 'Mounted ISO drive letter (C-Z)' }
    do {
        $letter = (Read-Host $prompt).Trim()
    } until ($letter -match '^[C-Z]$')
    $DriveLetter = "${letter}:"
    if ([IO.DriveInfo]::new("$DriveLetter\").DriveType -ne [IO.DriveType]::CDRom) {
        throw "Expected a mounted DVD ISO ($DriveLetter)."
    }
    if (Test-Path -LiteralPath "$DriveLetter\autounattend.xml") {
        throw 'Source contains an unattended setup file. Use original installation media.'
    }
    if ([IO.Path]::GetPathRoot($ScratchDisk).TrimEnd('\') -ieq $DriveLetter) {
        throw "The source media and build workspace must be on different drives."
    }
    $sourceWim = "$DriveLetter\sources\install.wim"
    $sourceEsd = "$DriveLetter\sources\install.esd"
    if (-not (Test-Path -LiteralPath "$DriveLetter\sources\boot.wim" -PathType Leaf)) {
        throw "Missing boot.wim on $DriveLetter."
    }
    if (Test-Path -LiteralPath $sourceWim -PathType Leaf) {
        $sourceImage = $sourceWim
    } elseif (Test-Path -LiteralPath $sourceEsd -PathType Leaf) {
        $sourceImage = $sourceEsd
    } else {
        throw "Missing install.wim or install.esd on $DriveLetter."
    }
    foreach ($bootFile in @('boot\etfsboot.com', 'efi\microsoft\boot\efisys.bin')) {
        if (-not (Test-Path -LiteralPath (Join-Path "$DriveLetter\" $bootFile) -PathType Leaf)) {
            throw "Missing boot file: $bootFile."
        }
    }
    $index = Read-ImageIndex -ImagePath $sourceImage

    if ($CompactInstall) {
        $selectedImage = Get-WindowsImage -ImagePath $sourceImage -Index $index
        if ([string]$selectedImage.Architecture -notin @('9', 'amd64', 'x64')) {
            throw "CompactInstall currently supports x64 images only."
        }
        if (-not (Test-Path -LiteralPath "$PSScriptRoot\autounattend.xml" -PathType Leaf)) {
            throw "Missing autounattend.xml."
        }
    }

    if ($spanish) { Write-Host 'Copiando imagen de Windows...' } else { Write-Host 'Copying Windows image...' }
    Copy-Item -Path "$DriveLetter\*" -Destination "$ScratchDisk\tiny10" -Recurse -Force | Out-Null
    $wimFilePath = "$ScratchDisk\tiny10\sources\install.wim"
    $copiedEsd = "$ScratchDisk\tiny10\sources\install.esd"
    if ($sourceImage -eq $sourceEsd) {
        Export-WindowsImage -SourceImagePath $sourceEsd -SourceIndex $index -DestinationImagePath $wimFilePath -CompressionType Maximum -CheckIntegrity
        $index = 1
    }
    if (Test-Path -LiteralPath $copiedEsd -PathType Leaf) {
        Set-ItemProperty -LiteralPath $copiedEsd -Name IsReadOnly -Value $false
        Remove-Item -LiteralPath $copiedEsd -Force
    }

    if ($spanish) { Write-Host 'Montando imagen de Windows...' } else { Write-Host 'Mounting Windows image. This may take a while.' }
    Set-ItemProperty -LiteralPath $wimFilePath -Name IsReadOnly -Value $false

    New-Item -ItemType Directory -Path $mountPath | Out-Null
    $mountAttempted = $true
    Mount-WindowsImage -ImagePath $wimFilePath -Index $index -Path $mountPath


    $packagesToRemove = Get-AppxProvisionedPackage -Path $mountPath | Where-Object {
        $_.DisplayName -in $plan.RemoveIfPresent
    }
    foreach ($package in $packagesToRemove) {
        Write-Host "Appx (-) $($package.PackageName)"
        Remove-AppxProvisionedPackage -Path $mountPath -PackageName $package.PackageName | Out-Null
    }

    Write-Host "Registry / Registro"
    $userHive = "HKLM\WinForge_${runId}_NTUSER"
    $softwareHive = "HKLM\WinForge_${runId}_SOFTWARE"
    Invoke-CheckedNative -FilePath "$env:SystemRoot\System32\reg.exe" -Arguments @('load', $userHive, "$mountPath\Users\Default\ntuser.dat") | Out-Null
    $loadedHives += $userHive
    Invoke-CheckedNative -FilePath "$env:SystemRoot\System32\reg.exe" -Arguments @('load', $softwareHive, "$mountPath\Windows\System32\config\SOFTWARE") | Out-Null
    $loadedHives += $softwareHive

    Write-Host "ContentDeliveryManager"
    Invoke-CheckedNative -FilePath "$env:SystemRoot\System32\reg.exe" -Arguments @('add', "$userHive\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager", '/v', 'OemPreInstalledAppsEnabled', '/t', 'REG_DWORD', '/d', '0', '/f') | Out-Null
    Invoke-CheckedNative -FilePath "$env:SystemRoot\System32\reg.exe" -Arguments @('add', "$userHive\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager", '/v', 'PreInstalledAppsEnabled', '/t', 'REG_DWORD', '/d', '0', '/f') | Out-Null
    Invoke-CheckedNative -FilePath "$env:SystemRoot\System32\reg.exe" -Arguments @('add', "$userHive\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager", '/v', 'SilentInstalledAppsEnabled', '/t', 'REG_DWORD', '/d', '0', '/f') | Out-Null
    Invoke-CheckedNative -FilePath "$env:SystemRoot\System32\reg.exe" -Arguments @('add', "$softwareHive\Policies\Microsoft\Windows\CloudContent", '/v', 'DisableWindowsConsumerFeatures', '/t', 'REG_DWORD', '/d', '1', '/f') | Out-Null

    Write-Host "Privacy / Privacidad"
    Invoke-CheckedNative -FilePath "$env:SystemRoot\System32\reg.exe" -Arguments @('add', "$userHive\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo", '/v', 'Enabled', '/t', 'REG_DWORD', '/d', '0', '/f') | Out-Null
    Invoke-CheckedNative -FilePath "$env:SystemRoot\System32\reg.exe" -Arguments @('add', "$softwareHive\Microsoft\Windows\CurrentVersion\Privacy", '/v', 'TailoredExperiencesWithDiagnosticDataEnabled', '/t', 'REG_DWORD', '/d', '0', '/f') | Out-Null
    Invoke-CheckedNative -FilePath "$env:SystemRoot\System32\reg.exe" -Arguments @('add', "$softwareHive\Policies\Microsoft\Windows\DataCollection", '/v', 'AllowTelemetry', '/t', 'REG_DWORD', '/d', '0', '/f') | Out-Null

    foreach ($hive in @($loadedHives)) {
        Invoke-CheckedNative -FilePath "$env:SystemRoot\System32\reg.exe" -Arguments @('unload', $hive) | Out-Null
        $loadedHives = @($loadedHives | Where-Object { $_ -ne $hive })
    }

    if ($spanish) { Write-Host 'Limpiando imagen...' } else { Write-Host 'Cleaning up image...' }
    $cleanupArgs = @("/Image:$mountPath", '/Cleanup-Image', '/StartComponentCleanup')
    if ($ResetBase) {
        Write-Warning "ResetBase prevents uninstalling updates already included in the image."
        $cleanupArgs += '/ResetBase'
    }
    Invoke-CheckedNative -FilePath "$env:SystemRoot\System32\dism.exe" -Arguments $cleanupArgs

    if ($spanish) { Write-Host 'Desmontando imagen...' } else { Write-Host 'Unmounting image...' }
    Dismount-WindowsImage -Path $mountPath -Save
    $mountAttempted = $false

    if ($spanish) { Write-Host 'Exportando imagen...' } else { Write-Host 'Exporting image...' }
    Export-WindowsImage -SourceImagePath "$ScratchDisk\tiny10\sources\install.wim" -SourceIndex $index -DestinationImagePath "$ScratchDisk\tiny10\sources\install2.wim" -CompressionType Maximum -CheckIntegrity
    Remove-Item -LiteralPath "$ScratchDisk\tiny10\sources\install.wim" -Force | Out-Null
    Rename-Item -LiteralPath "$ScratchDisk\tiny10\sources\install2.wim" -NewName "install.wim" | Out-Null

    if ($CompactInstall) {
        Copy-Item -LiteralPath "$PSScriptRoot\autounattend.xml" -Destination "$ScratchDisk\tiny10\autounattend.xml" -Force
    }

    # Create timestamp for ISO filename
    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $isoName = "WinForge_${Profile}_${timestamp}_$($runId.Substring(0, 8)).iso"
    $isoPath = Join-Path $PSScriptRoot $isoName
    $partialIsoPath = "$isoPath.partial"

    Write-Host "ISO: $isoPath"

    # Create the ISO using oscdimg
    & "$OSCDIMG" '-m' '-o' '-u2' '-udfver102' "-bootdata:2#p0,e,b$ScratchDisk\tiny10\boot\etfsboot.com#pEF,e,b$ScratchDisk\tiny10\efi\microsoft\boot\efisys.bin" "$ScratchDisk\tiny10" "$partialIsoPath"

    if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $partialIsoPath -PathType Leaf) -and (Get-Item -LiteralPath $partialIsoPath).Length -gt 0) {
        Move-Item -LiteralPath $partialIsoPath -Destination $isoPath
    } else {
        throw "Oscdimg failed or produced an empty ISO (exit $LASTEXITCODE)."
    }

    Get-FileHash -LiteralPath $isoPath -Algorithm SHA256 | Format-List | Out-Host

    # Clean up
    Remove-Item -LiteralPath "$ScratchDisk\tiny10" -Recurse -Force | Out-Null
    if (Test-Path -LiteralPath $mountPath) { Remove-Item -LiteralPath $mountPath -Recurse -Force | Out-Null }

    Write-Host "ISO: $isoPath"
    Write-Host "Log: $logPath"

}
catch {
    Write-Warning "Build failed: $_"
    Write-Warning "Diagnostic workspace retained: $ScratchDisk"
    throw
}
finally {
    foreach ($hive in @($loadedHives)) {
        try {
            Invoke-CheckedNative -FilePath "$env:SystemRoot\System32\reg.exe" -Arguments @('unload', $hive) | Out-Null
        } catch {
            Write-Warning "Could not unload $hive : $_"
        }
    }
    if ($mountAttempted) {
        try {
            Dismount-WindowsImage -Path $mountPath -Discard -ErrorAction Stop | Out-Null
        } catch {
            Write-Warning "Could not discard mount at $mountPath : $_"
        }
    }
    if ($transcriptStarted) { Stop-Transcript | Out-Null }
}
