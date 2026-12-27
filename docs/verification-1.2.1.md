# V1 Desktop 1.2.1 · Windows x64

[Download the release](https://github.com/CanKucukarslan/V1-Desktop/releases/tag/v1.2.1)

On 27 December 2026, Microsoft Defender Antivirus detected no threats in the installer, its embedded setup payload, the portable ZIP, the extracted executable or the window helper. The scans used engine `1.1.26110.10` and security intelligence `1.467.195.0`. These results apply to the files below at the time of the scans. A scan cannot guarantee that a file is safe.

## SHA-256

| File | SHA-256 |
| --- | --- |
| V1-Desktop-Kurulum.exe | `b980003734b450045ce6ac127e349516712dfc4ecef2858dd6fb6678f7c7bd6f` |
| V1-Desktop-Portable.zip | `bde16d45d483c0865031e04919207d777990df2d2206eb4742fcfb95ef8394f7` |
| V1-Desktop.exe | `d201ecdcb6807821f5cadb3124a25f93093c9bddb44b7f1a70b149688680415e` |

Run these commands in PowerShell from the download folder and compare the full hashes with the table.

```powershell
Get-FileHash .\V1-Desktop-Kurulum.exe -Algorithm SHA256
Get-FileHash .\V1-Desktop-Portable.zip -Algorithm SHA256
```

The installer payload and portable ZIP contain identical copies of `V1-Desktop.exe` with file version `1.2.1.0`. The portable executable’s detached signature was verified with the [publisher public key](../native/release-public.xml). The setup wizard does not carry a Windows Authenticode signature.
