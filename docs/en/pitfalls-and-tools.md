# Proven Methods, Verified Tools & Real-World Pitfalls — Xiaomi `sheng` / `24018RPACC`

> English counterpart of the Chinese pitfalls document. Fully sanitized — no real device serial numbers.

## 1. Proven Methods (what actually worked end-to-end)

1. **Download the CNXM stable recovery ROM** from `bn.d.miui.com` / `cdnorg.d.miui.com` (both returned HTTP 200 in practice).
2. **Verify MD5 first, extract second.** `Get-FileHash -Algorithm MD5` against the expected digest before extracting; extraction via the Windows built-in `tar -xzf`.
3. **Audit the flash script before running it.** Grep `flash_all.bat` for `product: sheng`, `anti_version.txt`, absence of `oem lock`, and coverage of the seven key `_ab` partitions.
4. **Clean-all via `flash_all.bat`** through an elevated PowerShell that has `D:\platform-tools` prepended to `$env:Path`, after a typed `FLASH` confirmation.
5. **Verify A/B state via `fastboot getvar`** (`current-slot`, `slot-unbootable:a/b`, `slot-successful:a`, `unlocked`, `anti`).
6. **Relock with `fastboot oem lock`** only after the verified-good boot, guarded by a typed `RELOCK-CNXM` confirmation.
7. **"Find Device storage corrupted" was healed by an official recovery factory reset alone** — no `persist.img` was flashed, and it should never be.

## 2. Verified Tools

| Tool / Component | Version / Path | Purpose | Notes |
|---|---|---|---|
| Windows PowerShell | 5.1 | All automation scripts | Scripts avoid `&&`/`||` for 5.1 compatibility |
| Google platform-tools (`fastboot.exe`) | `D:\platform-tools\fastboot.exe` | Device check, getvar, oem lock | Must be at an English, no-space path; must be on `PATH` |
| Windows built-in `tar` | `tar.exe` (System32) | Extract `.tgz` ROM | No third-party archiver needed |
| `Get-FileHash` | PowerShell built-in | MD5 verification | Use `-Algorithm MD5` |
| HyperOS CNXM recovery ROM | `OS3.0.306.0.WNXCNXM`, Android 16.0 | Clean-all flash | MD5 `1e29f3b85543fec39ffdf0f6816d9ca6`, `9,577,551,875` bytes |
| Official recovery factory reset | Device recovery menu | Heal "storage corrupted" | No `persist.img` involved |

## 3. Detours & Real-World Pitfalls

### 3.1 `bigota.d.miui.com` returns 403
The official CDN load-balances across hosts. `bigota.d.miui.com` served **HTTP 403** to plain download attempts, while **`bn.d.miui.com`** and **`cdnorg.d.miui.com`** returned **HTTP 200**. If a mirror 403s, don't retry the host — switch to another official mirror. (The `scripts/02` script's optional `-TestCdn` switch probes this for you.)

### 3.2 `fastboot` must be on `PATH`
`flash_all.bat` calls `fastboot` bare, not by absolute path. Running it without `D:\platform-tools` in `PATH` fails immediately with `'fastboot' is not recognized`. `scripts/03` prepends the fastboot directory to `$env:Path` in-process before invoking the batch file. Also: keep `fastboot.exe` under an **English-only, space-free** path — batch files and `cd` handling break on spaces/Unicode paths.

### 3.3 `Fetching super FAILED (remote: 'unknown command')` is benign
Mid-flash, `flash_all.bat` may print:
```
Fetching super FAILED (remote: 'unknown command')
```
This is **not** a failure. The flasher probes a fastboot command this bootloader doesn't implement and falls back to a supported path; the overall flow completes and all partitions write successfully. Don't abort the flash over this line.

### 3.4 A/B slot audit after Debian was installed on slot B
This device had a Debian installation occupying **slot B**. The clean-all CNXM flash targets **slot A**, so the audit after flashing must check:
- `current-slot: a`
- `slot-unbootable:a: no` — slot A is healthy
- `slot-unbootable:b: no` — slot B still healthy (Debian's leftovers aside)
- `slot-successful:a: yes` — the new ROM marked itself successful
The seven key `_ab` partitions (`boot_ab`, `init_boot_ab`, `vendor_boot_ab`, `dtbo_ab`, `vbmeta_ab`, `vbmeta_system_ab`, `recovery_ab`) must all appear as written in the flash log — that's the proof slot A got a complete image.

### 3.5 "Find Device storage corrupted" — self-healing via official factory reset
After relock, the device displayed *"Find Device storage corrupted"*. The tempting "fix" — flashing `persist.img` — is **wrong and dangerous**: `persist` stores device-unique calibration data, and it was not the cause. The real cause was dirty leftover data from the unlocked phase. **An official recovery factory reset (wipe all data) fully cleared the message** — no flashing required.

### 3.6 Windows directory handle lock during cleanup
Deleting the ~20 GB ROM tree can fail with "The process cannot access the file... being used by another process" — an Explorer window, terminal, or editor that visited the folder keeps a **directory handle lock**. Fix: close every window/terminal/editor that had the folder open, then `Remove-Item` again from a fresh elevated PowerShell. No third-party unlocker is required.

### 3.7 Misc
- PowerShell 5.1 has no `&&`/`||` — use `;` or `if ($LASTEXITCODE -ne 0) { ... }`.
- Anti-rollback (`anti: 1`): after booting CNXM, downgrades below the enforced anti version are permanently blocked.
- Relock only from a state you've verified booted successfully — relocking a broken slot is the classic brick.
