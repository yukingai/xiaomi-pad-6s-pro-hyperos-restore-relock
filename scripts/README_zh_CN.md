# PowerShell 脚本集 — 小米 `sheng` HyperOS CNXM 全量刷机（Clean-All）

与 `../docs/en/guide.md` 文档流程配套的可复用、已脱敏辅助脚本。所有脚本严格兼容
**Windows PowerShell 5.1**（不使用 `&&` / `||`），UTF-8 + LF 换行，不含真实设备序列号与任何密钥。

## 脚本一览

| 脚本 | 用途 | 关键参数 |
|---|---|---|
| `01_check_fastboot_and_env.ps1` | 检查 `fastboot.exe`、磁盘剩余空间、`fastboot devices`，并用 `getvar` 核对 `product: sheng`、`current-slot`、`unlocked`、`anti`、`battery-soc-ok`。只读操作。 | `-FastbootPath`（默认 `D:\platform-tools\fastboot.exe`） |
| `02_verify_extract_audit_rom.ps1` | 可选探测小米官方 CDN 镜像（`-TestCdn`；`bigota` 403，`bn`/`cdnorg` 200）；校验 `.tgz` MD5；`tar -xzf` 解压；审计 `flash_all.bat`（`product: sheng`、`anti_version.txt`、不含 `oem lock`、7 个关键 `_ab` 分区全覆盖）。 | `-TgzPath`、`-ExpectedMd5`、`-ExtractDir`（默认 `D:\sheng_rom`）、`-TestCdn` |
| `03_flash_hyperos_clean_all.ps1` | 校验全英文无空格路径；复查 `flash_all.bat` 不含 `oem lock`；将 fastboot 目录前置到 `PATH`；核对设备 `product: sheng`；要求键入 `FLASH` 二次确认后执行 `cmd /c flash_all.bat`。**会执行刷机。** | `-RomDir`、`-FastbootDir`（默认 `D:\platform-tools`） |
| `04_verify_ab_and_relock_bl.ps1` | 核对 `current-slot: a`、双 slot 可启动、`slot-successful:a: yes`、`unlocked: yes`、`anti: 1`；可选通过 `-FlashLogPath` 审计 7 组 `_ab` 分区刷写记录；要求键入 `RELOCK-CNXM` 强确认后执行 `fastboot oem lock`。**会执行上锁。** | `-FastbootDir`、`-FlashLogPath` |

## 使用顺序

```powershell
powershell -ExecutionPolicy Bypass -File .\01_check_fastboot_and_env.ps1
powershell -ExecutionPolicy Bypass -File .\02_verify_extract_audit_rom.ps1 -TgzPath "D:\rom\miui_SHENG_OS3.0.306.0.WNXCNXM_x.x.tgz" -ExpectedMd5 1e29f3b85543fec39ffdf0f6816d9ca6 -TestCdn
powershell -ExecutionPolicy Bypass -File .\03_flash_hyperos_clean_all.ps1 -RomDir "D:\sheng_rom"
powershell -ExecutionPolicy Bypass -File .\04_verify_ab_and_relock_bl.ps1 -FlashLogPath "D:\sheng_rom\flash_log.txt"
```

## 安全提示

- 步骤 01–02 为**只读**操作；步骤 03–04 会改变设备状态，均设有键入式二次确认（`FLASH` / `RELOCK-CNXM`）。
- 仅在确认 clean-all 官方包可正常开机后再上锁；在异常 slot 状态下上锁可能导致变砖。
- 步骤 03 中出现的 `Fetching super FAILED (remote: 'unknown command')` 属**良性提示**，不要中断。
- 出现「Find Device storage corrupted」时，用官方 Recovery 恢复出厂设置即可自愈，**切勿刷写 `persist.img`**。
- PowerShell 5.1 注意：不支持 `&&`/`||`，请用 `;` 并检查 `$LASTEXITCODE`。
