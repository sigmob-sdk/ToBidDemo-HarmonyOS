# SDK接入配置

## 1. 依赖来源

根目录 `.ohpmrc`：

```
registry=https://ohpm.openharmony.cn/ohpm/,https://ohpm.sigmob.com/repos/ohpm
```

多个仓库地址用英文逗号分隔，按书写顺序优先。`https://ohpm.sigmob.com/repos/ohpm` 为 ToBid 鸿蒙远程仓库。

本 Demo 使用仓库内 HAR（`tobid-sdk-ohos/`）。自有工程也可改为远程版本号，例如 `"@tobid/adsdk": "5.1.3"`。

渠道 Adapter HAR 内部写的是版本号（如 `"@csj/openadsdk": "7.6.4"`），**不会**因为业务模块写了 `file:` 就改走本地。必须在工程根 `oh-package.json5` 用 `overrides` 把聚合 SDK 和渠道 SDK 都钉到本地 HAR，否则 `ohpm install` 仍会去远程仓拉包（穿山甲未上架时就会报 `00617101` / `NOTFOUND`）。

替换 HAR 后若安装异常，可先清理 `oh_modules` 再执行 `ohpm install`。

工程级 `build-profile.json5` 需开启 `useNormalizedOHMUrl: true`（字节码 HAR 要求）。

## 2. 环境要求

| 项目 | 要求                    |
|------|-----------------------|
| 系统 | HarmonyOS Next        |
| API | API 12+               |
| IDE | DevEco Studio 5.0+    |
| 语言 | ArkTS（推荐 Strict Mode） |
| 核心包 | `@tobid/adsdk` 5.1.3  |

## 3. 聚合 SDK 引入

本 Demo 在 `entry/oh-package.json5` 中的写法：

```json5
{
  "dependencies": {
    "@tobid/adsdk": "file:../tobid-sdk-ohos/Core/adsdk-5.1.3.har",
    "@sigmob/common": "1.0.5"
  }
}
```

远程仓接入时将 `file:` 换成版本号即可。然后执行：

```bash
ohpm install
```

## 4. 渠道适配器引入

按后台配置的渠道声明 Adapter。Demo 同时引入了对应渠道 SDK HAR。完整列表见 `entry/oh-package.json5`。

```json5
{
  "dependencies": {
    "@tobid/adsdk": "file:../tobid-sdk-ohos/Core/adsdk-5.1.3.har",
    "@tobid/huawei_adapter": "file:../tobid-sdk-ohos/AdNetworks/huawei/tobid_huawei_adapter-5.1.3.har",
    "@tobid/csj_adapter": "file:../tobid-sdk-ohos/AdNetworks/csj/tobid_csj_adapter-5.1.3.har",
    "@tobid/gdt_adapter": "file:../tobid-sdk-ohos/AdNetworks/gdt/tobid_gdt_adapter-5.1.3.har",
    "@tobid/kuaishou_adapter": "file:../tobid-sdk-ohos/AdNetworks/kuaishou/tobid_ks_adapter-5.1.3.har",
    "@tobid/gromore_adapter": "file:../tobid-sdk-ohos/AdNetworks/gromore/tobid_gromore_adapter-5.1.3.har"
  }
}
```

> **无需手动 import 注册**：官聚渠道（csj / gromore / gdt / kuaishou / huawei）的 Adapter 已由 SDK 内部内置注册，并在瀑布流命中该渠道时通过动态 `import` **懒加载**。业务侧不需要在初始化前写 `import '@tobid/xxx_adapter'`。

### 4.1 runtimeOnly 配置（必须）

由于 Adapter 是通过变量形式的动态 `import(moduleName)` 加载的，编译期无法静态解析，**必须**在业务模块的 `build-profile.json5` 中额外声明 `runtimeOnly`，否则模块不参与编译、运行时加载失败（错误码 `800040`）：

```json5
{
  "buildOption": {
    "arkOptions": {
      "runtimeOnly": {
        "packages": [
          "@tobid/huawei_adapter",
          "@tobid/csj_adapter",
          "@tobid/gdt_adapter",
          "@tobid/kuaishou_adapter",
          "@tobid/gromore_adapter"
        ]
      }
    }
  }
}
```

> 名字需与 `dependencies` 完全一致。Demo 参考：`entry/build-profile.json5`。

若后台配置了某渠道但依赖未引入（或 `runtimeOnly` 未声明、release 包混淆掉了 Adapter 类名），加载阶段会返回错误码 `800040`（适配器错误）。渠道清单、渠道 SDK 版本与排查方式见 [第三方广告网络配置说明](../第三方广告网络配置说明/README.md)。

## 5. 权限配置（module.json5）

在入口模块 `module.json5` 的 `requestPermissions` 中按需声明（Demo `entry/src/main/module.json5` 参考）：

| 权限 | 用途 | 建议 |
|------|------|------|
| `ohos.permission.INTERNET` | 广告请求 / 素材下载 / 埋点上报 | **必选** |
| `ohos.permission.APP_TRACKING_CONSENT` | OAID / 广告标识相关 | 推荐（合规同意后使用） |
| `ohos.permission.GET_NETWORK_INFO` | 网络类型采集 | 推荐 |
| `ohos.permission.GET_WIFI_INFO` | WiFi 信息 / MAC | 可选 |
| `ohos.permission.APPROXIMATELY_LOCATION` | 粗略定位（部分渠道定向） | 可选 |
| `ohos.permission.ACCELEROMETER` | 摇一摇等互动 | 可选 |
| `ohos.permission.VIBRATE` | 震动反馈 | 可选 |
| `ohos.permission.STORE_PERSISTENT_DATA` | 持久化数据 | 可选 |

详细说明见 [权限与合规说明](../权限与合规说明/README.md)。

## 6. 工程注意点

1. 初始化必须使用 **`UIAbilityContext`**（如 `EntryAbility` 的 `this.context`），不要使用错误的 Context 类型。
2. Banner / 原生广告依赖 ArkUI 组件渲染，请在页面生命周期内创建与销毁广告对象。
3. 建议参考仓库 Demo：`entry/src/main/ets/ads/`。

## 7. 验证接入

```typescript
import { ToBidAdSDK } from '@tobid/adsdk';

console.info(`ToBid version = ${ToBidAdSDK.sdkVersion()}`);
```
