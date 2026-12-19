# Sanitized Archival Handoff & Completion Record

> English counterpart of the Chinese handoff record. Fully sanitized: the real device serial number is replaced by `<DEVICE_SERIAL>`.

## 1. Task Summary

Clean-flash the official HyperOS CNXM stable ROM onto an unlocked Xiaomi `sheng` device (`24018RPACC`, serial `<DEVICE_SERIAL>`), verify the A/B slot state, relock the bootloader, and resolve the post-relock "Find Device storage corrupted" message via the official factory reset.

## 2. Device Identity (sanitized)

| Item | Value |
|---|---|
| Codename (`product`) | `sheng` |
| Model | `24018RPACC` |
| Serial number | `<DEVICE_SERIAL>` (redacted) |
| Slot layout | Dual-slot A/B (Debian previously installed on slot B) |
| Anti-rollback | `anti: 1` |

## 3. ROM Package

| Item | Value |
|---|---|
| Version | `OS3.0.306.0.WNXCNXM` |
| Android version | 16.0 |
| MD5 | `1e29f3b85543fec39ffdf0f6816d9ca6` |
| Exact size | `9,577,551,875` bytes |
| Source | Official Xiaomi CDN (`bn.d.miui.com` / `cdnorg.d.miui.com`; `bigota.d.miui.com` returned 403) |

## 4. Execution Record

1. **Environment check** — fastboot at `D:\platform-tools\fastboot.exe`, device visible, > 20 GB free disk space. ✅
2. **Download & integrity** — CNXM recovery ROM downloaded from a working official mirror; MD5 and byte size both matched exactly. ✅
3. **Extraction & script audit** — `tar -xzf` extraction to `D:\sheng_rom`; `flash_all.bat` audited: `product: sheng` present, `anti_version.txt` referenced, no `oem lock`, all seven `_ab` partitions covered. ✅
4. **Clean-all flash** — `flash_all.bat` executed after typed `FLASH` confirmation; benign `Fetching super FAILED (remote: 'unknown command')` observed and ignored; flash completed. ✅
5. **A/B verification** — `current-slot: a`, `slot-unbootable:a: no`, `slot-unbootable:b: no`, `slot-successful:a: yes`, `unlocked: yes`, `anti: 1`; flash log confirmed the seven `_ab` writes. ✅
6. **Bootloader relock** — executed after verified good boot (`unlocked: no` afterwards). ✅
7. **"Find Device storage corrupted"** — cleared by an official recovery factory reset; `persist.img` was **not** flashed. ✅

## 5. Final State

- **Bootloader:** relocked (`unlocked: no`), verified.
- **OS:** `OS3.0.306.0.WNXCNXM`, Android 16.0, booting stably from slot A.
- **Device:** fully functional after factory reset; no calibration data touched.
- **Status:** task complete and verified.

## 6. Cleanup

The `.tgz` and extracted tree were removed from the host. One cleanup detour: a Windows directory handle lock (Explorer/terminal holding the folder) blocked deletion until all windows were closed — documented in `pitfalls-and-tools.md` §3.6.

## 7. Artifacts

- `docs/en/guide.md` — step-by-step flashing guide
- `docs/en/pitfalls-and-tools.md` — methods, tools, pitfalls
- `scripts/01_check_fastboot_and_env.ps1` … `scripts/04_verify_ab_and_relock_bl.ps1` — reusable, sanitized PowerShell toolset (see `scripts/README.md`)
