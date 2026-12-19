# 小米平板 6S Pro 线刷官方 HyperOS 并回锁 Bootloader 完整教程

> 本教程仿照 UniXNU 工程化排版风格编写，面向需要将小米平板 6S Pro（代号 `sheng`）从第三方系统（如 Debian 13）彻底恢复至官方国行 HyperOS 并重新锁回 Bootloader 的用户。全程基于真实实战复盘，命令均为 Windows PowerShell 环境下可直接复制执行的形式。

## 本教程涵盖内容

- 检查主机环境与设备 Fastboot 状态；
- 核实出厂区域并下载最新官方 CNXM 线刷包；
- 校验 MD5、解压与 A/B 双槽脚本审计；
- 使用官方 `flash_all.bat` 执行两步法线刷恢复（第一步）；
- 开机验证与 A/B 槽位复核；
- 执行 Bootloader 回锁（第二步）；
- 解决回锁后「查找设备存储损坏」弹窗；
- 最终验收与本地空间清理。

## 适用前提

- Windows 10/11 主机，已安装 Google Android SDK Platform-Tools（`fastboot.exe` / `adb.exe`，本文假设位于 `D:\platform-tools\`）；
- 设备 Bootloader 已解锁（`unlocked: yes`）；
- 设备为**国行**小米平板 6S Pro 12.4（代号 `sheng`）——跨区机型请替换为对应区域的官方包，**严禁混用区域**；
- 可访问小米官方 CDN 的网络（必要时使用下载工具）。

> [!CAUTION]
> 国行机只能刷国行官方线刷包（版本号含 `CNXM`）再回锁。跨区刷机后回锁会**直接变砖且无法再解**。本教程所有步骤均基于这一安全红线。

---

## 1. 检查主机环境与设备 Fastboot 状态

### 前置条件

- 主机已解压 Platform-Tools 至 `D:\platform-tools\`；
- 设备电量 ≥ 50%；
- 原装/高质量 USB 数据线，直连主机后置 USB 口。

### 操作与命令

让设备长按「音量减 + 电源键」进入 Fastboot 模式并连接电脑，然后在 PowerShell 中执行：

```powershell
cd D:\platform-tools
.\fastboot.exe devices
.\fastboot.exe getvar all
```

### 预期输出示例

```text
<DEVICE_SERIAL>          fastboot
(bootloader) product: sheng
(bootloader) current-slot: b
(bootloader) unlocked: yes
(bootloader) battery-soc-ok: yes
```

### 验收标准

- `fastboot devices` 列出设备（序列号显示为 `<DEVICE_SERIAL>`）；
- `getvar all` 中 `product: sheng`、`unlocked: yes` 与实际相符；
- 记录 `current-slot`（本教程场景为 `b`，且 B 槽曾被刷入 Debian 13）。

> [!IMPORTANT]
> 若 `fastboot devices` 无输出，先检查驱动（设备管理器中是否有 Android Bootloader Interface）与数据线，再继续后续步骤。

---

## 2. 核实出厂区域与下载最新官方 CNXM 线刷包

### 前置条件

- Step 1 已通过验收；
- 磁盘剩余空间 ≥ 20 GB。

### 操作与命令

确认设备出厂区域为国行（`CNXM`）后，下载小米平板 6S Pro（`sheng`）**当前最新官方国行正式版完整线刷包（`.tgz`）**。实测本教程使用的版本信息：

- 版本：`OS3.0.306.0.WNXCNXM`
- MD5：`1e29f3b85543fec39ffdf0f6816d9ca6`
- 精确大小：`9,577,551,875` 字节

固件版本与直链可通过固件追踪源查询：`XiaomiFirmwareUpdater/miui-updates-tracker` 仓库的 `data/latest.yml`。

小米官方 CDN 存在多个节点，实测连通性（`bigota.d.miui.com` 返回 `403 Forbidden`，需换节点）：

```powershell
# 探测各 CDN 节点可用性（HEAD 请求）
curl.exe -I "https://bn.d.miui.com/<ROM_PATH>/sheng_images_OS3.0.306.0.WNXCNXM_20250101.0000.00_8.0_cn_<HASH>.tgz"
curl.exe -I "https://cdnorg.d.miui.com/<ROM_PATH>/sheng_images_OS3.0.306.0.WNXCNXM_20250101.0000.00_8.0_cn_<HASH>.tgz"
```

实测结果：

```text
bigota.d.miui.com   -> 403 Forbidden
bn.d.miui.com       -> 200 OK   （国内直连推荐）
cdnorg.d.miui.com   -> 200 OK
```

推荐使用多线程下载器（IDM / Motrix / Aria2）下载，速度快且支持断点续传：

```powershell
# Motrix / Aria2 示例：aria2c -x16 -s16 <URL> -d D:\sheng_rom
```

### 验收标准

- 下载完成后确认文件大小精确为 `9,577,551,875` 字节；
- 将 `.tgz` 保存到本地（如 `D:\sheng_rom\`）待 Step 3 校验。

> [!WARNING]
> 只刷最新版即可零防回滚（ARB）风险——直接线刷当前最新官方国行正式版完整线刷包，不涉及任何旧版本包。

---

## 3. 校验 MD5、解压与 A/B 双槽脚本审计

### 前置条件

- Step 2 下载完成；
- Windows 10 1809+ / Windows 11（自带 `tar.exe` 与 `certutil`）。

### 操作与命令

校验 MD5 并解压：

```powershell
certutil -hashfile "D:\sheng_rom\sheng_images_OS3.0.306.0.WNXCNXM_*.tgz" MD5
# 解压到全英文、无空格的短路径
cd D:\sheng_rom
tar -xzf .\sheng_images_OS3.0.306.0.WNXCNXM_*.tgz
```

预期输出：

```text
MD5 的 D:\sheng_rom\sheng_images_...tgz 哈希:
1e29f3b85543fec39ffdf0f6816d9ca6
CertUtil: -hashfile 命令成功完成。
```

解压后**必须审计脚本**（尤其设备曾刷过第三方系统、B 槽被 Debian 13 占用、`dtbo_b` 被擦除过的情况）。用编辑器打开解压目录内的 `flash_all.bat`：

- 确认其通过裸命令 `fastboot` 调用（因此需将 `D:\platform-tools` 加入 `PATH`，见 Step 4）；
- 确认刷写列表覆盖以下 **A/B 双槽**分区（`_ab` 后缀表示双槽覆写）：

```text
boot_ab / dtbo_ab / vbmeta_ab / vbmeta_system_ab
init_boot_ab / vendor_boot_ab / recovery_ab
```

### 验收标准

- MD5 与官方值 `1e29f3b85543fec39ffdf0f6816d9ca6` 完全一致；
- `flash_all.bat` 中上述 `*_ab` 分区全部存在且有对应 `fastboot flash` 行；
- 解压路径为全英文、无空格（如 `D:\sheng_rom\`）。

> [!CAUTION]
> 若第三方系统曾禁用 `vbmeta_b` 校验或擦除 `dtbo_b`，而刷机日志中任一 `*_ab` 分区未显示成功，**严禁执行回锁**——否则切换槽位或 OTA 时会因 AVB 校验失败而变砖。必须以 Step 5 的实际刷写日志为准逐项确认。

---

## 4. 执行官方线刷恢复（两步法第一步）

### 前置条件

- Step 3 验收通过；
- 设备处于 Fastboot 模式并连接电脑；
- `D:\platform-tools` 已加入 `PATH`（`flash_all.bat` 调用的是裸命令 `fastboot`）。

### 操作与命令

将 `platform-tools` 临时加入当前会话 `PATH`，然后执行官方脚本（**不刷 persist、不上锁**的普通线刷）：

```powershell
$env:Path = "D:\platform-tools;" + $env:Path
cd D:\sheng_rom\<解压出的镜像目录>
.\flash_all.bat
```

无需强依赖 MiFlash——官方 `flash_all.bat` 本身即可完成线刷（其内部已包含全部 `fastboot` 命令）。

### 预期输出示例

刷写过程中 Google 新版 `fastboot` 会为每个分区打印一条**良性提示**，属于正常现象：

```text
Fetching super (offset=0, size=100000) FAILED (remote: 'unknown command')
Sending 'boot_ab' (... KB)          OKAY
Writing 'boot_ab'                   OKAY
Sending 'vendor_boot_ab' (...)      OKAY
Writing 'vendor_boot_ab'            OKAY
...
Finished. Total time: ...
Press any key to exit...
```

### 验收标准

- 脚本全程跑完无 `FAILED` 中断（`Fetching super ... unknown command` 除外）；
- 每个分区均出现 `Sending ... OKAY` 与 `Writing ... OKAY`；
- 重点核对 `boot_ab`、`dtbo_ab`、`vbmeta_ab`、`vbmeta_system_ab`、`init_boot_ab`、`vendor_boot_ab`、`recovery_ab` 全部双槽覆写成功，保留日志备 Step 6 审计。

> [!CAUTION]
> 刷写期间**切勿拔线断电**。看到 `FAILED (remote: 'unknown command')` 不要惊慌拔线——这是新版 fastboot 探测 super 分区偏移的良性提示，只要后续 `Sending`/`Writing ... OKAY` 正常即为成功。

> [!IMPORTANT]
> `flash_all.bat` 默认**不刷 `persist.img`**——这是正确的，切勿手动补刷 persist（可能导致丢失 Widevine L1 等硬件级数据）。Step 7 会说明其影响。

---

## 5. 开机验证与 A/B 槽位复核

### 前置条件

- Step 4 完成，脚本提示成功。

### 操作与命令

设备会自动重启（首次开机较慢，耐心等待数分钟）。进入桌面后核对系统信息，再复核槽位：

```powershell
cd D:\platform-tools
.\adb.exe devices
.\adb.exe shell getprop ro.build.version.incremental   # 应为 OS3.0.306.0.WNXCNXM
.\adb.exe reboot bootloader
.\fastboot.exe getvar current-slot
.\fastboot.exe getvar unlocked
```

### 预期输出示例

```text
(bootloader) current-slot: a
(bootloader) unlocked: yes
```

### 验收标准

- 正常进入 HyperOS 桌面（设置中显示 `OS3.0.306.0.WNXCNXM`）；
- Wi-Fi、声音、512GB 存储识别、指纹均正常；
- `flash_all.bat` 已自动切换到可用槽位（如 `a`），`unlocked` 仍为 `yes`（尚未回锁）。

> [!IMPORTANT]
> 若开机卡住超过 10 分钟，长按电源键 + 音量减重新进入 Fastboot，检查 Step 4 日志后重刷。**此时仍未回锁，仍有完整救援能力。**

---

## 6. 执行 Bootloader 回锁（两步法第二步）

### 前置条件

- Step 5 全部验收通过；
- 已逐项确认 Step 4 日志中全部 `*_ab` 分区刷写成功。

### 操作与命令

设备进入 Fastboot 后执行回锁：

```powershell
.\fastboot.exe getvar unlocked      # 最后确认一次 yes
.\fastboot.exe flashing lock        # 或使用官方 flash_all_lock.bat / MiFlash「全部删除并 Lock」
```

设备屏幕会出现确认提示，按音量键选择并确认。设备将恢复出厂并重启。

### 预期输出示例

```text
(bootloader) unlocked: yes
(bootloader) [ ... locking ... ]
OKAY
```

### 验收标准

- 重启后开机小米 Logo 上方**无**解锁小锁图标；
- 再次进 Fastboot，`fastboot getvar unlocked` 为 `no`。

> [!CAUTION]
> 回锁前必须确认 A/B 双槽 `*_ab` 分区均已成功覆写（见 Step 3/4/5）。若曾刷过第三方系统且任一槽位 AVB 相关分区缺失或被禁用校验，回锁后切槽或 OTA 会直接变砖且无法远程救援。

---

## 7. 解决回锁后「查找设备存储损坏」弹窗

### 前置条件

- Step 6 回锁完成；
- 重启后持续弹出「查找设备存储损坏，您的设备处于不安全的状态」。

### 现象定性

实测重启 3 次均可复现；开启「查找设备」时也弹；但 Wi-Fi、蓝牙、传感器、指纹、OTA **全部正常**。原因：`flash_all.bat` 默认不刷 `persist.img`，跨系统（Debian → HyperOS）+ 回锁后，`persist` 分区内「查找设备」的本地存储状态不同步，触发弹窗。**这是软件状态问题，不是硬件损坏。**

### 零风险阶梯排查法（按顺序执行，切勿跳步）

1. **重启与硬件检查**：重启 3 次观察；确认 Wi-Fi/蓝牙/传感器/指纹/OTA 是否正常（正常则可判定为 persist 状态不同步，非硬件损坏）；
2. **关闭查找设备并退出小米账号**：设置 → 小米账号 → 退出登录（先关闭「查找设备」开关）；
3. **官方恢复出厂设置双清自愈**：设置 → 我的设备 → 恢复出厂设置（或关机后进官方 Recovery 双清），完成后重新开机配置。

### 预期结果

双清后弹窗**彻底消失**，实测无需盲刷 `persist.img`（避免丢 Widevine L1），也无需送修。

> [!CAUTION]
> **切勿**在未做软件侧阶梯排查前盲刷 `persist.img`——persist 分区含校准与 DRM 数据，刷错可能永久丢失 Widevine L1。回锁状态下也无从刷入，送修同样是不必要的：本案例通过「关查找设备 → 退账号 → 系统内双清」已完全自愈。

> [!IMPORTANT]
> 双清会清空设备数据，请提前完成必要备份（或确认无重要数据后再执行，本教程场景为刚线刷完的全新系统）。

---

## 8. 最终验收与本地空间清理

### 前置条件

- Step 7 弹窗已消除。

### 操作与命令

最终验收：

```powershell
.\adb.exe shell getprop ro.build.version.incremental   # OS3.0.306.0.WNXCNXM
.\adb.exe reboot bootloader
.\fastboot.exe getvar unlocked                         # no
.\fastboot.exe getvar current-slot                     # 与刷机日志一致
```

清理本地空间（先关闭所有停留在该目录的终端窗口）：

```powershell
Remove-Item -Recurse -Force "D:\sheng_rom\"
Remove-Item -Recurse -Force "D:\sheng_rom"   # 上一步若留下空壳目录，关闭占用它的 cmd 窗口后即可移除
```

### 验收标准

- 系统版本为最新官方国行 `OS3.0.306.0.WNXCNXM`；
- BL 已锁定（`unlocked: no`，开机无解锁图标）；
- 「查找设备存储损坏」弹窗不再出现；
- OTA 检测更新正常；
- `D:\sheng_rom\` 已彻底清除（含空壳目录）。

> [!WARNING]
> 清理目录时若删除失败提示被占用，通常是某个 `cmd` 窗口当前路径仍停留在 `D:\sheng_rom\` 内——关闭该终端窗口即可移除空壳目录。

---

## 参考

- 实战复盘与踩坑记录：`docs/zh/pitfalls-and-tools.md`
- 脱敏归档交接记录：`docs/zh/handoff.md`
