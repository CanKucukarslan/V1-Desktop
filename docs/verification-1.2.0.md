# V1 Desktop 1.2.0 · Windows x64

[Download this release](https://github.com/CanKucukarslan/V1-Desktop/releases/tag/v1.2.0)

On 27 December 2026 the maintainer downloaded both release files from GitHub and ran individual Microsoft Defender Antivirus scans. **No threats were detected** in either download, the extracted desktop executable, the installed copy, the setup payload or the window helper. Engine `1.1.26110.10`, security intelligence `1.467.188.0`.

This is a local scan of these exact files at one point in time. It cannot guarantee that a file is safe. You can repeat the scan using Microsoft Defender on your own PC.

## SHA-256

| File | SHA-256 |
| --- | --- |
| V1-Desktop-Kurulum.exe | `87db830c0856685f90425c5c6d2a814f073548df620e55c8f86a58687e898958` |
| V1-Desktop-Portable.zip | `79ac34c726a74850009426d52f28822bf61af37d3d6e3f3d087816cd167ec049` |
| V1-Desktop.exe (installed or extracted) | `24cd6cee01ed9ac21415c86670cbd7136b90cd8314d2558f9dc02ef003d0790a` |

Open PowerShell in the download folder and run the command for your file. Compare the full result with the matching row above.

```powershell
Get-FileHash .\V1-Desktop-Kurulum.exe -Algorithm SHA256
Get-FileHash .\V1-Desktop-Portable.zip -Algorithm SHA256
```

## Installer correction

The first installer labelled 1.2.0 contained the 1.1.0 application. It was replaced on 27 December 2026. If you downloaded that early installer, close V1 and run the corrected installer once. The ZIP did not change. Check the actual application version in PowerShell with this command.

```powershell
(Get-Item "$env:LOCALAPPDATA\Programs\V1 Desktop\V1-Desktop.exe").VersionInfo.FileVersion
```

For this release the result should be `1.2.0.0`. The installed executable matched the portable one byte for byte. A test build with its version set to 1.1.9 downloaded the public release, verified the executable, replaced itself and restarted into 1.2.0. The in-app updater uses a detached signature. The installer does not carry a Windows Authenticode signature.
