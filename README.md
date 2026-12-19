<div align="center">

# Xiaomi Pad 6S Pro — HyperOS Restore & Relock

A complete, field-tested runbook for safely restoring a Xiaomi Pad 6S Pro 12.4 (CN, codename `sheng`) from a single-boot Debian 13 setup back to the official HyperOS 3 stable build, then relocking the bootloader — with the A/B slot audit and factory-reset self-healing steps that make the relock actually safe.

**English** · [简体中文](README_zh_CN.md)

[![License](https://img.shields.io/badge/license-MIT-blue?style=flat-square)](LICENSE)
[![Device](https://img.shields.io/badge/device-sheng%20%7C%2024018RPACC-orange?style=flat-square)](docs/en/guide.md)
[![Target ROM](https://img.shields.io/badge/HyperOS-OS3.0.306.0.WNXCNXM-red?style=flat-square)](docs/en/guide.md)
[![Platform](https://img.shields.io/badge/platform-Windows%20PowerShell%20%2B%20fastboot-informational?style=flat-square)](scripts/README.md)

[Guide](docs/en/guide.md) · [Pitfalls & Tools](docs/en/pitfalls-and-tools.md) · [Handoff Notes](docs/en/handoff.md) · [Scripts](scripts/README.md) · [Gitee Mirror](https://gitee.com/yukingai/xiaomi-pad-6s-pro-hyperos-restore-relock)

</div>

> Repo: [github.com/yukingai/xiaomi-pad-6s-pro-hyperos-restore-relock](https://github.com/yukingai/xiaomi-pad-6s-pro-hyperos-restore-relock)

## What this is

This is a **documentation and script repository** — no firmware images are hosted here. It records a real, successful end-to-end path:

- **Start state:** single-system Debian 13 flashed to `slot b` (`dtbo_b` erased, `boot_b` running a Debian kernel, `userdata` reformatted as ext4).
- **End state:** the latest official China stable build **HyperOS 3 (`OS3.0.306.0.WNXCNXM`, Android 16.0)**, bootloader **relocked** via `fastboot oem lock`, device healthy and warrantied again.

Everything here was executed and verified on the actual device before being written down.

## Safety rules first

These are the hard lines that kept the device from bricking. Do not skip them:

- **Strict CNXM match.** Only fastboot ROMs whose build is exactly `OS3.0.306.0.WNXCNXM` (China stable, same region code) are safe for this device. Cross-region or mismatched builds on a locked-then-relocked path can hard-brick `sheng`.
- **Anti-rollback matters.** The latest package ships `anti=1`. Flashing anything older than the device's current anti-rollback fuse value is rejected and can render the device unbootable — always use the newest official package, never an older one lying around.
- **Two-step relock.** Relock only after (1) the full official ROM is verified booting on the device and (2) the A/B slot audit below passes. Do not run `fastboot oem lock` from a half-flashed state.
- **A/B slot `_ab` coverage audit.** Before relocking, audit `flash_all.bat` and the actual flash log to confirm all 7 critical boot/verification partitions (`boot_ab`, `init_boot_ab`, `vendor_boot_ab`, `dtbo_ab`, `vbmeta_ab`, `vbmeta_system_ab`, `recovery_ab`) were cleanly written to both `slot a` and `slot b` with official stock images, preventing AVB boot failure on slot switch or OTA.

## Repository layout

```text
.
├── README.md                     # English main document (this file)
├── README_zh_CN.md               # Simplified Chinese document
├── docs/
│   ├── en/
│   │   ├── guide.md              # Full step-by-step restore + relock guide
│   │   ├── pitfalls-and-tools.md # Pitfalls encountered and the toolset used
│   │   └── handoff.md            # Device-state handoff record
│   └── zh/
│       ├── guide.md
│       ├── pitfalls-and-tools.md
│       └── handoff.md
└── scripts/
    ├── README.md                 # Script usage (English)
    ├── README_zh_CN.md           # Script usage (Chinese)
    └── *.ps1                     # PowerShell automation for fastboot steps
```

## Quick start

The fastboot sequence is automated in PowerShell scripts (run from an elevated PowerShell on Windows, with the device in bootloader mode and platform-tools' `fastboot` on `PATH`):

1. **Prepare** — verify device connection and current slot: `fastboot getvar current_slot`, confirm serial shows `<DEVICE_SERIAL>`.
2. **Flash the official package** — run the flash script against the extracted `OS3.0.306.0.WNXCNXM` fastboot ROM, flashing both slots per the guide.
3. **Audit both slots** — run the audit script to dump and compare `_ab` partition coverage on `slot a` and `slot b`.
4. **Relock** — only after the audit is clean: `fastboot oem lock`, then confirm on-device.
5. **Factory reset (dual wipe)** — if the "Find Device: storage corrupted, your device is in an unsafe state" dialog appears after relock, perform an official recovery factory reset; the device self-heals and boots clean.

See [scripts/README.md](scripts/README.md) for exact script names and parameters, and [docs/en/guide.md](docs/en/guide.md) for the full annotated procedure.

## Core pitfalls at a glance

| # | Pitfall | Consequence if ignored |
| --- | --- | --- |
| 1 | Flashing a non-CNXM or older-region build on `sheng` | Brick risk / rejected flash |
| 2 | Using a package older than the device's anti-rollback level (`anti=1`) | Device refuses to boot |
| 3 | Running `fastboot oem lock` in one step from a Debian slot | Locked onto a non-HyperOS slot → bootloop |
| 4 | Skipping the `_ab` cross-slot audit before relock | "Storage corrupted / unsafe state" warning after relock |
| 5 | Not doing the official factory reset after relock warning | Warning persists on every boot |

Full context and fixes: [docs/en/pitfalls-and-tools.md](docs/en/pitfalls-and-tools.md).

## Documentation index

- English: [Guide](docs/en/guide.md) · [Pitfalls & Tools](docs/en/pitfalls-and-tools.md) · [Handoff](docs/en/handoff.md) · [Scripts](scripts/README.md)
- 简体中文：[指南](docs/zh/guide.md) · [踩坑与工具](docs/zh/pitfalls-and-tools.md) · [交接记录](docs/zh/handoff.md) · [脚本说明](scripts/README_zh_CN.md)

## Disclaimer

All commands here modify partitions and can brick your device if applied to the wrong model or build. This runbook documents one device (`sheng`, `24018RPACC`, 12+512GB, China edition) and one build (`OS3.0.306.0.WNXCNXM`). Verify every identifier against your own device before running anything. You do this at your own risk.

## License

Released under the [MIT license](LICENSE).
