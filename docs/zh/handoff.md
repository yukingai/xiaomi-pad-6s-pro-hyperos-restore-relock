# 工作交接（脱敏归档）：小米平板 6S Pro 线刷最新官方 HyperOS 并回锁 BL

> 交接日期：2026-12-19。本文档为脱敏后的归档记录，自包含，可直接作为新会话上下文使用，无需重新排查。
>
> 脱敏说明：设备序列号统一替换为 `<DEVICE_SERIAL>`；涉及个人本机网络配置的隐私信息（如本地代理端口）已移除或改为示例占位。

## 1. 任务目标

将小米平板 6S Pro 12.4（代号 `sheng`，12+512GB）从当前单系统 Debian 13 彻底线刷恢复至小米官方**当前最新国行正式版 HyperOS**，并重新锁回 Bootloader（回锁 BL）。

## 2. 设备与本机环境（起始状态）

- 机型代号：`sheng`（序列号 `<DEVICE_SERIAL>`，12+512GB，BL 已解锁 `unlocked: yes`）。
- 当前系统状态：单系统 Debian 13，刷入在**槽位 B / `slot b`**：
  - `dtbo_b` 已擦除；`boot_b` 为 Debian 内核；`userdata` 全盘为 Debian ext4；
  - 重启后卡在 Debian 13 开机蓝色动画；用户已决定放弃 Linux，完全恢复出厂 HyperOS 并回锁 BL。
- 本机工具就绪：
  - `D:\platform-tools\fastboot.exe`、`D:\platform-tools\adb.exe` 已安装可用；
  - 下载小米官方资源时如遇节点限制，可按需配置网络代理（示例占位：`http://127.0.0.1:<PROXY_PORT>`）；实测 `bn.d.miui.com` 国内直连即可。

## 3. ⚠️ 回锁 BL 防变砖安全红线（必须严格遵守）

- **区域 100% 严格匹配**：国行机只能刷**国行官方线刷包**（版本号含 `CNXM`）再回锁！跨区刷机回锁（如国行刷国际版/欧版后回锁）会**直接变砖且无法再解**。
- **只刷最新版，零防回滚（ARB）风险**：直接下载并线刷 `sheng` 当前最新官方国行正式版（`CNXM`）完整线刷包（`.tgz`），不涉及任何旧版本包，天然满足防回滚校验，零风险。
- **采用「两步回锁法」**：
  1. 先用 `flash_all.bat`（或 MiFlash 选「全部删除 / clean all」）刷入完整官方线刷包；
  2. 正常开机进入 HyperOS 桌面，确认 Wi-Fi、声音、512GB 存储、系统版本一切正常；
  3. 再进 Fastboot 确认无误后执行回锁（`fastboot flashing lock` 或 MiFlash「全部删除并 Lock / `flash_all_lock.bat`」）。
- **路径要求**：线刷包 `.tgz` 必须解压到**全英文、无空格的短路径**（如 `D:\sheng_rom\`），避免 MiFlash / 批处理脚本报错中断。
- **双槽审计要求**：因 B 槽曾被 Debian 13 占用（`dtbo_b` 被擦除、可能禁用过 `vbmeta_b` 校验），回锁前必须确认 `boot_ab`、`dtbo_ab`、`vbmeta_ab`、`vbmeta_system_ab`、`init_boot_ab`、`vendor_boot_ab`、`recovery_ab` 均已双槽覆写成功。

## 4. ROM 信息（实测确认）

| 项目 | 值 |
| --- | --- |
| 版本 | `OS3.0.306.0.WNXCNXM` |
| MD5 | `1e29f3b85543fec39ffdf0f6816d9ca6` |
| 精确大小 | `9,577,551,875` 字节 |
| 下载节点 | `bn.d.miui.com`（国内直连 200 OK）/ `cdnorg.d.miui.com`（200 OK）；`bigota.d.miui.com` 返回 403 Forbidden |
| 版本查询源 | `XiaomiFirmwareUpdater/miui-updates-tracker` 仓库 `data/latest.yml` |

## 5. 标准执行清单（Step-by-Step）

1. **进入 Fastboot 并核对**：设备长按「音量减 + 电源键」进入 Fastboot 连接电脑，执行 `fastboot devices` 与 `fastboot getvar all`，核对 `product: sheng`、`current-slot`、`unlocked` 等信息。
2. **确认区域并下载 ROM**：确认出厂区域（国行 `CNXM`），通过固件追踪源获取最新国行完整线刷包（`.tgz`）直链，探测 CDN 节点后下载，解压到 `D:\sheng_rom\`。
3. **校验与审计**：`certutil` 校验 MD5，`tar.exe` 解压，审计 `flash_all.bat` 确认全部 `*_ab` 分区覆盖。
4. **执行官方线刷恢复（两步法第一步）**：将 `D:\platform-tools` 加入 `PATH` 后执行 `flash_all.bat`；期间**切勿拔线断电**；新版 fastboot 的 `Fetching super ... FAILED (unknown command)` 为良性提示，以 `Sending/Writing ... OKAY` 为准。
5. **开机验证与槽位复核**：确认进入原厂 HyperOS，系统版本、Wi-Fi、声音、512GB 存储正常，槽位已切换且 `unlocked` 仍为 `yes`。
6. **执行回锁（两步法第二步）**：进 Fastboot 执行 `fastboot flashing lock`（或 `flash_all_lock.bat` / MiFlash「全部删除并 Lock」）。
7. **处理回锁后弹窗**：若出现「查找设备存储损坏」弹窗，按阶梯排查法处理（见第 6 节）。
8. **清理确认**：清理 `D:\sheng_rom\` 及临时文件（注意关闭停留在目录内的终端窗口再删除空壳目录），移除本机 `~/.ssh/config` 中的 `Host sheng` 条目。

## 6. 实测问题与处置记录

- **回锁后弹窗**：BL 回锁后重启持续弹出「查找设备存储损坏，您的设备处于不安全的状态」（重启 3 次复现，开启查找设备也弹），但 Wi-Fi/蓝牙/传感器/指纹/OTA 全部正常。根因为 `flash_all.bat` 默认不刷 `persist.img`，跨系统 + 回锁后 `persist` 内查找设备本地存储状态不同步。
- **处置**：按零风险阶梯排查法——关闭查找设备 → 退出小米账号 → 系统内恢复出厂设置（官方 Recovery 双清）——**彻底自愈**。无需盲刷 `persist.img`（避免丢 Widevine L1），无需送修。

## 7. 最终结果（归档）

- ✅ 系统已恢复至最新官方国行正式版 **`OS3.0.306.0.WNXCNXM`**（MD5 `1e29f3b85543fec39ffdf0f6816d9ca6`，精确大小 `9,577,551,875` 字节，校验通过）；
- ✅ Bootloader **已成功回锁**（开机无解锁图标，`fastboot getvar unlocked` 为 `no`）；
- ✅ A/B 双槽 `*_ab` 分区审计通过，切槽与 OTA 无 AVB 隐患；
- ✅ 回锁后「查找设备存储损坏」弹窗经**双清自愈**，各项硬件功能正常；
- ✅ 本地临时目录与配置条目已清理。

## 8. 开场提示词（新会话可直接复制发送）

```text
继续小米平板 6S Pro（sheng）线刷最新官方 HyperOS 并回锁 BL 的任务。
请先阅读归档文档 docs/zh/handoff.md，
严格按其中安全红线和 Step 1 开始执行。
```
