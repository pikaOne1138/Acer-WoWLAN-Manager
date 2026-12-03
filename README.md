# Acer WoWLAN Manager

English · [繁體中文](README.zh-TW.md)

Enables the UEFI **Wake on WLAN and BT Enable** setting on the **Acer Nitro N50-620 with BIOS R01-A4**. Wake on WLAN (WoWLAN) from S3 sleep was verified on a test system with an Intel AX201 adapter.

## Commands

| Action | Function |
| --- | --- |
| `Status` | Show the current WoWLAN and DeepSx settings. |
| `Enable` | Back up the UEFI variable, enable WoWLAN after confirmation, and verify the write. |
| `Verify` | Check whether WoWLAN remains enabled after a reboot. |
| `Restore` | Restore the WoWLAN setting from a backup made on the same PC. |

## Usage

Open Windows PowerShell as administrator in the project folder. Run `Status` to inspect the settings, `Enable` to turn on WoWLAN, and `Verify` after rebooting. Use `Restore` when you need to revert the setting.

```powershell
.\Acer-WoWLAN-Manager.ps1 -Action Status
.\Acer-WoWLAN-Manager.ps1 -Action Enable
.\Acer-WoWLAN-Manager.ps1 -Action Verify
.\Acer-WoWLAN-Manager.ps1 -Action Restore -Backup '.\backups\<backup-folder>\metadata.json'
```

Changing UEFI NVRAM can prevent the PC from booting. Before typing `WRITE`, confirm you have a way to recover the PC in person, copy the backup to another device, and make sure you have the BitLocker recovery key if the system drive is encrypted. Keep your backup private because it contains the machine UUID.
