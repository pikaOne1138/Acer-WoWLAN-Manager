# Acer WoWLAN Manager

[English](README.md) · 繁體中文

在 **Acer Nitro N50-620（BIOS R01-A4）** 啟用 UEFI 的 **Wake on WLAN and BT Enable**。已在搭載 Intel AX201 的測試機上驗證 S3 無線喚醒。

## 功能

| 指令 | 功能 |
| --- | --- |
| `Status` | 查詢 WoWLAN 與 DeepSx 設定。 |
| `Enable` | 備份 UEFI 變數，確認後啟用 WoWLAN 並驗證寫入結果。 |
| `Verify` | 檢查重開機後 WoWLAN 是否仍啟用。 |
| `Restore` | 從同一台機器的備份還原 WoWLAN 欄位。 |

## 使用方式

在專案資料夾內，以系統管理員身分執行 Windows PowerShell。

```powershell
.\Acer-WoWLAN-Manager.ps1 -Action Status
.\Acer-WoWLAN-Manager.ps1 -Action Enable
.\Acer-WoWLAN-Manager.ps1 -Action Verify
.\Acer-WoWLAN-Manager.ps1 -Action Restore -Backup '.\backups\<備份目錄>\metadata.json'
```

修改 UEFI NVRAM 可能造成無法開機。輸入 `WRITE` 前，請確認實體復原方式、將備份另存到另一台裝置，並在磁碟加密時備妥 BitLocker 復原金鑰。備份含機器 UUID，請私下保管。
