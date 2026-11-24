# ToBid HarmonyOS Demo1

ToBid 聚合广告 SDK（`@tobid/adsdk` 5.1.0）的 HarmonyOS Next 示例工程。用于对照接入开屏、激励视频、插屏、横幅、原生广告，以及自定义 Adapter、原转自定义模板等能力。

本仓库是**媒体 Demo**，不包含聚合 SDK 源码。运行依赖目录 `tobid-sdk-ohos/` 中的 HAR，以及 ToBid / 开放鸿蒙 ohpm 仓库中的公共依赖。

## 环境

| 项 | 要求 |
|---|---|
| 系统 | HarmonyOS Next |
| API | compatible 12+ / target 20（见 `build-profile.json5`） |
| IDE | DevEco Studio 5.0 及以上 |
| 语言 | ArkTS |

## 快速开始

1. 用 DevEco Studio 打开本仓库根目录。
2. 在 IDE 中为 `com.tobid.ohosdemo` **启用自动签名**（File → Project Structure → Signing Configs）。仓库不包含证书和密钥。
3. 执行 `ohpm install`（或由 DevEco 同步依赖）。
4. 编译并安装 `entry` 模块到真机或模拟器。

根目录 `.ohpmrc` 已配置：

```
https://ohpm.openharmony.cn/ohpm/
https://ohpm.sigmob.com/repos/ohpm
```

登录凭证请放在用户级 `~/.ohpmrc`，不要写入本仓库。

## 发布到 GitHub

请 **新建空仓库再 `git init`**。首次提交前确认：

- 工程里没有 `.ohos/`、`*.p12`、`*.p7b`、`*.cer`
- `build-profile.json5` 没有 `signingConfigs`（证书路径、加密口令不要入库；克隆后在 IDE 里重新自动签名）

## 工程结构

```
entry/                    Demo 应用
custom_gdt_adapter/       自定义优量汇 Adapter 示例
tobid-sdk-ohos/           聚合 SDK 与渠道 Adapter / 渠道 SDK HAR
ReadMe/HarmonyOS/         媒体接入文档
```

`entry/oh-package.json5` 通过 `file:../tobid-sdk-ohos/...` 引用 HAR。Adapter HAR 内部仍是版本号依赖，工程根 `oh-package.json5` 的 `overrides` 必须同步指向同一批本地 HAR，否则 `ohpm install` 会去远程仓拉穿山甲等未上架的包。渠道 Adapter 还须写在 `entry/build-profile.json5` 的 `arkOptions.runtimeOnly.packages` 中，否则运行时动态加载会失败（错误码 `800040`）。

## 广告位

Demo 内置 `appId` **50400**，以及与 1.7.3 Demo 相同的广告位列表（`entry/src/main/resources/rawfile/*_placement_ids.json`），仅供体验。上线请到 [ToBid 后台](https://www.tobid.cn) 创建自己的应用与广告位后替换。

## 文档

完整接入说明见 [ReadMe/README.md](./ReadMe/README.md)。

SDK 缺陷与商务问题请走 ToBid 官方支持渠道。本仓库 Issues 仅处理 Demo 工程本身的问题。

## 许可

Demo 源码（`entry/`、`custom_*_adapter/` 及本仓库文档）以 [Apache License 2.0](./LICENSE) 授权。

`tobid-sdk-ohos/` 内的 HAR 及第三方广告网络 SDK（穿山甲、优量汇、快手、华为等）遵循各自厂商许可，**不允许默认视为与 Demo 相同的开源协议**。二次分发前请自行确认各 SDK 的授权范围。
