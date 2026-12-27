# PGEM10 调色盘移植（Find X6 Pro）

把 OPPO Find X10 Pro Max（PYK110，ColorOS 17）相机中的「调色盘」功能与预设移植到 OPPO Find X6 Pro（PGEM10）的 KernelSU 模块。支持在 KernelSU 管理器里一键开/关，**无需重启**；不刷机、不修改系统分区，全部通过运行时挂载实现。

> 仅适用于已获取 KernelSU root 的 Find X6 Pro（PGEM10，ColorOS 17）。其它机型/版本未测试。

## 功能

- 照片模式出现 PYK110 的调色盘入口与面板（影调 / 饱和度 / 风格强度 / 柔光）。
- 新增预设可用：清透、琥珀、和光、浓郁、霓虹、冷调闪光、暖调闪光、反差黑白 等（基于 PYK110 LUT）。
- 原 Find X6 Pro 自带的滤镜与预设保持可用。
- KernelSU 模块卡片「执行」按钮一键开/关，**免重启**。
- 关闭后完整卸载全部挂载层，恢复 X6 原版相机行为。
- 开关状态写入模块 `state` 文件，重启后由 `service.sh` 自动恢复上次状态。
- 不关闭 SELinux，不替换相机 APK 与 X6 原版 `libCombineLut.so`。

## 测试环境

| 项目 | 值 |
| --- | --- |
| 机型 | OPPO Find X6 Pro（PGEM10 / OP528BL1） |
| 系统 | ColorOS 17，PGEM10_17.0.1.201(CN01) |
| 内核 | 5.15.197-android13-8-o-01222-g5db9a745ae6b |
| Root | KernelSU v3.3.2（32767-7，LKM 越狱模式） |
| 移植来源 | Find X10 Pro Max，PYK110_17.0.2.301(CN01) |

其它机型、系统版本、相机 APK 版本均未测试。

## 安装

### 方式一：KernelSU 管理器安装（推荐）

1. 在本仓库 Releases 下载 `pgem10_palette_manual-v1.0.zip`。
2. KernelSU 管理器 → 模块 → 安装 → 选择该 zip → 重启一次。
3. 重启后在模块卡片点「执行」开启调色盘，再打开相机。

### 方式二：手动部署（adb）

把本仓库（除 `.git`、README 外的模块文件）推到手机：

```powershell
adb push .\pgem10_palette_manual /data/local/tmp/pgem10_palette_manual
adb shell su -M -c "cp -a /data/local/tmp/pgem10_palette_manual /data/adb/modules/ && chown -R 0:0 /data/adb/modules/pgem10_palette_manual && chmod 755 /data/adb/modules/pgem10_palette_manual/action.sh /data/adb/modules/pgem10_palette_manual/service.sh && rm -rf /data/local/tmp/pgem10_palette_manual"
```

模块目录名必须是 `pgem10_palette_manual`。

## 使用

### KernelSU 一键开关（免重启）

KernelSU 管理器 → 模块 → **PGEM10 调色盘手动开关** → 点「执行」：

- 当前关闭 → 开启：挂载三处 payload，自动 force-stop 相机，重新打开相机即出现调色盘。
- 当前开启 → 关闭：循环卸载全部挂载层，恢复 X6 原版，重新打开相机即恢复。

### 命令行

```powershell
adb shell su -M -c "sh /data/adb/modules/pgem10_palette_manual/action.sh"          # 切换开/关
adb shell su -M -c "sh /data/adb/modules/pgem10_palette_manual/action.sh status"   # 查看状态
adb shell su -M -c "sh /data/adb/modules/pgem10_palette_manual/action.sh on"       # 开启
adb shell su -M -c "sh /data/adb/modules/pgem10_palette_manual/action.sh off"      # 关闭
```

状态文件：`/data/adb/modules/pgem10_palette_manual/state`（`on` / `off`）。

## 工作原理

开启时对 payload 文件执行 `chcon u:object_r:vendor_configs_file:s0`，然后 bind 挂载：

| 目标路径 | 来源 | 内容 |
| --- | --- | --- |
| `/odm/etc/camera/basictone` | `payload/basictone` | X6 basictone + PYK BaseLut、palette SC16Lut、SimTool 配置 |
| `/odm/etc/camera/config/oplus_camera_config` | `payload/config/oplus_camera_config` | 相机 feature 配置 |
| `/odm/etc/camera/meishe_lut` | `payload/meishe_lut` | 146 个 LUT（含 PYK 新预设） |

关键处理：

- PYK 新 LUT 多为 `.MS-LUT` v3，X6 自带的 Meishe SDK 不支持，已降级为 v1/17；`qing_tou.bin`、`hu_po.bin` 由 v3/65 三线性降采样为 v1/64。
- 使用 `chcon` + bind，而不是带 `context=` 的 tmpfs（后者会被 SELinux `associate` 规则拒绝）。
- 关闭时循环 `umount` 全部挂载层，不改动 `/odm` 原始文件。

## 目录结构

```text
pgem10_palette_manual/
├── module.prop                 # KernelSU 模块信息
├── action.sh                   # 免重启开/关脚本（模块卡片「执行」调用）
├── service.sh                  # 开机自动恢复上次状态
├── README.md
└── payload/
    ├── basictone/              # 48 个文件
    ├── config/oplus_camera_config
    └── meishe_lut/             # 146 个 LUT
```

## 已知问题

1. **视频模式冻结**：开启调色盘后切到视频模式，预览冻结、UI 卡死。日志为 `Camera 5: configureStreamsLocked: Set of requested inputs/outputs not supported by HAL` 与 `FRO-URO ... Input Dependencies errored out`。点「执行」关闭调色盘后视频恢复正常。原因与三处挂载同时生效相关，尚未解决。
2. **仅照片模式验证**：人像、夜景、专业等其它模式未系统验证。
3. **灵感构图未移植**：AI 构图未包含在本模块中（PYK 的 `embedding_fp16.bin` 约 271 MB，另涉及 ISP/NPU 依赖）。
4. **版本敏感**：仅测试上述 PGEM10 ColorOS 17 版本；系统 OTA 或相机 APK 更新后可能失效。
5. **需要 KernelSU root**：非 root 环境无法使用。
6. **首次启动黑预览**：个别情况下切换后首次打开相机预览短暂黑屏，重新打开相机即恢复。
7. **重启自动恢复**：依赖 `service.sh`；若个别系统上未生效，手动点一次「执行」即可。

## 卸载

1. 点「执行」关闭（或命令行 `action.sh off`），确认三处挂载已卸载。
2. KernelSU 管理器移除模块，或执行 `rm -rf /data/adb/modules/pgem10_palette_manual`，重启。

## 免责声明

- 本模块仅为个人研究与备份用途。payload 中的 LUT、配置等资源来自 OPPO 官方 OTA 固件，版权归 OPPO 及相关权利人所有，请勿用于商业用途。
- 修改系统组件存在风险，使用前请自行备份；因使用本模块导致的任何问题由使用者自行承担。
- 本项目与 OPPO、OnePlus、realme 官方无关。
