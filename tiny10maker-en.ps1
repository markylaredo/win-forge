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
    [switch]$Preview
)
& "$PSScriptRoot\WinForge.ps1" -Language en @PSBoundParameters
