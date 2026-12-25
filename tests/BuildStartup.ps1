#Requires -Version 5.1
#Requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$testRoot = Join-Path ([IO.Path]::GetTempPath()) "WinForge test $([Guid]::NewGuid())"
New-Item -Path $testRoot -ItemType Directory | Out-Null

# Stop at the first prompt, before any ISO access, mounting or native tools.
function Read-Host { throw 'Reached media prompt' }

try {
    Copy-Item -LiteralPath "$root\WinForge.ps1" -Destination $testRoot
    Copy-Item -LiteralPath "$root\src" -Destination $testRoot -Recurse
    $stub = New-Item -Path "$testRoot\oscdimg.exe" -ItemType File
    $drive = 90..67 | ForEach-Object { [string][char]$_ } | Where-Object {
        -not (Get-PSDrive -Name $_ -ErrorAction SilentlyContinue)
    } | Select-Object -First 1
    if (!$drive) { throw 'No unused drive letter available for the scratch test.' }
    # A script-scoped PowerShell drive keeps both cases inside the disposable folder.
    $alternate = New-Item -Path "$testRoot\alternate" -ItemType Directory
    New-PSDrive -Name $drive -PSProvider FileSystem -Root $alternate.FullName -Scope Script | Out-Null
    foreach ($options in @(@{}, @{ ScratchDisk = $drive })) {
        $expectedRoot = if ($options.ScratchDisk) { $alternate.FullName } else { $testRoot }
        try {
            & "$testRoot\WinForge.ps1" -Profile UltraLite -CompactInstall -OscdimgPath $stub.FullName @options 3>$null 6>$null
            throw 'Build returned before the media prompt.'
        } catch {
            if ($_.Exception.Message -ne 'Reached media prompt') { throw }
        }
        $work = @(Get-ChildItem -LiteralPath $expectedRoot -Directory -Filter 'winforge-build-*')
        if ($work.Count -ne 1 -or
            !(Test-Path -LiteralPath "$($work[0].FullName)\winforge.log" -PathType Leaf) -or
            !(Test-Path -LiteralPath "$($work[0].FullName)\tiny10" -PathType Container)) {
            throw "Missing build workspace, log or media folder in $expectedRoot"
        }
    }
    Write-Host 'Build startup passed with default and explicit scratch drives.'
} finally {
    Remove-Item -LiteralPath $testRoot -Recurse -Force
}
