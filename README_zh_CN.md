<div align="center">

# Xiaomi Pad 6S Pro — HyperOS 恢复与回锁

一套经过实测验证的完整操作手册：把刷成单系统 Debian 13 的小米平板 6S Pro 12.4（国行，代号 `sheng`）安全线刷恢复到小米官方 HyperOS 3 稳定版，并完成 Bootloader 回锁——包含让回锁真正安全的 A/B 双槽审计与恢复出厂自愈步骤。

[English](README.md) · **简体中文**

[![License](https://img.shields.io/badge/license-MIT-blue?style=flat-square)](LICENSE)
[![Device](https://img.shields.io/badge/%E8%AE%BE%E5%A4%87-sheng%20%7C%2024018RPACC-orange?style=flat-square)](docs/zh/guide.md)
[![Target ROM](https://img.shields.io/badge/HyperOS-OS3.0.306.0.WNXCNXM-red?style=flat-square)](docs/zh/guide.md)
[![Platform](https://img.shields.io/badge/%E5%B9%B3%E5%8F%B0-Windows%20PowerShell%20%2B%20fastboot-informational?style=flat-square)](scripts/README_zh_CN.md)

[完整指南](docs/zh/guide.md) · [踩坑与工具](docs/zh/pitfalls-and-tools.md) · [交接记录](docs/zh/handoff.md) · [脚本说明](scripts/README_zh_CN.md) · [Gitee 镜像](https://gitee.com/yukingai/xiaomi-pad-6s-pro-hyperos-restore-relock)

</div>

> 仓库：[github.com/yukingai/xiaomi-pad-6s-pro-hyperos-restore-relock](https://github.com/yukingai/xiaomi-pad-6s-pro-hyperos-restore-relock)

## 项目说明

这是一个**文档与脚本仓库**——不托管任何固件镜像。它完整记录了一条真实走通、最终成功的路径：

- **起点状态：** 单系统 Debian 13，刷入 `slot b`（`dtbo_b` 已擦除、`boot_b` 为 Debian 内核、`userdata` 已格式化为 ext4）。
- **终点状态：** 小米官方最新国行稳定版 **HyperOS 3（`OS3.0.306.0.WNXCNXM`，Android 16.0）**，Bootloader 通过 `fastboot oem lock` **成功回锁**，设备恢复健康、保修状态回归。

所有内容均在真实设备上实际执行并验证通过后才整理成文。

## 安全红线

以下几条是本次操作中防止变砖的硬性底线，任何一条都不可跳过：

- **严格匹配 CNXM。** 只允许刷入版本号精确为 `OS3.0.306.0.WNXCNXM`（国行稳定版、区域代码一致）的线刷包。在回锁路径上刷错区域或版本不匹配的包，可能导致 `sheng` 直接硬砖。
- **防回滚（anti-rollback）必须重视。** 最新版包携带 `anti=1`。刷入版本低于设备当前防回滚熔丝值的包会被拒绝，并可能导致设备无法启动——永远使用最新官方包，不要使用手上遗留的旧包。
- **两步回锁法。** 只有在（1）官方完整 ROM 已验证可正常启动、（2）下方 A/B 双槽审计通过之后，才允许回锁。绝不从半刷写状态直接执行 `fastboot oem lock`。
- **A/B 双槽 `_ab` 覆盖审计。** 回锁前，审计 `flash_all.bat` 与实际刷机日志，确认 7 组核心启动与校验分区（`boot_ab`、`init_boot_ab`、`vendor_boot_ab`、`dtbo_ab`、`vbmeta_ab`、`vbmeta_system_ab`、`recovery_ab`）均已在 `slot a` 与 `slot b` 完整覆写为原厂签名镜像，防止残留 B 槽第三方修改导致切槽或 OTA 时 AVB 校验失败变砖。

## 仓库目录结构

```text
.
├── README.md                     # 英文主文档
├── README_zh_CN.md               # 简体中文文档（本文件）
├── docs/
│   ├── en/
│   │   ├── guide.md              # 恢复 + 回锁完整分步指南（英文）
│   │   ├── pitfalls-and-tools.md # 踩坑记录与工具链（英文）
│   │   └── handoff.md            # 设备状态交接记录（英文）
│   └── zh/
│       ├── guide.md
│       ├── pitfalls-and-tools.md
│       └── handoff.md
└── scripts/
    ├── README.md                 # 脚本使用说明（英文）
    ├── README_zh_CN.md           # 脚本使用说明（中文）
    └── *.ps1                     # fastboot 步骤的 PowerShell 自动化脚本
```

## 快速开始

fastboot 流程已用 PowerShell 脚本自动化（在 Windows 上以管理员 PowerShell 运行，设备进入 bootloader 模式，platform-tools 的 `fastboot` 已加入 `PATH`）：

1. **准备** — 校验设备连接与当前槽位：`fastboot getvar current_slot`，确认序列号为 `<DEVICE_SERIAL>`。
2. **刷入官方包** — 对解包后的 `OS3.0.306.0.WNXCNXM` 线刷包运行刷机脚本，按指南将两个槽位全部刷齐。
3. **双槽审计** — 运行审计脚本，转储并比对 `slot a` 与 `slot b` 的 `_ab` 分区覆盖情况。
4. **回锁** — 审计干净之后才执行：`fastboot oem lock`，并在设备端确认。
5. **恢复出厂（双清）** — 如果回锁后出现「查找设备存储损坏，您的设备处于不安全的状态」弹窗，执行一次官方恢复出厂设置，设备即自愈并干净启动。

具体脚本名称与参数见 [scripts/README_zh_CN.md](scripts/README_zh_CN.md)，完整注解流程见 [docs/zh/guide.md](docs/zh/guide.md)。

## 核心踩坑速览

| # | 踩坑点 | 忽略后果 |
| --- | --- | --- |
| 1 | 在 `sheng` 上刷非 CNXM 或错误区域的包 | 变砖风险 / 刷写被拒 |
| 2 | 使用低于设备防回滚等级（`anti=1`）的旧包 | 设备无法启动 |
| 3 | 从 Debian 槽位一步直接 `fastboot oem lock` | 锁死在非 HyperOS 槽位 → 循环重启 |
| 4 | 回锁前跳过 `_ab` 双槽审计 | 回锁后出现「存储损坏 / 不安全状态」弹窗 |
| 5 | 回锁弹窗出现后不做官方恢复出厂 | 弹窗每次开机持续出现 |

完整背景与解决方法：[docs/zh/pitfalls-and-tools.md](docs/zh/pitfalls-and-tools.md)。

## 文档索引

- 简体中文：[指南](docs/zh/guide.md) · [踩坑与工具](docs/zh/pitfalls-and-tools.md) · [交接记录](docs/zh/handoff.md) · [脚本说明](scripts/README_zh_CN.md)
- English: [Guide](docs/en/guide.md) · [Pitfalls & Tools](docs/en/pitfalls-and-tools.md) · [Handoff](docs/en/handoff.md) · [Scripts](scripts/README.md)

## 免责声明

本文档中的所有命令都会修改分区，用错机型或刷错版本可能导致设备变砖。本手册仅针对一台设备（`sheng`，`24018RPACC`，12+512GB，国行版）和一个版本（`OS3.0.306.0.WNXCNXM`）记录。执行任何命令前，请逐项核对与你自身设备相关的标识信息。操作风险自负。

## 许可证

以 [MIT 协议](LICENSE)发布。
