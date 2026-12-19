# HyperOS CNXM Clean-All Flashing Guide (UniXNU-style) — Xiaomi `sheng` / `24018RPACC`

> English counterpart of the Chinese guide. Fully sanitized — no real device serial numbers appear anywhere.
> Target ROM: `OS3.0.306.0.WNXCNXM` (HyperOS, Android 16.0), package `miui_SHENG_OS3.0.306.0.WNXCNXM_*.tgz`.
> Expected MD5: `1e29f3b85543fec39ffdf0f6816d9ca6` — exact size `9,577,551,875` bytes.
> Device codename: `sheng` — a dual-slot (A/B) device with anti-rollback (`anti: 1`).

---

## 1. Host & Fastboot Check

1. Use a Windows host (Windows PowerShell 5.1 scripts in `scripts/` are written for 5.1 compatibility; no `&&`/`||` chains).
2. Install Google platform-tools to a **fully English, no-space** path, e.g. `D:\platform-tools` (so `fastboot.exe` = `D:\platform-tools\fastboot.exe`).
3. Verify fastboot works:
   ```powershell
   D:\platform-tools\fastboot.exe devices
   ```
   A device entry must appear (e.g. `<DEVICE_SERIAL>` followed by `fastboot`). If not: install/replace the USB driver, try a different (preferably USB 2.0) port, or run from an elevated console.
4. Confirm the device is in **bootloader mode** (fastboot), not recovery or system.
5. Check free disk space on the target drive: the ROM package plus its extracted tree needs **> 20 GB** free.

Script support: `scripts/01_check_fastboot_and_env.ps1` (supports `-FastbootPath`).

---

## 2. Region & CNXM ROM Download

1. Identify the correct region line: this device is a China (`CN`) build, so the matching package is the **CNXM** stable line — `OS3.0.306.0.WNXCNXM`. Never mix a CNXM package with a global/EEA recovery image.
2. Download the **Recovery ROM** (`.tgz` for the fastboot-lineage clean-all flash), from the official Xiaomi servers:
   - `https://bn.d.miui.com/...` → verified working (HTTP 200)
   - `https://cdnorg.d.miui.com/...` → verified working (HTTP 200)
   - `https://bigota.d.miui.com/...` → returns **HTTP 403** for unauthenticated downloaders; if your downloader lands on this host, switch mirrors instead of retrying.
3. Record the expected MD5 (`1e29f3b85543fec39ffdf0f6816d9ca6`) and byte size (`9,577,551,875`) before downloading, then verify both afterwards.

---

## 3. MD5, Extraction & A/B Slot Script Audit

1. Verify integrity:
   ```powershell
   Get-FileHash -Algorithm MD5 <path>\miui_SHENG_OS3.0.306.0.WNXCNXM_*.tgz
   ```
   The hash must match exactly; a mismatch means a truncated or corrupted download — re-download.
2. Extract with the Windows built-in tar (no 7-Zip path pitfalls):
   ```powershell
   tar -xzf "<tgz>" -C D:\sheng_rom
   ```
   The extracted tree contains `images\` plus `flash_all.bat` (clean-all) and `flash_all_lock.bat` (clean-all **+ relock**).
3. Audit `flash_all.bat` before ever running it:
   - Must contain `product: sheng` in the prefixed fastboot lines.
   - Must reference `anti_version.txt` (anti-rollback guard).
   - Must **NOT** contain `oem lock` (that belongs to `flash_all_lock.bat` only).
   - Must flash all seven key `_ab` partitions: `boot_ab`, `init_boot_ab`, `vendor_boot_ab`, `dtbo_ab`, `vbmeta_ab`, `vbmeta_system_ab`, `recovery_ab`.

Script support: `scripts/02_verify_extract_audit_rom.ps1` (`-TgzPath`, `-ExpectedMd5`, `-ExtractDir`, optional `-TestCdn`).

---

## 4. Clean-All Flashing

1. Device must be unlocked (`unlocked: yes`), battery healthy (`battery-soc-ok: yes`), anti value confirmed (`anti: 1`).
2. Run the clean-all script **without** relock:
   ```powershell
   scripts\03_flash_hyperos_clean_all.ps1 -RomDir D:\sheng_rom -FastbootDir D:\platform-tools
   ```
3. The script validates paths (English-only, no spaces), re-checks the `oem lock` ban, checks `product: sheng`, and requires you to type `FLASH` to confirm before invoking `cmd /c flash_all.bat`.
4. Do not touch the device or cable until the script finishes. A full clean-all takes several minutes; `Sending 'recovery'`/`writing 'super'` stages are the long ones.
5. Note: `Fetching super FAILED (remote: 'unknown command')` printed mid-script is **benign** on this device — the flasher probes a command the bootloader does not implement and falls back; the flow continues and succeeds.

---

## 5. First Boot & A/B Verification

1. After the flasher finishes it reboots into a fresh system. First boot is slow (several minutes) — be patient; do not force-reboot.
2. Boot back into fastboot to verify slots:
   ```powershell
   D:\platform-tools\fastboot.exe getvar all
   ```
3. Expected values:
   - `product: sheng`
   - `current-slot: a` (the clean-all flash targets slot A)
   - `slot-unbootable:a: no` and `slot-unbootable:b: no`
   - `slot-successful:a: yes`
   - `unlocked: yes` (still unlocked before relock)
   - `anti: 1`

Script support: `scripts/04_verify_ab_and_relock_bl.ps1` (also audits the flash log for the seven `_ab` writes when `-FlashLogPath` is supplied).

---

## 6. Bootloader Relocking

1. Only relock **after** the clean-all CNXM ROM has booted successfully and the slot checks pass. Relocking on a failed state bricks the device.
2. Confirm the exact image set: this is the official CNXM package, so relocking is safe.
3. The script requires typing `RELOCK-CNXM` before running:
   ```powershell
   D:\platform-tools\fastboot.exe oem lock
   ```
4. The device wipes data and reboots; when it returns, `getvar unlocked` must read `unlocked: no`.
5. Anti-rollback note: once booted on `OS3.0.306.0.WNXCNXM` with `anti: 1`, downgrading to older anti versions is no longer possible.

---

## 7. Resolving "Find Device storage corrupted" via Factory Reset

**Symptom:** after relock/first boot the device shows *"Find Device storage corrupted. Your device is not stable and may not work as intended."*

**Do NOT reflash `persist.img`** — that partition holds device-unique calibration/sensor data; overwriting it causes real damage (invalid IMEI/fingerprint behavior), and it is **not** the cause here.

**Cause:** dirty leftover data from the unlocked phase, not a corrupted `persist` partition.

**Self-healing procedure (official, no flashing):**
1. Enter Recovery (with relock in place use the official key combination: hold **Volume Up + Power**).
2. Choose **Factory Reset / Wipe data** (wipe all data; Wipe cache is not enough).
3. Reboot. The message is gone and the device is stable.
4. Sign in and re-verify the OS version in Settings → About (`OS3.0.306.0.WNXCNXM`, Android 16).

---

## 8. Final Checklist & Cleanup

- [ ] MD5 verified before extraction: `1e29f3b85543fec39ffdf0f6816d9ca6`, size `9,577,551,875`
- [ ] `flash_all.bat` audited: `product: sheng`, `anti_version.txt`, no `oem lock`, all 7 `_ab` partitions present
- [ ] Clean-all flash completed without interruption
- [ ] `current-slot: a`, both slots bootable, `slot-successful:a: yes`
- [ ] Relock completed (`unlocked: no`)
- [ ] "Find Device storage corrupted" cleared by official factory reset (no `persist.img` flash)
- [ ] OS verified: `OS3.0.306.0.WNXCNXM`, Android 16.0
- **Cleanup:** remove the ~10 GB `.tgz` + extracted tree; if Windows refuses to delete a folder, it is likely a **directory handle lock** — close all Explorer windows, terminals, and editors that had the folder open, then retry (a `Remove-Item` from a fresh elevated PowerShell also works).
