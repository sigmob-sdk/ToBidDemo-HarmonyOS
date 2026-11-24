# ToBid HarmonyOS 媒体接入文档

> SDK 包名：`@tobid/adsdk`（本 Demo 附带 HAR 版本 5.1.3）  
> 适用系统：HarmonyOS Next（API 12+）  
> 编程语言：ArkTS  
> 文档目录：`ReadMe/HarmonyOS/`

本文档描述**媒体对外公开 API**。实现以 `@tobid/adsdk` 导出接口与 Demo（`entry/`）为准。

## 目录

### 老版本升级

| 文档 | 说明                            |
|------|-------------------------------|
| [迁移至 5.x 版本](./HarmonyOS/迁移至5.x版本/README.md) | 2.x / 旧 5.x → 当前 5.1.3 的不兼容变更 |

### 必读

| 文档 | 说明 |
|------|------|
| [SDK接入配置](./HarmonyOS/SDK接入配置/README.md) | 依赖引入、权限、编译配置 |
| [初始化说明](./HarmonyOS/初始化说明/README.md) | `ToBidAdSDK.init` / 版本 / 全局能力 |
| [开屏广告](./HarmonyOS/广告类型/开屏广告/README.md) | `TBSplashAd` |
| [激励视频](./HarmonyOS/广告类型/激励视频/README.md) | `TBRewardVideoAd` |
| [插屏广告](./HarmonyOS/广告类型/插屏广告/README.md) | `TBInterstitialAd` |
| [横幅广告](./HarmonyOS/广告类型/横幅广告/README.md) | `TBBannerAdLoader` + `TBBannerAdComponent` |
| [原生广告](./HarmonyOS/广告类型/原生广告/README.md) | `TBNativeAdLoader` + `TBNativeAdComponent` |
| [第三方广告网络配置说明](./HarmonyOS/第三方广告网络配置说明/README.md) | 适配器 HAR 列表 |
| [隐私设置](./HarmonyOS/高级设置/隐私设置/README.md) | 个性化 / 年龄 / 隐私控制器 |
| [权限与合规说明](./HarmonyOS/权限与合规说明/README.md) | `module.json5` 权限 |

### 高级设置

| 文档 | 说明 |
|------|------|
| [广告过滤](./HarmonyOS/高级设置/广告过滤/README.md) | `WaterfallFilter` |
| [预置分组](./HarmonyOS/高级设置/预置分组/README.md) | 本地预置策略 |
| [自定义流量分组](./HarmonyOS/高级设置/自定义流量分组/README.md) | 流量分组 |
| [原转自定义模板](./HarmonyOS/高级设置/原转自定义模板/README.md) | `TBCustomTemplateListener` |
| [广告对象](./HarmonyOS/高级设置/广告对象/README.md) | `TBAdInfo` |
| [三方收益回传](./HarmonyOS/高级设置/三方收益回传/README.md) | 曝光回传 eCPM |
| [前置初始化](./HarmonyOS/高级设置/前置初始化/README.md) | `preInitConfigures` |
| [自定义广告网络](./HarmonyOS/高级设置/自定义广告网络/README.md) | 自定义 Adapter 协议 |

### 排查

| 文档 | 说明 |
|------|------|
| [错误码](./HarmonyOS/错误码/README.md) | 聚合错误码 8000xx |
| [常见问题](./HarmonyOS/常见问题/README.md) | FAQ |

## 重要约定

1. **必须先 `await ToBidAdSDK.init(UIAbilityContext, SDKConfig)`，再加载广告。**
2. **渠道 Adapter 需在 `oh-package.json5` 声明依赖，并在 `build-profile.json5` 的 `arkOptions.runtimeOnly.packages` 中声明同名包**（SDK 通过动态 import 加载，不需要手写 import 语句）。
3. 示例中的 `placementId` / `appId` 请替换为 ToBid 后台真实配置。
4. 本文不保证第三方 ADN 私有错误码全集；以各 ADN 官方文档为准。
