# PGEM10 调色盘 + 灵感构图移植（Find X6 Pro）

把 OPPO Find X10 Pro Max（PYK110，ColorOS 17）相机中的「调色盘」与「灵感构图」功能移植到 OPPO Find X6 Pro（PGEM10）的免刷机方案。整套方案由两个组件组成：

- `pgem10_palette_manual-v1.1.zip`：KernelSU 模块，负责调色盘 LUT/配置、灵感构图 UI 入口与开机免重启开关。
- `OmniCam-AIComp-X6v7-signed.apk`：LSPosed 模块，负责实时井字构图、陀螺仪引导与云端灵感推荐。

> 仅适用于已获取 root 的 Find X6 Pro（PGEM10，ColorOS 17）。不刷机、不修改系统分区，全部通过运行时挂载与 LSPosed hook 实现。

## 功能

- 照片模式出现 PYK110 的调色盘入口与面板（影调 / 饱和度 / 风格强度 / 柔光）。
- 新增预设可用：清透、琥珀、和光、浓郁、霓虹、冷调闪光、暖调闪光、反差黑白等（基于 PYK110 LUT）。
- 原 Find X6 Pro 自带的滤镜与预设保持可用。
- 照片模式出现灵感构图入口；实时井字构图框、姿态引导和视觉跟踪修正可用。
- 灵感推荐走 OPPO 云端接口，画面包含人物或可推荐场景时会返回参考构图与样张。
- 调色盘 KernelSU 模块支持一键开/关，免重启；LSPosed 模块只作用于 `com.oplus.camera`。

## 测试环境

| 项目 | 值 |
| --- | --- |
| 机型 | OPPO Find X6 Pro（PGEM10 / OP528BL1） |
| 系统 | ColorOS 17，PGEM10_17.0.1.201(CN01) |
| 内核 | 5.15.197-android13-8-o-01222-g5db9a745ae6b |
| Root | KernelSU v3.3.2（32767-7，LKM 越狱模式） |
| 移植来源 | Find X10 Pro Max，PYK110_17.0.2.301(CN01) |
| LSPosed 模块 | `local.jiege.camera`，仅作用 `com.oplus.camera` |

其它机型、系统版本、相机 APK 版本均未测试。

## 安装

### 1. 安装调色盘 KernelSU 模块

1. 下载 `pgem10_palette_manual-v1.1.zip`。
2. KernelSU 管理器 → 模块 → 安装 → 选择该 zip → 重启一次。
3. 重启后在模块卡片点「执行」开启。

### 2. 安装灵感构图 LSPosed 模块

1. 下载 `OmniCam-AIComp-X6v7-signed.apk`。
2. 使用 `adb install -r` 安装，或在文件管理器中安装。
3. LSPosed 中启用 `OmniCam Opus`，作用范围勾选 `com.oplus.camera`，然后重启。

### 3. 写入两个必要 root 属性

```powershell
adb shell su -M -c "resetprop persist.camera.composition.compos.algo.bypass 1"
adb shell su -M -c "resetprop persist.camera.composition.track.algo.bypass false"
adb shell am force-stop com.oplus.camera
```

验证：

```powershell
adb shell getprop persist.camera.composition.compos.algo.bypass
adb shell getprop persist.camera.composition.track.algo.bypass
```

应分别返回 `1` 和 `false`。这两个属性不能清除，否则实时构图框会消失。

## 使用

### 调色盘开关（免重启）

KernelSU 管理器 → 模块 → **PGEM10 调色盘与灵感构图入口** → 点「执行」。

也可以命令行：

```powershell
adb shell su -M -c "sh /data/adb/modules/pgem10_palette_manual/action.sh on"
adb shell su -M -c "sh /data/adb/modules/pgem10_palette_manual/action.sh off"
adb shell su -M -c "sh /data/adb/modules/pgem10_palette_manual/action.sh status"
```

### 灵感构图

确认 LSPosed 模块已启用后，打开相机 → 灵感构图 → 井字模式。实时构图框应随陀螺仪和画面特征移动；灵感推荐在有可推荐画面时返回参考图。

## 工作原理

调色盘模块对 payload 执行 `chcon u:object_r:vendor_configs_file:s0`，然后 bind 挂载四处：

| 目标路径 | 来源 | 内容 |
| --- | --- | --- |
| `/odm/etc/camera/basictone` | `payload/basictone` | X6 basictone + PYK BaseLut、palette SC16Lut、SimTool 配置 |
| `/odm/etc/camera/config/oplus_camera_config` | `payload/config/oplus_camera_config` | 调色盘 + 灵感构图合并配置 |
| `/odm/etc/camera/config/camera_unit_feature_config.protobuf` | `payload/config/camera_unit_feature_config.protobuf` | 追加 ai_composition 的 feature 配置 |
| `/odm/etc/camera/meishe_lut` | `payload/meishe_lut` | 146 个 LUT（含 PYK 新预设） |

灵感构图不走 PYK 的 MTK 本地 AI 构图库。LSPosed 模块通过 hook 相机构图流，注入可用的固定 JSON 渲染结果，并在跟踪路径上接入陀螺仪姿态和视觉跟踪锚点。

## 已知问题

1. **本地 AI 构图引擎不可用**：PYK 的 `libai_camera_composition_lite2.so` / `libAITracker.so` 依赖 MTK APU/LLM，X6 Pro 高通骁龙 8 Gen 2 无法直接运行，因此实时构图采用兼容 hook 方案。
2. **灵感推荐依赖云端与账号**：需要网络和 OPPO 账号相关环境；返回 `3110` 通常是画面暂无推荐结果，`3111` 是未检测到人物，不是 PGEM10 机型白名单。
3. **视频模式待完整验证**：视频拍摄界面没有带入 X10 的视频录制 UI；连续录制和成片保存尚未完整验证。
4. **仅照片模式验证**：人像、夜景、专业等其它模式未系统验证。
5. **版本敏感**：仅测试上述 PGEM10 ColorOS 17 版本；系统 OTA 或相机 APK 更新后可能失效。
6. **需要 KernelSU root + LSPosed**：非 root 环境无法使用。
7. **APK 使用 Android Debug 签名**：当前发布包为已验证的 debug 签名构建；后续升级如需保留数据，请继续使用同一签名，或卸载后重装。

## 卸载

1. 调色盘模块点「执行」关闭，确认挂载已卸载，再在 KernelSU 管理器移除模块。
2. LSPosed 中停用并卸载 `OmniCam Opus`。
3. 删除两个 `persist.camera.composition.*` 属性后重启。

## 免责声明

- 本项目仅为个人研究与备份用途。payload 中的 LUT、配置和相机逻辑来自 OPPO 官方 OTA 固件，版权归 OPPO 及相关权利人所有，请勿用于商业用途。
- 灵感构图 APK 基于用户提供的 OmniCam Opus 模块改造，仅用于 Find X6 Pro 的兼容研究。
- 修改系统组件存在风险，使用前请自行备份；因使用本模块导致的任何问题由使用者自行承担。
- 本项目与 OPPO、OnePlus、realme 官方无关。
