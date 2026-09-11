# 权限与合规说明

在入口模块 `module.json5` 的 `requestPermissions` 中按需声明。Demo 参考：`entry/src/main/module.json5`。

| 权限 | 用途 | 建议 |
|------|------|------|
| `ohos.permission.INTERNET` | 广告请求 / 素材下载 / 埋点上报 | **必选** |
| `ohos.permission.APP_TRACKING_CONSENT` | OAID / 广告标识 | 推荐（用户同意后再采集） |
| `ohos.permission.GET_NETWORK_INFO` | 网络类型 | 推荐 |
| `ohos.permission.GET_WIFI_INFO` | Wi-Fi 信息 | 可选 |
| `ohos.permission.APPROXIMATELY_LOCATION` | 粗略定位（部分渠道定向） | 可选，需合规告知 |
| `ohos.permission.ACCELEROMETER` | 摇一摇等互动 | 可选 |
| `ohos.permission.VIBRATE` | 震动反馈 | 可选 |
| `ohos.permission.STORE_PERSISTENT_DATA` | 持久化 | 可选 |

个性化推荐、年龄与自定义隐私控制器见 [隐私设置](../高级设置/隐私设置/README.md)。

上线应用请在隐私政策中说明广告与设备标识的使用方式，并遵循各广告网络与 HarmonyOS 的合规要求。
