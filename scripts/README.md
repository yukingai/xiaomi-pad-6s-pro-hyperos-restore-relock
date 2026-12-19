# PowerShell Script Set — Xiaomi `sheng` HyperOS CNXM Clean-All Flashing

Reusable, sanitized helper scripts for the clean-all flashing workflow documented in
`../docs/en/guide.md`. All scripts are compatible with **Windows PowerShell 5.1**
(no `&&` / `||` chains), use UTF-8 with LF line endings, contain no real device
serial numbers, and no secrets.

## Scripts

| Script | Purpose | Key parameters |
|---|---|---|
| `01_check_fastboot_and_env.ps1` | Check fastboot.exe, disk space, `fastboot devices`, and getvar state (`product: sheng`, `current-slot`, `unlocked`, `anti`, `battery-soc-ok`). Read-only. | `-FastbootPath` (default `D:\platform-tools\fastboot.exe`) |
| `02_verify_extract_audit_rom.ps1` | Optionally probe CDN mirrors (`-TestCdn`; `bigota` 403 vs `bn`/`cdnorg` 200), verify the `.tgz` MD5, extract with `tar -xzf`, and audit `flash_all.bat` (`product: sheng`, `anti_version.txt`, no `oem lock`, all 7 `_ab` partitions). | `-TgzPath`, `-ExpectedMd5`, `-ExtractDir` (default `D:\sheng_rom`), `-TestCdn` |
| `03_flash_hyperos_clean_all.ps1` | Validate English/no-space paths, re-audit `flash_all.bat` (no `oem lock`), prepend fastboot dir to `PATH`, verify device `product: sheng`, require typed `FLASH`, then run `cmd /c flash_all.bat`. **Executes flashing.** | `-RomDir`, `-FastbootDir` (default `D:\platform-tools`) |
| `04_verify_ab_and_relock_bl.ps1` | Verify `current-slot: a`, both slots bootable, `slot-successful:a: yes`, `unlocked: yes`, `anti: 1`; optionally audit the flash log for the 7 `_ab` writes (`-FlashLogPath`); require typed `RELOCK-CNXM`, then run `fastboot oem lock`. **Executes relock.** | `-FastbootDir`, `-FlashLogPath` |

## Usage order

```powershell
powershell -ExecutionPolicy Bypass -File .\01_check_fastboot_and_env.ps1
powershell -ExecutionPolicy Bypass -File .\02_verify_extract_audit_rom.ps1 -TgzPath "D:\rom\miui_SHENG_OS3.0.306.0.WNXCNXM_x.x.tgz" -ExpectedMd5 1e29f3b85543fec39ffdf0f6816d9ca6 -TestCdn
powershell -ExecutionPolicy Bypass -File .\03_flash_hyperos_clean_all.ps1 -RomDir "D:\sheng_rom"
powershell -ExecutionPolicy Bypass -File .\04_verify_ab_and_relock_bl.ps1 -FlashLogPath "D:\sheng_rom\flash_log.txt"
```

## Safety notes

- Steps 01–02 are **read-only**. Steps 03–04 change device state and gate on typed
  confirmations (`FLASH` / `RELOCK-CNXM`).
- Relock only after the clean-all ROM has been verified to boot; relocking a broken
  slot state can brick the device.
- `Fetching super FAILED (remote: 'unknown command')` during step 03 is benign —
  do not abort.
- To heal "Find Device storage corrupted", use an official recovery factory reset;
  **never flash `persist.img`**.
- PowerShell 5.1 note: no `&&`/`||`; use `;` and check `$LASTEXITCODE`.
