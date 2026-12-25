# Windows VM validation (required before release)

Use a disposable Windows host VM with the Microsoft Windows ADK Deployment Tools
installed and authentic Windows 10 installation media. Do not run the live
optimizer on a production PC first. This checklist is not an executed test report.

## ISO builder

1. Run `powershell.exe -NoProfile -File .\tests\Validate.ps1`.
2. Test Windows 10 22H2 x64 WIM media and ESD media separately. Select a non-first
   edition in each. Verify the generated installer offers the selected edition,
   and install it in a disposable VM.
3. Run two builds with the same scratch drive; check distinct directories,
   logs and ISO filenames. Confirm no pre-existing folders are deleted.
4. Enter an invalid drive, a drive without boot files, and invalid image indexes.
   Verify no WIM is mounted for invalid source media, and invalid indexes re-prompt.
5. Simulate an error after mounting (e.g., deny access to an optional component
   in a disposable test image). Confirm the build terminates, owned hives unload,
   the owned mount is discarded, and the diagnostic workspace remains.
6. For a successful ISO, compare its printed SHA-256 with Get-FileHash and verify
   UEFI and BIOS boot. A failed oscdimg attempt must not be published as a final ISO.
7. Test the default build and `-CompactInstall` separately. Check that default
   installation retains normal setup screens, and compact installation only
   changes the intended compact setting.
8. Validate Windows Update, Defender, Firewall, Search, Store, activation,
   audio, networking and drivers. Validate gaming features if relevant.
9. Test `-ResetBase` and the four profiles separately. Do not assume their
   compatibility based on the default build.

10. Compare the app list for UltraLite with and without `-KeepApp Microsoft.WindowsMaps`.
    Check actual packages on media with Maps provisioned. Check that Xbox, Store,
    OneDrive and Edge remain available when present in the stock image.

## Live optimizer

1. Make a VM snapshot and place dummy files in the local OneDrive folder and
   Recycle Bin. Decline Recycle Bin cleanup and opt into OneDrive uninstall.
2. Verify OneDrive files remain intact and the cleanup decision is honored.
3. Verify Windows Search remains configured as before, and no execution policy
   was changed.
4. Decline OneDrive, Edge and all optional cleanup; verify those paths are skipped.
5. Simulate a restore-point error and verify the optimizer stops rather than
   falsely reporting that a backup was created.

## Before claiming a performance gain

Compare fresh stock and customized installations using the same edition,
updates, drivers, assigned RAM and disk. Record ISO size, installed footprint,
idle RAM after settling, boot time, and update/driver compatibility. Do not
claim savings until measured.
