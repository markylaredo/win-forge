#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$entry = Join-Path $root 'WinForge.ps1'
$files = Get-ChildItem -LiteralPath $root, "$root\src", $PSScriptRoot -Filter '*.ps1' -File
foreach ($file in $files) {
    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$errors)
    if ($errors.Count) { throw "$($file.Name) $($errors -join ' / ')" }
    if ($file.DirectoryName -eq $PSScriptRoot) { continue }
    $source = Get-Content -LiteralPath $file.FullName -Raw
    if ($source -match 'Set-ExecutionPolicy') { throw $file.Name }
    if ($file.Name -like 'windows10-optimizer*' -and $source -match 'Remove-Item|WSearch|-AllUsers|Remove-AppxProvisionedPackage') {
        throw "Unexpected deletion, Search or cross-account change in $file"
    }
}

$builder = Get-Content -LiteralPath $entry -Raw
foreach ($required in @('[Guid]::NewGuid()', 'finally {', 'Dismount-WindowsImage -Path $mountPath -Discard', 'Get-AppxProvisionedPackage -Path', 'Get-FileHash -LiteralPath $isoPath -Algorithm SHA256')) {
    if (-not $builder.Contains($required)) { throw "Missing $required" }
}
[xml]$answer = Get-Content -LiteralPath (Join-Path $root 'autounattend.xml') -Raw
if ($answer.SelectNodes("//*[local-name()='Compact' and text()='true']").Count -ne 1) { throw 'Expected Compact OS' }
if ($answer.SelectNodes("//*[local-name()='DynamicUpdate' or local-name()='OOBE' or local-name()='UserData']").Count) {
    throw 'Unexpected setup overrides'
}

$counts = @{ Balanced = 6; Gaming = 8; UltraLite = 14; Enterprise = 4 }
$before = @(Get-ChildItem -LiteralPath $root -Force | Select-Object -ExpandProperty Name)
foreach ($name in $counts.Keys) {
    $plan = & $entry -Profile $name -Preview
    $apps = $plan.RemoveIfPresent
    if ($plan.Profile -ne $name -or $apps.Count -ne $counts[$name] -or $plan.ResetBase -or $plan.CompactInstall) {
        throw "Unexpected defaults for $name"
    }
    if (($apps -match 'Xbox|Gaming|WindowsStore|AppInstaller|Defender|Edge|OneDrive') -or @($apps | Sort-Object -Unique).Count -ne $apps.Count) {
        throw "Protected or duplicate target in $name"
    }
}
if ((& $entry -Preview).Profile -ne 'Balanced') { throw 'Unexpected default' }
foreach ($lang in @('en','es')) {
    $plan = & "$root\tiny10maker-$lang.ps1" -Preview -Profile UltraLite -KeepApp Microsoft.WindowsMaps -CompactInstall
    if ($plan.RemoveIfPresent.Count -ne 13 -or 'Microsoft.WindowsMaps' -in $plan.RemoveIfPresent -or !$plan.CompactInstall) {
        throw "KeepApp or argument forwarding failed for $lang"
    }
}
$rejected = $false
try { & $entry -Preview -KeepApp 'Microsoft.*' | Out-Null }
catch { $rejected = $_.Exception.Message -like '*KeepApp*' }
if (!$rejected) { throw 'A wildcard KeepApp must fail' }
$after = @(Get-ChildItem -LiteralPath $root -Force | Select-Object -ExpandProperty Name)
if (Compare-Object $before $after) { throw 'Preview modified the repository' }
Write-Host 'Syntax, safety and profile preview checks passed.'

# Preview exits before the build creates a workspace. Test that path separately.
$principal = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    & "$PSScriptRoot\BuildStartup.ps1"
} elseif ($env:GITHUB_ACTIONS -eq 'true') {
    throw 'Windows CI must exercise build startup with administrator rights.'
} else {
    Write-Host 'Skipped build startup (requires elevation).'
}
