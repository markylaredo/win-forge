# WinForge

PowerShell toolkit for customizing **Windows 10 installation media**. The ISO builder works on an offline copy. The separate optimizer changes the running PC.

This fork builds on [Tiny10 Builder by amaganon](https://github.com/amaganon/tiny10builder), adapted from [NTDEV's Tiny11 Builder](https://github.com/ntdevlabs/tiny11builder). Windows 11 support and performance gains have not been verified.

## Preview the app list

From the repository directory in Windows PowerShell 5.1, run the preview without elevation, the ADK or an ISO.

```powershell
.\WinForge.ps1 -Preview
(.\WinForge.ps1 -Profile UltraLite -Preview).RemoveIfPresent
.\WinForge.ps1 -Profile UltraLite -KeepApp Microsoft.WindowsMaps -Preview
```

Preview lists candidate packages and flags. It does not inspect an image. Only exact matches found in the selected edition are removed. Use `-KeepApp` with one or more comma-separated target names. Unknown names stop the build.

| Profile | Removal targets |
| --- | --- |
| Enterprise | Bing News, Weather, Get Started and Solitaire |
| Balanced (default) | Enterprise list plus Office Hub and People |
| Gaming | Balanced list plus Maps and Phone Link |
| UltraLite | Gaming list plus Get Help, Feedback Hub, Sound Recorder, Groove Music, Movies & TV and Mail/Calendar |

All profiles leave Xbox, Game Bar, Store, Edge and OneDrive off the removal list. The builder also applies the inherited sponsored content and diagnostic data policies to the offline image and cleans superseded components. Policy effects depend on the edition. Profiles do not change services on the host.

## Build a Windows 10 ISO

1. Use a disposable Windows test environment. Install Microsoft Windows ADK Deployment Tools. The builder uses the installed Oscdimg by default and ignores the inherited bundled executable.
2. Mount an original [Windows 10 ISO](https://www.microsoft.com/software-download/windows10) in Explorer. Use media containing boot.wim, install.wim or install.esd, and both BIOS and UEFI boot files. Split WIMs are unsupported.
3. Review the scripts. Open elevated Windows PowerShell 5.1 in a writable checkout and run the following command. Choose the mounted drive letter and edition when prompted.

```powershell
.\WinForge.ps1 -Profile Balanced
```

Use `-ScratchDisk D` for another working drive, or `-OscdimgPath` for a trusted ADK executable in a custom location. Allow enough space for the copied media, WIM export and ISO. The original English and Spanish launchers forward the same parameters.

- `-CompactInstall` includes the x64 Compact OS answer file. Ordinary builds leave Windows Setup unchanged.
- `-ResetBase` prevents uninstalling updates already integrated into the image. Leave this off unless you accept that tradeoff.

The script publishes a uniquely named ISO beside the script after checking Oscdimg's exit code and file size. It prints the SHA-256 digest and keeps a transcript in `winforge-build-<id>`. A digest alone does not verify bootability. On failure, check the log, any .partial file and cleanup warnings. Confirm dismount and hive unload before deleting the failed workspace.

Run `.\tests\Validate.ps1` for syntax and preview checks. Follow the [VM checklist](tests/VM-VALIDATION.md) before deployment.

## Live optimizer

The optional [English](windows10-optimizer-docs-en.md) and [Spanish](windows10-optimizer-docs.md) scripts have a separate fixed app list. They require elevation and can change machine-wide policies and services. Back up first. They are never invoked by the ISO builder.

## Español

WinForge crea una ISO personalizada de Windows 10. La vista previa muestra las aplicaciones candidatas sin montar la imagen ni solicitar privilegios de administrador.

```powershell
(.\tiny10maker-es.ps1 -Profile UltraLite -Preview).RemoveIfPresent
.\tiny10maker-es.ps1 -Profile UltraLite -KeepApp Microsoft.WindowsMaps
```

Para compilar, instale las herramientas de implementación del Windows ADK, monte una ISO original y ejecute el segundo comando en Windows PowerShell 5.1 como administrador. Elija la unidad y la edición. El perfil predeterminado es Balanced. El parámetro opcional `-ResetBase` impide desinstalar las actualizaciones integradas. Pruebe el resultado en una máquina virtual. El optimizador del sistema instalado es independiente.
