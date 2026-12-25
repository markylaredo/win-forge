#Requires -Version 5.1
# Shared read-only plan. The preview and the builder use this same list.
param(
    [ValidateSet('Balanced','Gaming','Enterprise','UltraLite')]
    [string]$Profile = 'Balanced',
    [string[]]$KeepApp = @(),
    [switch]$CompactInstall,
    [switch]$ResetBase
)

$apps = @(
    'Microsoft.BingNews'
    'Microsoft.BingWeather'
    'Microsoft.Getstarted'
    'Microsoft.MicrosoftSolitaireCollection'
)
if ($Profile -ne 'Enterprise') {
    $apps += 'Microsoft.MicrosoftOfficeHub'
    $apps += 'Microsoft.People'
}
if ($Profile -in @('Gaming', 'UltraLite')) {
    $apps += 'Microsoft.WindowsMaps'
    $apps += 'Microsoft.YourPhone'
}
if ($Profile -eq 'UltraLite') {
    $apps += @(
        'Microsoft.GetHelp'
        'Microsoft.WindowsFeedbackHub'
        'Microsoft.WindowsSoundRecorder'
        'Microsoft.ZuneMusic'
        'Microsoft.ZuneVideo'
        'microsoft.windowscommunicationsapps'
    )
}

foreach ($name in $KeepApp) {
    if ($name -notin $apps) {
        throw "KeepApp '$name' is not a removal target in $Profile. Check the exact package name."
    }
}
[pscustomobject]@{
    Profile = $Profile
    RemoveIfPresent = @($apps | Where-Object { $_ -notin $KeepApp })
    CompactInstall = [bool]$CompactInstall
    ResetBase = [bool]$ResetBase
}
