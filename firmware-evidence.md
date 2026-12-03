# Acer Nitro N50-620 R01-A4 韌體證據

來源：使用者上傳的 BIOS_Acer_R01-A4_A_A.zip。ZIP SHA-256: `6e81462b1aebc0441a9c37563e6624160a478b48e9e9a32d2ec682c07e66ccd8`。CAP SHA-256 及解壓資料 SHA-256 見 firmware-verification.txt。未執行任何 Acer 更新程式。

## 可重現結果
執行 `python verify-firmware.py BIOS_Acer_R01-A4_A_A.zip`（以正確檔案路徑替換參數）。程式驗證確切 CAP 及解壓內容的雜湊，再核對 HII 英文 string IDs、IFR records、VarStore 與 CNVW AML。所有偏移以下均相對於從 CAP 的 0xA90DC GUID-defined section 解壓出的資料，而非 CAP 原始位置或實機 NVRAM。

- VarStore opcode 位於 0x139369，原始資料：`24 1f f1 b7 70 45 e8 ad 43 49 8d c3 40 64 72 84 23 84 07 00 c1 06 50 63 68 53 65 74 75 70 00`。VarStore 7，GUID 4570B7F1-ADE8-4943-8DC3-406472842384，大小 0x6C1。
- Question 0x958 位於 0x155B2E；prompt 0x0F69，help 0x0F6A，VarStore 7，offset 0x0E；選項 1=Enabled、0=Disabled；0 具有 standard/manufacturing default flags (0x30)。
- Question 0x959 位於 0x155B57；prompt 0x0F6B，help 0x0F6C，VarStore 7，offset 0x0F；預設同為 0。前方 SuppressIf EqIdVal 0x958==0。
- 英文 HII string package 位於 0x16B674；確認兩個 question ID 對應文字，而非僅靠相近字串推定。
- AML CNVW 裝置位於 0x71B44D，_ADR=0x00140003（PCI 00:14.3）；_PRW 回傳 GPRW(0x6D,0x04)；_DSW 有三個參數但方法 body 為空。另有 _PS0、_PS3、_S0W。
- GPRW method 位於 0x727B8B，會利用 SS1_ 至 SS4_ 狀態值計算喚醒描述，不能直接將第二參數 0x04 當作實機 S4 支援證明。

## 尚未證明
未追蹤完成 PchSetup[0x0E] 到實際 HOST_WLAN_PP_EN 暫存器的完整執行路徑；未確認 Acer OEM 是否覆蓋該值、主機板實際待機供電、實機 ACPI table、NVRAM attributes、寫入保護或重啟後行為。表單預設不是實機值，AML 存在不是成功喚醒證明。

## API 參考
- https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-getfirmwareenvironmentvariableexw
- https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setfirmwareenvironmentvariableexw
- https://learn.microsoft.com/en-us/windows/win32/api/securitybaseapi/nf-securitybaseapi-adjusttokenprivileges
