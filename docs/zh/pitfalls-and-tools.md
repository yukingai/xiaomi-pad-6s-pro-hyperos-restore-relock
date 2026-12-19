# 小米平板 6S Pro 线刷回锁实战：方法论、工具清单与踩坑复盘

> 本文基于真实实战（2026-12，机型 `sheng`，序列号已脱敏为 `<DEVICE_SERIAL>`）复盘，配套教程见 `docs/zh/guide.md`，归档记录见 `docs/zh/handoff.md`。

## 一、有效方法论

### 1. 两步回锁法

将「线刷恢复」与「回锁 BL」拆为两个独立阶段：

1. **第一步**：用官方 `flash_all.bat`（不 Lock 版本）刷入完整官方线刷包，正常开机进入 HyperOS 桌面，逐项确认 Wi-Fi、声音、512GB 存储、系统版本正常；
2. **第二步**：确认无误后重新进 Fastboot，执行 `fastboot flashing lock`（或 `flash_all_lock.bat` / MiFlash「全部删除并 Lock」）。

**为什么有效**：回锁前系统仍处于解锁状态，具备完整救援能力——一旦开机异常可立即重刷，而一步到位（直接 `flash_all_lock.bat`）一旦 AVB 相关分区刷写不完整，回锁后切槽或 OTA 即变砖且无法远程救援。

### 2. A/B 双槽 `_ab` 覆盖审计法

刷机前审计 `flash_all.bat` 脚本内容、刷机后逐项核对日志，确认以下双槽分区均已覆写成功：

```text
boot_ab / dtbo_ab / vbmeta_ab / vbmeta_system_ab
init_boot_ab / vendor_boot_ab / recovery_ab
```

**为什么有效**：第三方系统（如 Debian 13）曾占用 B 槽、擦除 `dtbo_b`，可能禁用 `vbmeta_b` 校验。`_ab` 覆写意味着 A、B 两槽同时被官方镜像重置，消除跨槽 AVB 失败隐患。审计「脚本 + 实际日志」双重验证，缺一不可。

### 3. 官方 CDN 节点探测法

小米官方镜像分发于多个 CDN 节点，部分节点（如 `bigota.d.miui.com`）会返回 `403 Forbidden`。下载前用 `curl.exe -I`（HEAD 请求）探测各节点连通性，选择返回 `200 OK` 的节点直连下载：

```powershell
curl.exe -I "https://bn.d.miui.com/<ROM_PATH>/<FILE>.tgz"
curl.exe -I "https://cdnorg.d.miui.com/<ROM_PATH>/<FILE>.tgz"
```

**为什么有效**：避免盲目重试单一节点浪费时间；实测 `bn.d.miui.com` 国内直连即可 `200 OK`，无需代理即可满速下载（配合多线程下载器更佳）。

### 4. 回锁后「查找设备存储损坏」零风险阶梯排查法

弹窗出现后按以下阶梯逐级排查，**严禁跳步直接刷 persist**：

1. **重启 / 硬件检查**：重启 3 次观察复现性；确认 Wi-Fi、蓝牙、传感器、指纹、OTA 是否全部正常——正常则可判定为 persist 状态不同步（软件状态问题），而非硬件损坏；
2. **关闭查找设备 → 退出小米账号**：清除账号侧与设备侧的查找设备状态关联；
3. **系统内恢复出厂设置（官方 Recovery 双清）**：重置 `persist` 之外的本地状态，查找设备本地存储重新初始化。

**为什么有效**：弹窗根因是 `flash_all.bat` 默认不刷 `persist.img`，跨系统 + 回锁后 `persist` 内查找设备本地存储状态不同步。双清即彻底自愈，无需盲刷 `persist.img`（避免丢 Widevine L1 等硬件级数据）、无需送修。

## 二、可用软件与工具清单

| 工具 | 用途 | 获取方式 | 实测表现 |
| --- | --- | --- | --- |
| Google Android SDK Platform-Tools（`fastboot.exe` / `adb.exe`） | Fastboot 刷写、设备状态查询（`getvar`）、ADB 侧系统信息核验 | Google 官方开发者网站下载，解压至 `D:\platform-tools\` | 稳定可靠；注意新版 `fastboot` 刷写时会打印良性的 `Fetching super ... FAILED (unknown command)` 提示（见坑 3） |
| Windows 内置 `tar.exe` | 解压线刷包 `.tgz` | Windows 10 1809+ / Windows 11 系统自带，无需安装 | 完美解压小米线刷包，免去安装 7-Zip/WinRAR |
| Windows 内置 `certutil` | 校验线刷包 MD5 | 系统自带 | `certutil -hashfile <file> MD5` 输出与官方值逐字符比对，简单可靠 |
| 多线程下载器（IDM / Motrix / Aria2） | 高速下载 ~9.5GB 线刷包 | IDM 官网 / Motrix 官网与 GitHub / Aria2 GitHub | 多线程直连 `bn.d.miui.com` 可满速；支持断点续传，对超大文件必要 |
| `XiaomiFirmwareUpdater/miui-updates-tracker`（`data/latest.yml`） | 追踪各机型最新官方固件版本与直链 | GitHub 仓库 `XiaomiFirmwareUpdater/miui-updates-tracker`，读取 `data/latest.yml` | 可直接查到 `sheng` 最新国行正式版版本号、直链、MD5，免去在官网层层翻找 |
| 官方 `flash_all.bat`（线刷包内自带） | 执行完整官方线刷（无需 MiFlash） | 随官方线刷包 `.tgz` 解压自带 | 可独立完成线刷，无需强依赖 MiFlash；注意需 `D:\platform-tools` 在 `PATH`（见坑 2）；回锁阶段另有 `flash_all_lock.bat` |

## 三、走过的弯路与踩过的坑（真实实测复盘）

### 坑 1：`bigota.d.miui.com` 返回 403 Forbidden

**现象**：按历史链接/默认节点 `bigota.d.miui.com` 下载线刷包，服务器返回 `403 Forbidden`。

**实测结论**：`bn.d.miui.com`（国内直连）与 `cdnorg.d.miui.com` 均返回 `200 OK`，换节点即可正常下载。

**教训**：小米 CDN 有多个节点，下载前先 `curl -I` 探测，不要在单一节点上反复重试。

### 坑 2：`flash_all.bat` 调用裸命令 `fastboot`，PATH 与路径要求

**现象**：直接双击运行 `flash_all.bat` 报错中断——脚本内部调用的是裸命令 `fastboot`，若未将 `D:\platform-tools` 加入 `PATH`，批处理找不到可执行文件。

**实测结论**：

- 运行前确保 `D:\platform-tools` 已加入 `PATH`（PowerShell 会话级 `$env:Path = "D:\platform-tools;" + $env:Path` 亦可）；
- 线刷包必须解压到**全英文、无空格的短路径**（如 `D:\sheng_rom\`），中文/空格路径会导致 MiFlash / 批处理脚本报错中断。

### 坑 3：新版 fastboot 刷写时打印 `Fetching super ... FAILED (remote: 'unknown command')`

**现象**：新版 Google `fastboot` 刷写时每条分区都会先打印：

```text
Fetching super (offset=0, size=100000) FAILED (remote: 'unknown command')
```

**实测结论**：这是**正常良性提示**（fastboot 探测 super 分区偏移的兼容性探测，旧 bootloader 不支持该命令），只要后续出现 `Sending ...` 与 `Writing ... OKAY` 即为刷写成功。**切勿误判为失败而拔线**——刷写中途拔线才是真正的变砖风险。

### 坑 4：B 槽被第三方系统占用，回锁前必须审计双槽覆写

**现象**：设备 B 槽曾刷入 Debian 13，且 `dtbo_b` 已被擦除，可能禁用过 `vbmeta_b` 校验。

**实测结论**：回锁前必须审计 `flash_all.bat` 脚本与实际刷写日志，确认以下分区**均已双槽覆写成功**：

```text
boot_ab / dtbo_ab / vbmeta_ab / vbmeta_system_ab
init_boot_ab / vendor_boot_ab / recovery_ab
```

若任一分区未成功，切槽或 OTA 会因 AVB 校验失败而**变砖**。

### 坑 5：回锁 BL 后持续弹出「查找设备存储损坏」

**现象**：回锁后重启持续弹出「查找设备存储损坏，您的设备处于不安全的状态」——重启 3 次复现，开启查找设备也弹；但 Wi-Fi、蓝牙、传感器、指纹、OTA 全部正常。

**根因**：`flash_all.bat` 默认**不刷 `persist.img`**（设计如此，persist 含校准与 DRM 数据），跨系统（Debian → HyperOS）+ 回锁后，`persist` 内查找设备本地存储状态不同步。

**实测解法（零风险阶梯排查法）**：关闭查找设备 → 退出小米账号 → 系统内恢复出厂设置（官方 Recovery 双清）→ **彻底自愈**。

**教训**：无需盲刷 `persist.img`（避免丢 Widevine L1），也无需送修。先做软件侧阶梯排查，再考虑任何底层操作。

### 坑 6：清理空壳目录被进程占用

**现象**：清理 `D:\sheng_rom\` 时，删除后留下一个无法移除的空壳目录，提示被占用。

**根因**：仍有 `cmd` 窗口当前路径停留在该目录内，进程占用了目录句柄。

**实测解法**：关闭停留在该目录的终端窗口，即可正常移除空壳目录。

---

最终结果：线刷 `OS3.0.306.0.WNXCNXM` 成功，BL 已回锁，「查找设备存储损坏」弹窗经双清自愈。详见 `docs/zh/handoff.md`。
