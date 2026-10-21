# 自定义广告网络

ToBid 支持自定义广告平台功能，您可以通过本功能接入 ToBid 暂未聚合的广告平台。本章引导您完成 HarmonyOS 端自定义广告平台（Adapter）的实现。

> 本文所有协议签名均以当前仓库 `adsdk` 实际导出为准。若与线上历史文档（iOS/Android 版本或旧版鸿蒙文档）存在差异，**以本文为准**。

## 1. 支持的广告类型

| 广告类型 | 需继承的适配器基类 | 对应回调桥 |
|---|---|---|
| 初始化配置（**必需**） | `TBCustomConfigAdapter` | `TBCustomConfigAdapterBridge` |
| 开屏广告 Splash | `TBCustomSplashAdAdapter` | `TBCustomSplashAdAdapterBridge` |
| 激励视频广告 RewardedVideo | `TBCustomRewardVideoAdAdapter` | `TBCustomRewardVideoAdAdapterBridge` |
| 插屏广告 Interstitial | `TBCustomInterstitialAdAdapter` | `TBCustomInterstitialAdAdapterBridge` |
| 原生广告 Native | `TBCustomNativeAdAdapter` | `TBCustomNativeAdAdapterBridge` |
| 横幅广告 Banner | `TBCustomBannerAdAdapter` | `TBCustomBannerAdAdapterBridge` |

除上表外，还有两个**共用**的辅助回调桥（由 SDK 在构造适配器时注入，不需要您实现，只需在恰当时机调用）：

- `TBCustomVideoBridge<T>`：视频播放开始 / 结束 / 出错 / 进度
- `TBCustomDislikeBridge<T>`：Dislike 弹窗展示 / 取消 / 选中（仅原生、Banner）

完整示例工程：

- `custom_gdt_adapter`：真实渠道（优量汇）实现，含竞价参数采集

## 2. 核心实现流程

1. 在 ToBid 后台添加自定义广告平台，并配置**模块名**与各广告类型的**适配器类名**。
2. 在工程中新建一个 HarmonyOS 静态库模块（`har`），其包名与后台配置的模块名一致。
3. 实现配置适配器（继承 `TBCustomConfigAdapter`），完成渠道 SDK 初始化，并经 bridge 回报成功/失败。
4. 按需实现各广告类型适配器，实现 `loadAd()` / `destory()`，并经对应 `*Bridge` 回传全部生命周期事件。
5. 在模块 `Index.ets` 中**导出**全部适配器类。
6. 在宿主模块（如 `entry`）的 `oh-package.json5` 声明依赖，并在 `build-profile.json5` 的 `arkOptions.runtimeOnly.packages` 中声明同名包。
7. 在 ToBid 后台把该自定义网络配置进瀑布流。

SDK 侧的装载过程是**全自动**的：SDK 读取策略下发的 `module_name` 动态 `import()` 该模块，再按下发的类名反射实例化，**宿主无需手写任何 import 或注册代码**。

## 3. 注意事项

1. 自定义 Adapter 需按照示例中相应方法的**语义**调用，否则会影响收益统计与填充率。
2. 由于 ToBid 通过动态 `import` 装载自定义适配器，**必须**在宿主模块的 `build-profile.json5` 中正确添加 `runtimeOnly.packages`，否则会加载 Adapter 失败（错误码 `800040`）。
3. 广告 `loadAd` 之前，请确保对应渠道 SDK 已初始化成功（由配置适配器回报）。
4. 所有调用自定义 Adapter 的方法均在**主线程**，请勿在其中做耗时操作。
5. 广告对象的 show / click / close 等回调必须在 load 成功回调**之后**发生。
6. 同一次 `loadAd` 的成功与失败回调**互斥且只允许回调一次**。
7. 自定义 Adapter 支持**客户端竞价（C2S）**；服务端竞价（S2S）需要与 ToBid 服务端对接协议，不建议在自定义渠道中自行实现（详见 [第 14 节](#14-关于服务端竞价s2s)）。
8. 混淆配置需保留适配器类名与被反射调用的成员，否则反射实例化会失败。

## 4. 工程配置

### 4.1 模块与导出

自定义适配器模块是一个标准 `har`，`oh-package.json5` 需要依赖 ToBid SDK：

```json5
{
  "name": "@custom/gdt_adapter",
  "version": "1.0.0",
  "main": "Index.ets",
  "dependencies": {
    "@sigmob/common": "1.0.5",
    "@tobid/adsdk": "file:../tobid-sdk-ohos/Core/adsdk-5.1.0.har"
  }
}
```

模块根目录 `Index.ets` 必须导出全部适配器类（类名需与后台配置一致）：

```typescript
export { ConfigAdapter } from './src/main/ets/ConfigAdapter'
export { SplashAdAdapter } from './src/main/ets/SplashAdAdapter'
export { RewardVideoAdAdapter } from './src/main/ets/RewardVideoAdAdapter'
export { InterstitialAdAdapter } from './src/main/ets/InterstitialAdAdapter'
export { BannerAdAdapter } from './src/main/ets/BannerAdAdapter'
export { NativeAdAdapter } from './src/main/ets/NativeAdAdapter'
```

### 4.2 宿主依赖与 runtimeOnly

`runtimeOnly` 需要配置在**宿主模块**（`entry`）的 `build-profile.json5`，而不是适配器模块自身：

```json5
// entry/build-profile.json5
{
  "buildOption": {
    "arkOptions": {
      "runtimeOnly": {
        "packages": [
          "@custom/gdt_adapter"
        ]
      }
    }
  }
}
```

```json5
// entry/oh-package.json5
{
  "dependencies": {
    "@custom/gdt_adapter": "file:../custom_gdt_adapter"
  }
}
```

### 4.3 后台配置（模块名 + 类名）

后台需要为自定义渠道填写模块名（即 `oh-package.json5` 里的 `name`）以及 6 个类名字段：

| 后台字段 | 用途 | 推荐类名 |
|---|---|---|
| `config_adapter` | 初始化配置适配器 | `ConfigAdapter` |
| `splash_adapter` | 开屏 | `SplashAdAdapter` |
| `rv_adapter` | 激励视频 | `RewardVideoAdAdapter` |
| `interstitial_adapter` | 插屏 | `InterstitialAdAdapter` |
| `native_adapter` | 原生 | `NativeAdAdapter` |
| `banner_adapter` | 横幅 | `BannerAdAdapter` |

> **重要**：类名字段必须**逐个填写**。SDK 的默认类名兜底只在字段为 `undefined` 时生效，而后台下发的空值是空字符串，不会命中兜底，会直接抛出 `800040`。为减少配置出错，建议类名就使用上表的推荐命名。

> **原生渲染约束**：当后台该广告位配置为「原生自渲染/原生转其它形式（原转）」时，无论上层请求的是激励还是插屏，SDK 都会取 `native_adapter` 字段实例化 `NativeAdAdapter`。因此若要支持原转，`native_adapter` 必须配置且已实现。

SDK 反射实例化时固定按三个位置传参：

```typescript
new ES[className](bridge, videoBridge, dislikeBridge)
```

因此适配器的构造函数参数顺序必须与所继承基类保持一致（开屏/激励/插屏为 2 个参数，原生/Banner 为 3 个参数），不要自行增删或调序。

## 5. 公共基类与参数

### 5.1 TBCustomAdapter

所有广告类型适配器的公共基类：

```typescript
export abstract class TBCustomAdapter {
  /** 适配器实例唯一标识，构造时自动生成 */
  readonly id: string

  /**
   * 广告是否处于可播放/可用状态
   * 默认返回 false，开屏 / 激励 / 插屏适配器【必须重写】，否则聚合层会认为无可用广告
   */
  isAdReady(): boolean {
    return false
  }

  /** 加载广告 */
  abstract loadAd(parameter: TBParameter): void

  /** 释放资源（注意：方法名为 destory，非 destroy） */
  abstract destory(): void

  /** 服务端竞价：返回竞价所需参数 */
  async biddingWithParams(params: TBParameter): Promise<TBHeaderBiddingData> {
    return new TBHeaderBiddingData()
  }

  /** 竞胜/竞败结果通知 */
  async didReceiveBidResult(result: TBBidResultModel): Promise<void> {
  }

  /** 展示阶段上报给聚合的渠道附加信息（会随展示事件上报） */
  getShowNetworkInfo(): Record<string, Object> {
    return {}
  }

  /** 渠道透出的扩展信息（会透传给媒体侧的展示回调） */
  getMediaExtra(): Record<string, Object> {
    return {}
  }
}
```

> `isAdReady()` 是**实时状态**查询：聚合层在展示前会调用它判断该渠道是否还有可用广告。原生与 Banner（以及原转场景）不依赖它，而是依赖 `onAdDidLoad` 回调；**开屏、激励、插屏必须重写**，否则会一直被判定为「无可用广告」。

### 5.2 TBParameter

`loadAd` / `showAd` 收到的广告参数：

```typescript
export interface TBParameter {
  /** 上下文 */
  context: common.UIAbilityContext
  /** 渠道广告位 ID */
  placementId: string
  /** 渠道配置（后台下发的原始配置） */
  element: ssp.ElementOptions
  /** 广告尺寸，单位 vp（Banner / 原生 / 开屏使用） */
  adSize: Size
  /** 是否参与竞价 */
  isHeaderBidding: boolean
  /** 竞价类型：normal = 0 / s2s = 1 / c2s = 2 */
  bidType: TBType.BidType
  /** 服务端竞价响应（仅 S2S） */
  hbResponse?: ssp.HBResponse
  /** oaid */
  oaid: Optional<string>
  /** 【自定义渠道重点】后台为该自定义渠道配置的自定义 JSON 参数 */
  customInfo?: Record<string, Object>
  /** 媒体在 load 时透传的扩展参数 */
  extra: Record<string, Object>
  /** 媒体在 show 时透传的扩展参数 */
  showExtra: Record<string, Object>
  /** 隐私合规代理 */
  privacyDelegate?: ToBidCustomPrivacyController
}
```

自定义渠道所需的渠道私有参数（如渠道自己的 slotId、渠道特有开关）统一放在后台的自定义参数中，通过 `parameter.customInfo` 读取：

```typescript
loadAd(parameter: TBParameter): void {
  const str: string = JSON.stringify(parameter.customInfo ?? {})
  const data: CustomData = JSON.parse(str) as CustomData
  // ...
}
```

### 5.3 TBAdapterExtra

回报给聚合的附加信息（竞价价格、模板尺寸等）：

```typescript
export interface TBAdapterExtra {
  /** 广告价格，单位：分【客户端竞价必填】 */
  ecpm?: string
  /** 货币类型，默认 CNY */
  currency?: TBType.Currency
  /** 渠道请求 ID / 交易 ID */
  transId?: string
  /** 模板渲染后的实际宽，单位 vp【Banner / 原生模板渲染必填】 */
  width?: number
  /** 模板渲染后的实际高，单位 vp【Banner / 原生模板渲染必填】 */
  height?: number
}
```

> `ecpm` 的单位是**分**，且聚合层在换算时使用**向下取整**，不会虚报出价。

## 6. 初始化配置

自定义 Adapter **必须**有配置类，用于完成渠道 SDK 初始化及渠道信息采集。

### 6.1 协议内容

```typescript
export abstract class TBCustomConfigAdapter {
  /** 回传初始化结果使用的 bridge，由 SDK 构造时注入 */
  readonly bridge: TBCustomConfigAdapterBridge

  protected constructor(bridge: TBCustomConfigAdapterBridge) {
    this.bridge = bridge
  }

  /**
   * 适配器初始化
   * @param config 初始化信息，自定义渠道的 appId / appKey 等请从 config.extra 中获取
   */
  abstract initializedAdapter(config: TBSDKInitConfig): void;

  /** 渠道 SDK 版本号 */
  abstract networkSdkVersion(): string;

  /** 渠道 SDK 最低支持的 API 版本，返回 undefined 表示不做限制 */
  minSupportApiVersion(): number | undefined {
    return undefined
  }

  /** 适配器版本号 */
  adapterVersion(): string | undefined {
    return undefined
  }

  /** 隐私配置更新；初始化方法调用前一定会触发一次 */
  adPrivacyUpdate(privacy: TBPrivacyConfig): void {
  }
}
```

`TBSDKInitConfig` 中自定义渠道相关字段：

```typescript
export interface TBSDKInitConfig {
  context: common.UIAbilityContext
  appID: string                 // 自定义渠道请从 extra 中获取
  appKey?: string               // 自定义渠道请从 extra 中获取
  appName?: string
  channelId: number
  publisherId?: string
  custom: boolean               // 自定义渠道为 true
  extra: Record<string, Object> // 后台为该自定义渠道配置的初始化参数
  privacyController?: ToBidCustomPrivacyController
}
```

### 6.2 回调协议

渠道初始化结果通过 `TBCustomConfigAdapterBridge` 通知给 ToBid：

```typescript
export abstract class TBCustomConfigAdapterBridge {
  /**
   * 渠道 SDK 即将开始初始化
   * 请在真正调用渠道 SDK 的 init 之前调用，用于聚合侧记录初始化耗时
   */
  abstract initializeAdapterBefore(adapter: TBCustomConfigAdapter, config?: Object): void

  /** 渠道 SDK 初始化成功 */
  abstract initializeSuccessed(adapter: TBCustomConfigAdapter): void;

  /** 渠道 SDK 初始化失败 */
  abstract initializeFailed(adapter: TBCustomConfigAdapter, error: BusinessError): void;
}
```

### 6.3 示例

```typescript
import { TBCustomConfigAdapter, TBSDKInitConfig } from '@tobid/adsdk';

export class ConfigAdapter extends TBCustomConfigAdapter {
  initializedAdapter(config: TBSDKInitConfig): void {
    const str: string = JSON.stringify(config.extra)
    const data: CustomData = JSON.parse(str) as CustomData

    // 1. 先告知聚合即将初始化
    this.bridge.initializeAdapterBefore(this)

    // 2. 调用渠道 SDK 初始化，并在其回调中回报结果
    if (data.init_state !== 0) {
      this.bridge.initializeSuccessed(this)
    } else {
      this.bridge.initializeFailed(this, { code: -1234, name: 'custom_adapter', message: str })
    }
  }

  networkSdkVersion(): string {
    return '1.0.0'
  }
}
```

> 初始化失败后，该渠道在本次生命周期内不会参与广告加载。请确保渠道 SDK 的初始化回调**一定会**触发到 `initializeSuccessed` 或 `initializeFailed` 之一。

## 7. 自定义开屏广告

### 7.1 协议内容

```typescript
export abstract class TBCustomSplashAdAdapter extends TBCustomAdapter {
  readonly bridge: TBCustomSplashAdAdapterBridge
  readonly videoBridge: TBCustomVideoBridge

  protected constructor(
    bridge: TBCustomSplashAdAdapterBridge,
    videoBridge: TBCustomVideoBridge,
  ) {
    super()
    this.bridge = bridge
    this.videoBridge = videoBridge
  }

  /** 展示广告；渠道自带全屏容器时在此调用渠道的 show */
  showAd(parameter: TBParameter): void {
  }

  /** 广告组件；渠道需要由宿主提供容器时，在此返回可挂载的节点 */
  registerWrapBuilder(parameter: TBParameter): Optional<TBNodeModel> {
    return undefined
  }
}
```

继承自 `TBCustomAdapter` 的 `loadAd()`、`destory()` 必须实现，`isAdReady()` **必须重写**。

`TBNodeModel` 的定义见 [10.4 节](#104-tbmediationviewcreator-与-tbnodemodel)。开屏有两种接入方式，二选一：

- 渠道自带全屏展示能力：实现 `showAd()`，`registerWrapBuilder()` 保持默认。
- 渠道只提供视图：实现 `registerWrapBuilder()` 返回 `TBNodeModel`，由聚合层挂载到开屏容器中。

### 7.2 回调协议

```typescript
export abstract class TBCustomSplashAdAdapterBridge extends TBCustomAdapterBridge {
  /** 广告出价成功（竞价场景）；继承自 TBCustomAdapterBridge */
  abstract onAdRequstSuccess(adapter: TBCustomAdapter, extra: TBAdapterExtra): void;

  /** 广告缓存成功，可以展示 */
  abstract onAdDidLoad(adapter: TBCustomAdapter): void;

  /** 广告加载失败 */
  abstract onAdDidLoadError(adapter: TBCustomAdapter, error: BusinessError,
    extra?: Record<string, Object>): void;

  /** 广告展示 */
  abstract onAdShow(adapter: TBCustomAdapter): void;

  /** 广告展示失败 */
  abstract onAdShowError(adapter: TBCustomAdapter, error: BusinessError): void;

  /** 广告点击 */
  abstract onAdClick(adapter: TBCustomAdapter): void;

  /** 广告跳过 */
  abstract onAdSkip(adapter: TBCustomAdapter): void;

  /** 广告关闭 */
  abstract onAdClose(adapter: TBCustomAdapter): void;

  /** 倒计时结束 */
  abstract onAdCounterZero(adapter: TBCustomAdapter): void;
}
```

### 7.3 示例

```typescript
export class SplashAdAdapter extends TBCustomSplashAdAdapter {
  private data: CustomData | undefined

  constructor(bridge: TBCustomSplashAdAdapterBridge, videoBridge: TBCustomVideoBridge) {
    super(bridge, videoBridge)
  }

  isAdReady(): boolean {
    return this.data?.fill_type === 1
  }

  loadAd(parameter: TBParameter): void {
    const str: string = JSON.stringify(parameter.customInfo ?? {})
    const data: CustomData = JSON.parse(str) as CustomData
    this.data = data
    // 调用渠道 SDK 加载，在渠道回调中：
    // 竞价场景先报价
    this.bridge.onAdRequstSuccess(this, { ecpm: `${data.ecpm}` })
    // 再回报缓存成功
    this.bridge.onAdDidLoad(this)
    // 或失败（与成功互斥，只回调一次）
    // this.bridge.onAdDidLoadError(this, { code: -1234, name: 'custom_adapter', message: str })
  }

  showAd(parameter: TBParameter): void {
    // 调用渠道 SDK 展示；在渠道 show 回调中调用 this.bridge.onAdShow(this)
  }

  destory(): void {
    this.data = undefined
  }
}
```

## 8. 自定义激励视频广告

### 8.1 协议内容

```typescript
export abstract class TBCustomRewardVideoAdAdapter extends TBCustomAdapter {
  readonly bridge: TBCustomRewardVideoAdAdapterBridge
  readonly videoBridge: TBCustomVideoBridge

  protected constructor(
    bridge: TBCustomRewardVideoAdAdapterBridge,
    videoBridge: TBCustomVideoBridge
  ) {
    super()
    this.bridge = bridge
    this.videoBridge = videoBridge
  }

  /** 播放广告【必须实现】 */
  abstract showAd(parameter: TBParameter): void
}
```

同样必须实现 `loadAd()`、`destory()`，并重写 `isAdReady()`。

### 8.2 回调协议

```typescript
export abstract class TBCustomRewardVideoAdAdapterBridge extends TBCustomAdapterBridge {
  /** 广告出价成功（竞价场景） */
  abstract onAdRequstSuccess(adapter: TBCustomAdapter, extra: TBAdapterExtra): void;

  /** 达到奖励条件 */
  abstract onRewardArrived(adapter: TBCustomAdapter, reward: TBReward): void;

  /** 广告缓存成功 */
  abstract onAdDidLoad(adapter: TBCustomAdapter): void;

  /** 广告加载失败 */
  abstract onAdDidLoadError(adapter: TBCustomAdapter, error: BusinessError,
    extra?: Record<string, Object>): void;

  /** 广告展示 */
  abstract onAdShow(adapter: TBCustomAdapter): void;

  /** 广告展示失败 */
  abstract onAdShowError(adapter: TBCustomAdapter, error: BusinessError): void;

  /** 广告点击 */
  abstract onAdClick(adapter: TBCustomAdapter): void;

  /** 广告跳过 */
  abstract onAdSkip(adapter: TBCustomAdapter): void;

  /** 广告即将关闭 */
  abstract onAdWillClose(adapter: TBCustomAdapter): void;

  /** 广告已关闭 */
  abstract onAdClose(adapter: TBCustomAdapter): void;

  /** 视频播放完成 */
  abstract onVideoAdComplete(adapter: TBCustomAdapter): void;
}
```

> 视频播放**开始 / 出错 / 进度**不在此桥上，请使用注入的 `this.videoBridge`（见 [第 12 节](#12-视频与-dislike-回调)）。

`TBReward` 结构：

```typescript
export class TBReward {
  readonly isRewardValid: boolean = false   // 奖励是否有效
  transId?: string                          // 聚合侧交易 ID
  readonly thirdTransId?: string            // 渠道侧交易 ID
  readonly userId?: string
  rewardName?: string
  rewardAmount: number = 0
  rewardAction?: string

  constructor(isRewardValid: boolean = false, transId?: string,
    thirdTransId?: string, userId?: string)
}
```

构造示例：

```typescript
const reward: TBReward = new TBReward(true, parameter.extra['transId'] as string, thirdTransId)
reward.rewardName = '金币'
reward.rewardAmount = 100
this.bridge.onRewardArrived(this, reward)
```

### 8.3 示例

```typescript
export class RewardVideoAdAdapter extends TBCustomRewardVideoAdAdapter {
  private data: CustomData | undefined

  constructor(bridge: TBCustomRewardVideoAdAdapterBridge, videoBridge: TBCustomVideoBridge) {
    super(bridge, videoBridge)
  }

  isAdReady(): boolean {
    return this.data?.fill_type === 1
  }

  loadAd(parameter: TBParameter): void {
    const str: string = JSON.stringify(parameter.customInfo ?? {})
    const data: CustomData = JSON.parse(str) as CustomData
    this.data = data

    if (data.fill_type === 1) {
      this.bridge.onAdRequstSuccess(this, { ecpm: `${data.ecpm}` })
      this.bridge.onAdDidLoad(this)
    } else {
      this.bridge.onAdDidLoadError(this, { code: -1234, name: 'custom_adapter', message: str })
    }
  }

  showAd(parameter: TBParameter): void {
    // 渠道展示回调中依次：
    // this.bridge.onAdShow(this)
    // this.videoBridge.onVideoPlayStart(this)
    // this.bridge.onVideoAdComplete(this)
    // this.bridge.onRewardArrived(this, reward)
    // this.bridge.onAdWillClose(this) / this.bridge.onAdClose(this)
  }

  destory(): void {
    this.data = undefined
  }
}
```

## 9. 自定义插屏广告

### 9.1 协议内容

```typescript
export abstract class TBCustomInterstitialAdAdapter extends TBCustomAdapter {
  readonly bridge: TBCustomInterstitialAdAdapterBridge
  readonly videoBridge: TBCustomVideoBridge

  protected constructor(
    bridge: TBCustomInterstitialAdAdapterBridge,
    videoBridge: TBCustomVideoBridge
  ) {
    super()
    this.bridge = bridge
    this.videoBridge = videoBridge
  }

  /** 播放广告 */
  showAd(parameter: TBParameter): void {
  }

  /** 播放组件；渠道只提供视图时使用 */
  registerWrapBuilder(parameter: TBParameter): Optional<TBNodeModel> {
    return undefined
  }
}
```

与开屏一致：`showAd()` 与 `registerWrapBuilder()` 二选一实现，`loadAd()` / `destory()` 必须实现，`isAdReady()` 必须重写。

### 9.2 回调协议

```typescript
export abstract class TBCustomInterstitialAdAdapterBridge extends TBCustomAdapterBridge {
  abstract onAdRequstSuccess(adapter: TBCustomAdapter, extra: TBAdapterExtra): void;
  abstract onAdDidLoad(adapter: TBCustomAdapter): void;
  abstract onAdDidLoadError(adapter: TBCustomAdapter, error: BusinessError,
    extra?: Record<string, Object>): void;
  abstract onAdShow(adapter: TBCustomAdapter): void;
  abstract onAdShowError(adapter: TBCustomAdapter, error: BusinessError): void;
  abstract onAdClick(adapter: TBCustomAdapter): void;
  abstract onAdSkip(adapter: TBCustomAdapter): void;
  abstract onAdClose(adapter: TBCustomAdapter): void;
}
```

> 插屏视频类广告的播放事件统一走 `this.videoBridge`。

## 10. 自定义原生广告

原生广告与前三种最大的差异是：**一次 load 可返回多条广告**，每条广告用一个 `TBMediationNativeAd` 对象承载，素材与渲染能力都挂在该对象上。

### 10.1 协议内容

```typescript
export abstract class TBCustomNativeAdAdapter extends TBCustomAdapter {
  readonly bridge: TBCustomNativeAdAdapterBridge
  readonly videoBridge: TBCustomVideoBridge<Object>
  readonly dislikeBridge: TBCustomDislikeBridge<Object>

  protected constructor(
    bridge: TBCustomNativeAdAdapterBridge,
    videoBridge: TBCustomVideoBridge<Object>,
    dislikeBridge: TBCustomDislikeBridge<Object>
  ) {
    super()
    this.bridge = bridge
    this.videoBridge = videoBridge
    this.dislikeBridge = dislikeBridge
  }
}
```

原生适配器只需实现继承自 `TBCustomAdapter` 的 `loadAd()` 与 `destory()`；**不需要**重写 `isAdReady()`（聚合层以 `onAdDidLoad` 回调作为就绪依据）。

### 10.2 回调协议

```typescript
export abstract class TBCustomNativeAdAdapterBridge extends TBCustomAdapterBridge {
  /** 广告出价成功（竞价场景） */
  abstract onAdRequstSuccess(adapter: TBCustomAdapter, extra: TBAdapterExtra): void;

  /** 广告加载成功，返回原生广告对象数组 */
  abstract onAdDidLoad(adapter: TBCustomAdapter, datas: TBMediationNativeAd[]): void;

  /** 广告加载失败 */
  abstract onAdDidLoadError(adapter: TBCustomAdapter, error: BusinessError,
    extra?: Record<string, Object>): void;

  /** 广告曝光；originAd 为渠道原始广告对象（即 getOriginAd() 的返回值） */
  abstract onAdShow(adapter: TBCustomAdapter, originAd: Object): void;

  /** 广告点击 */
  abstract onAdClick(adapter: TBCustomAdapter, originAd: Object): void;

  /** 广告关闭 */
  abstract onAdClose(adapter: TBCustomAdapter, originAd: Object): void;

  /**
   * 模板渲染成功
   * @param extra 需在 extra.width / extra.height 中回报模板实际尺寸，单位 vp
   */
  abstract onRenderSuccess(adapter: TBCustomAdapter, originAd: Object, extra: TBAdapterExtra)

  /** 模板渲染失败 */
  abstract onRenderFail(adapter: TBCustomAdapter, originAd: Object, error: BusinessError)

  /** 广告被跳过（Draw 视频等场景，可选） */
  onAdSkiped(adapter: TBCustomAdapter, originAd: Object): void {}
}
```

> `onRenderSuccess` 仅**模板渲染**（`getRenderType()` 返回 `template`）时需要调用，并且必须在 `extra` 中带上 `width` / `height`（单位 vp），聚合层用它来确定容器尺寸。自渲染无需调用。

> 视频与 Dislike 事件不在此桥上，见 [第 12 节](#12-视频与-dislike-回调)。

### 10.3 TBMediationNativeAd

`onAdDidLoad` 返回的每个元素都是一个 `TBMediationNativeAd`，它定义了自渲染和模板渲染所需的全部信息：

```typescript
export abstract class TBMediationNativeAd {
  /** 渲染类型：模板渲染 or 自渲染【必须实现】 */
  abstract getRenderType(): TBType.RenderType;

  /** 信息流广告类型：信息流 or DrawVideo【必须实现】 */
  abstract getNativeType(): TBType.NativeType;

  /** 渠道原始广告对象；Bridge 回调中的 originAd 必须与此一致【必须实现】 */
  abstract getOriginAd(): Object;

  /** 组件渲染管理器；自渲染可返回 undefined【必须实现】 */
  abstract viewCreator(): Optional<TBMediationViewCreator>;

  /** 素材信息；模板渲染可返回 undefined【必须实现】 */
  abstract data(): Optional<TBMaterialData>

  /** 应用下载类合规信息 */
  getComplianceInfo(): Optional<TBMediationComplianceInfo> {
    return undefined;
  }

  /** 需要监听的可见区域比例数组 */
  getVisibleAreaRatios(): number[] {
    return [0, 1];
  }

  /**
   * 可见区域变化回调，用于渠道 SDK 内部判断展示比例、处理曝光与视频播放
   * @returns true: 渠道 SDK 自行处理展示逻辑；false: 渠道 SDK 不处理，由聚合层处理曝光
   */
  onVisibleAreaChange(isVisible: boolean, currentRatio: number): boolean {
    return false;
  }

  /** 执行广告点击逻辑（部分渠道需要主动触发） */
  clickAd(context: common.UIAbilityContext, event: ClickEvent) {
  }

  /** 设置视频静音 */
  setMediaViewMute(_isMute: boolean): void {
  }

  /**
   * 注册原生自渲染广告的点击组件 ID
   * @param rootAdComponentId 广告布局根节点 id
   * @param uiContext 当前组件上下文
   * @param clickViewIds 普通点击 id 集合，点击后跳转落地页再进行后续转化
   * @param creativeViewIds 创意点击 id 集合，点击后直接进行转化
   */
  registerViewForInteraction(rootAdComponentId: string, uiContext: UIContext,
    clickViewIds: string[], creativeViewIds: string[]) {
  }

  /** 模板视图就绪监听 */
  setTemplateViewReadyListener(listener: (() => void) | undefined): void {
  }

  /** 渲染模板广告 */
  render(windowStage: window.WindowStage, ctx: UIContext): void {
  }

  /** 释放资源 */
  destroy(): void {
  }

  /**
   * 展示渠道自带的 Dislike 弹窗
   * @returns true: 渠道已处理；false: 由聚合层处理
   */
  showDislikeDialog(ctx: UIContext, event?: ClickEvent): boolean {
    return false
  }
}
```

相关枚举（`TBType`）：

```typescript
enum RenderType { template = 1, render_self = 2 }
enum NativeType { feedAd = 1, drawAd = 2 }
enum MaterialType { unknow = 0, video = 1, largeImage = 2, smallImage = 3, groupImage = 4 }
enum AdInteractionType { unknow = 0, download = 1, h5 = 2 }
enum Currency { CNY = 'CNY', USD = 'USD', EUR = 'EUR' }
```

**曝光上报的两种方式**（务必只选其一，避免重复曝光）：

- 渠道 SDK 自行判断曝光：在 `onVisibleAreaChange` 中调用 `bridge.onAdShow(adapter, originAd)` 并返回 `true`。
- 渠道 SDK 有独立曝光回调：`onVisibleAreaChange` 保持默认返回 `false`，在渠道曝光回调中调用 `bridge.onAdShow(...)`。

### 10.4 TBMediationViewCreator 与 TBNodeModel

`TBMediationViewCreator` 是一个 **interface**（非抽象类），负责向聚合层提供可挂载的 ArkUI 节点：

```typescript
export interface TBMediationViewCreator {
  /** 自渲染的视频（媒体）组件节点；无视频返回 undefined */
  getMediaNode(): Optional<TBNodeModel>

  /** 模板渲染的整体视图节点；自渲染返回 undefined */
  getViewNode(): Optional<TBNodeModel>

  /** 渲染方法，模板渲染时由聚合层调用 */
  render(windowStage: window.WindowStage, ctx: UIContext): void
}
```

`TBNodeModel` 支持两种节点承载方式，二选一：

```typescript
export interface TBNodeModel {
  /** 方式一：WrappedBuilder（推荐，纯 ArkUI 声明式 UI） */
  wrap?: TBWrappedBuilder,
  /** 方式二：NodeController（渠道返回原生 XComponent / 自定义节点时使用） */
  nodeController?: NodeController
}

export interface TBWrappedBuilder {
  wrap: WrappedBuilder<[Record<string, Optional<Object>>]>
  args: Record<string, Optional<Object>>
}
```

`WrappedBuilder` 方式的完整写法：

```typescript
/** 全局 Builder 函数，参数必须是 Record<string, Optional<Object>> */
@Builder
export function buildAdView(params: Record<string, Optional<Object>>) {
  Stack() {
    Image(params['imageUrl'] as string)
      .width('100%')
      .height('100%')
  }
  .width(320)
  .height(75)
}

export class NativeViewCreator implements TBMediationViewCreator {
  getMediaNode(): Optional<TBNodeModel> {
    return undefined
  }

  getViewNode(): Optional<TBNodeModel> {
    const wrap: WrappedBuilder<[Record<string, Optional<Object>>]> = wrapBuilder(buildAdView)
    const args: Record<string, Optional<Object>> = { 'imageUrl': this.imageUrl }
    const wrapped: TBWrappedBuilder = { wrap: wrap, args: args }
    const nodeModel: TBNodeModel = { wrap: wrapped }
    return nodeModel
  }

  render(windowStage: window.WindowStage, ctx: UIContext): void {
    // 需要主动触发渠道渲染时在此调用；模板渲染完成后调用 bridge.onRenderSuccess
  }
}
```

### 10.5 TBMaterialData

自渲染广告的素材数据，由 `TBMediationNativeAd.data()` 返回。全部方法都有默认实现，按渠道实际能力重写即可；**模板渲染时可整体返回 `undefined`**。

```typescript
export abstract class TBMaterialData {
  /** 素材类型 */
  getMaterialType(): TBType.MaterialType { return TBType.MaterialType.unknow; }

  /** 广告交互类型（下载 / H5） */
  getInteractionType(): TBType.AdInteractionType { return TBType.AdInteractionType.unknow; }

  /** CTA 按钮文案，如「立即下载」「查看详情」 */
  getActionDescription(): Optional<string> { return undefined }

  /** 广告标题 */
  getAdTitle(): Optional<string> { return undefined; }

  /** 广告描述 */
  getAdDescription(): Optional<string> { return undefined; }

  /** 广告来源 */
  getAdSource(): Optional<string> { return undefined; }

  /** 广告角标 logo；string 时可能是 url，也可能是文字描述（如 adx 场景） */
  getAdLogo(): string | Resource | undefined { return undefined }

  /** 广告角标以自定义节点形式提供时使用 */
  getAdLogoNode(): Optional<NodeController> { return undefined }

  /** 广告图片集合；单图/组图有值，视频类为空 */
  getImageList(): TBAdImage[] { return []; }

  /** 应用 icon 链接 */
  getAppIconUrl(): string | undefined { return undefined }

  /** 应用下载次数文案，如「1000W+ 次下载」；非下载类为空 */
  getAppDownloadCountDes(): string | undefined { return undefined }

  /** 应用评论数 */
  getAppCommentNum(): number { return 0; }

  /** 应用评分，取值 0~5.0；非下载类为 0 */
  getAppScore(): number { return 0; }

  /** 视频封面 */
  getCoverUrl(): TBAdImage | undefined { return undefined; }

  /** 视频 url */
  getVideoUrl(): string | undefined { return undefined }

  /** 视频时长，单位秒 */
  getVideoDuration(): number { return 0; }
}
```

`TBAdImage`：

```typescript
export class TBAdImage {
  readonly width: number
  readonly height: number
  readonly imageUrl: string
  constructor(width: number, height: number, imageUrl: string)
}
```

### 10.6 TBMediationComplianceInfo

应用下载类广告的合规信息（「六要素」），由 `TBMediationNativeAd.getComplianceInfo()` 返回。下载类广告**必须**提供，否则可能不符合应用市场合规要求。

```typescript
export abstract class TBMediationComplianceInfo {
  /** 应用名称 */
  getAppName(): Optional<string> { return undefined; }

  /** 应用版本 */
  getAppVersion(): Optional<string> { return undefined; }

  /** 开发者名称 */
  getDeveloperName(): Optional<string> { return undefined; }

  /** 隐私协议 url */
  getPrivacyUrl(): Optional<string> { return undefined; }

  /** 权限名称与权限描述列表 */
  getPermissionsMap(): Optional<Map<string, string>> { return undefined; }

  /** 权限列表 url */
  getPermissionUrl(): Optional<string> { return undefined; }

  /** 产品功能介绍 url */
  getFunctionDescUrl(): Optional<string> { return undefined; }
}
```

### 10.7 示例

```typescript
export class NativeAdAdapter extends TBCustomNativeAdAdapter {
  private ads: MockNativeAd[] = []

  constructor(bridge: TBCustomNativeAdAdapterBridge,
    videoBridge: TBCustomVideoBridge<Object>,
    dislikeBridge: TBCustomDislikeBridge<Object>) {
    super(bridge, videoBridge, dislikeBridge)
  }

  loadAd(parameter: TBParameter): void {
    const str: string = JSON.stringify(parameter.customInfo ?? {})
    const data: CustomData = JSON.parse(str) as CustomData

    if (data.fill_type !== 1) {
      this.bridge.onAdDidLoadError(this, { code: -1234, name: 'custom_adapter', message: str })
      return
    }

    // 竞价场景先报价
    this.bridge.onAdRequstSuccess(this, { ecpm: `${data.ecpm}` })

    // 构造原生广告对象；Bridge / Adapter 引用统一用 WeakRef 持有，避免循环引用
    const bridgeRef: WeakRef<TBCustomNativeAdAdapterBridge> = new WeakRef(this.bridge)
    const adapterRef: WeakRef<TBCustomNativeAdAdapter> = new WeakRef(this)
    const ad: MockNativeAd = new MockNativeAd(originAd, bridgeRef, adapterRef, renderType)
    this.ads = [ad]

    this.bridge.onAdDidLoad(this, this.ads)
  }

  destory(): void {
    this.ads.forEach((ad: MockNativeAd) => ad.destroy())
    this.ads = []
  }
}
```

在 `TBMediationNativeAd` 实现中通过可见区域回调上报曝光：

```typescript
onVisibleAreaChange(isVisible: boolean, currentRatio: number): boolean {
  if (!isVisible || currentRatio < 1.0) {
    return false
  }
  const adapter: TBCustomNativeAdAdapter | undefined = this.adapterRef.deref()
  if (!adapter) {
    return false
  }
  this.bridgeRef.deref()?.onAdShow(adapter, this.originAd)
  return true
}
```

完整可运行示例见 `custom_gdt_adapter`。

## 11. 自定义横幅广告

Banner 的协议与原生**完全同构**：Banner 广告同样以 `TBMediationNativeAd` 数组返回，模板渲染与自渲染都支持，聚合层负责容器挂载与刷新。

### 11.1 协议内容

```typescript
export abstract class TBCustomBannerAdAdapter extends TBCustomAdapter {
  readonly bridge: TBCustomBannerAdAdapterBridge
  readonly videoBridge: TBCustomVideoBridge<Object>
  readonly dislikeBridge: TBCustomDislikeBridge<Object>

  protected constructor(
    bridge: TBCustomBannerAdAdapterBridge,
    videoBridge: TBCustomVideoBridge<Object>,
    dislikeBridge: TBCustomDislikeBridge<Object>
  ) {
    super()
    this.bridge = bridge
    this.videoBridge = videoBridge
    this.dislikeBridge = dislikeBridge
  }
}
```

### 11.2 回调协议

```typescript
export abstract class TBCustomBannerAdAdapterBridge extends TBCustomAdapterBridge {
  abstract onAdRequstSuccess(adapter: TBCustomAdapter, extra: TBAdapterExtra): void;
  abstract onAdDidLoad(adapter: TBCustomAdapter, datas: TBMediationNativeAd[]): void;
  abstract onAdDidLoadError(adapter: TBCustomAdapter, error: BusinessError,
    extra?: Record<string, Object>): void;
  abstract onAdShow(adapter: TBCustomAdapter, originAd: Object): void;
  abstract onAdClick(adapter: TBCustomAdapter, originAd: Object): void;
  abstract onAdClose(adapter: TBCustomAdapter, originAd: Object): void;
  abstract onRenderSuccess(adapter: TBCustomAdapter, originAd: Object, extra: TBAdapterExtra)
  abstract onRenderFail(adapter: TBCustomAdapter, originAd: Object, error: BusinessError)
}
```

与原生的差异仅在于：Banner 桥没有 `onAdSkiped`。其余用法与 [第 10 节](#10-自定义原生广告) 一致。

### 11.3 Banner 特别注意

1. **禁用渠道自带的自动轮播/自动刷新**，Banner 的刷新由聚合层统一调度，否则会造成重复曝光与收益统计异常。
2. 模板渲染必须在 `onRenderSuccess` 的 `extra` 中回报 `width` / `height`（单位 vp），聚合层据此确定容器尺寸。
3. 请求尺寸通过 `parameter.adSize` 获得（单位 vp）。

## 12. 视频与 Dislike 回调

这两个桥由 SDK 在构造适配器时注入（`this.videoBridge` / `this.dislikeBridge`），所有方法都有默认空实现，**只需在渠道有对应事件时调用**。

```typescript
export abstract class TBCustomVideoBridge<T = void> {
  /** 视频开始播放 */
  onVideoPlayStart(adapter: TBCustomAdapter, originAd?: T): void {}

  /** 视频播放完成 */
  onVideoAdComplete(adapter: TBCustomAdapter, originAd?: T): void {}

  /** 视频播放失败 */
  onVideoPlayError(adapter: TBCustomAdapter, error: BusinessError, originAd?: T): void {}

  /** 播放进度更新，单位由渠道决定（建议毫秒） */
  onProgressUpdate(adapter: TBCustomAdapter, current: number, duration: number, originAd?: T): void {}
}

export abstract class TBCustomDislikeBridge<T = void> {
  /** Dislike 弹窗展示 */
  onDislikeShow(adapter: TBCustomAdapter, originAd?: T): void {}

  /** Dislike 弹窗取消 */
  onDislikeCancel(adapter: TBCustomAdapter, originAd?: T): void {}

  /** Dislike 条目被选中 */
  onDislikeSelected(adapter: TBCustomAdapter, dislike: TBDislikeInfo, originAd?: T): void {}
}
```

泛型 `T` 的实参：

- 开屏 / 激励 / 插屏：`TBCustomVideoBridge`（即 `T = void`），调用时不传 `originAd`。
- 原生 / Banner：`TBCustomVideoBridge<Object>` / `TBCustomDislikeBridge<Object>`，调用时需传入对应的渠道原始广告对象。

## 13. 客户端竞价（C2S）

自定义 Adapter 支持客户端竞价。核心是：在**拿到价格的最早时机**通过 `onAdRequstSuccess` 告知聚合 SDK 出价成功。

### 13.1 判断当前是否为 C2S

```typescript
const isC2S: boolean =
  parameter.isHeaderBidding && parameter.bidType === TBType.BidType.c2s
```

`TBType.BidType` 取值：`normal = 0`、`s2s = 1`、`c2s = 2`。

### 13.2 上报出价

```typescript
loadAd(parameter: TBParameter): void {
  this.parameter = parameter
  // ... 调用渠道 SDK 加载
}

// 渠道加载完成回调中
private onChannelAdLoaded(ad: ChannelRewardAd): void {
  if (this.parameter?.isHeaderBidding) {
    const mediaExtra: Map<string, Object> = ad.getMediaExtraInfo()
    const price: Object | undefined = mediaExtra.get('price')
    const requestId: Object | undefined = mediaExtra.get('request_id')

    const extra: TBAdapterExtra = { transId: `${requestId}` }
    if (price !== undefined) {
      extra.ecpm = `${price}`          // 单位：分
      extra.currency = TBType.Currency.CNY
    }
    this.bridge.onAdRequstSuccess(this, extra)
  }
  this.bridge.onAdDidLoad(this)
}
```

要点：

1. `ecpm` 单位是**分**，字符串类型。聚合层在做汇率/系数换算时使用**向下取整**，不会虚报出价。
2. `onAdRequstSuccess` 只在 C2S 场景下产生竞价效果；非竞价场景调用不会报错，但没有意义。
3. **务必在最早能拿到价格的回调里**调用（例如渠道的 `onRequestSuccess` 而非 `onAdLoad`），否则会拖慢整个瀑布流的竞价时间。
4. `onAdRequstSuccess` 与 `onAdDidLoad` 是两个独立事件：前者表示「出价成功」，后者表示「广告已缓存可展示」。同一次加载中前者应先于后者。
5. 每次 load 的 `onAdRequstSuccess` 只需调用一次；聚合层有防重入保护，重复调用不会二次记价。

### 13.3 竞胜 / 竞败通知

竞价结束后，聚合层会通过 `didReceiveBidResult` 通知本适配器竞价结果，请在此调用渠道 SDK 的竞胜/竞败上报接口：

```typescript
async didReceiveBidResult(result: TBBidResultModel): Promise<void> {
  if (result.isWin) {
    // 渠道竞胜上报：result.secondPrice 为第二名价格（单位分）
  } else {
    // 渠道竞败上报：result.winnerPrice 为竞胜价格，result.lossReason 为竞败原因
  }
}
```

```typescript
export class TBBidResultModel {
  isWin: boolean = false        // 是否竞胜
  winnerPrice: number = 0       // 竞胜价格，单位分
  secondPrice: number = 0       // 第二名价格，单位分（竞胜时有值）
  lossReason: string = '10001'  // 竞败原因：1 = 价格低，2 = 超时，10001 = 其它；竞胜时为 '-1'
  winBidder: string = ''        // 竞胜方标识
}
```

> `didReceiveBidResult` 只在后台开启了竞价结果回传开关、且当前为 **C2S** 时才会触发；S2S 场景不会触发。如果渠道 SDK 没有竞胜/竞败上报接口，不重写此方法即可。

## 14. 关于服务端竞价（S2S）

`TBCustomAdapter` 提供了 S2S 竞价的入口：

```typescript
async biddingWithParams(params: TBParameter): Promise<TBHeaderBiddingData> {
  return new TBHeaderBiddingData()
}
```

```typescript
export class TBHeaderBiddingData {
  /** 竞价参数键值对，将由聚合 SDK 发往 ToBid 服务端 */
  data: Record<string, string>
  /** 渠道侧链路追踪标识（可选） */
  thrmei?: string
}
```

真实渠道的实现方式（以优量汇为例，参考 `custom_gdt_adapter/src/main/ets/acommon/Helper.ets`）：

```typescript
async biddingWithParams(params: TBParameter): Promise<TBHeaderBiddingData> {
  const buyerId: string | undefined = await ChannelSDK.getBuyerId()
  if (!buyerId) {
    return new TBHeaderBiddingData()
  }
  const sdkInfo: string | undefined = await ChannelSDK.getSDKInfo(params.placementId)
  const data: TBHeaderBiddingData = new TBHeaderBiddingData({
    'sdk_info': sdkInfo ?? '',
    'buyer_id': buyerId
  })
  return data
}
```

S2S 的竞价响应会通过 `parameter.hbResponse` 回传到 `loadAd`，需要渠道 SDK 支持「用服务端返回的竞价 token 加载广告」的能力。

> **限制**：S2S 需要 ToBid 服务端预先完成与该渠道的竞价协议对接，且当前实现**不会**向 S2S 渠道回传竞胜/竞败结果（`didReceiveBidResult` 不会被调用）。因此自定义广告网络请优先使用**客户端竞价（C2S）**；如确有 S2S 需求，请先联系 ToBid 商务/技术支持完成服务端对接。

## 15. 常见问题

| 现象 | 排查方向 |
|---|---|
| 错误码 `800040`（未找到渠道适配器） | ① 后台的模块名与 `oh-package.json5` 的 `name` 是否一致；② 6 个类名字段是否**逐个**填写（空值不会走默认兜底）；③ 宿主 `oh-package.json5` 是否声明依赖；④ 宿主 `build-profile.json5` 的 `arkOptions.runtimeOnly.packages` 是否声明；⑤ 类是否在模块 `Index.ets` 中导出；⑥ 混淆是否把类名改掉了 |
| 初始化一直不完成 | 配置适配器未调用 `initializeSuccessed` 或 `initializeFailed`；渠道 SDK init 回调未触发 |
| 一直处于 loading，无成功也无失败 | 适配器未回调 `onAdDidLoad` / `onAdDidLoadError`；或渠道回调抛异常被吞掉 |
| 有填充但无法展示（开屏/激励/插屏） | 未重写 `isAdReady()`（基类默认返回 `false`），聚合层判定为无可用广告 |
| 原转（原生转激励/插屏）未生效 | 后台 `native_adapter` 未配置或未实现 `NativeAdAdapter`；原转场景一律走原生适配器 |
| 原生/Banner 有填充但界面空白 | 模板渲染未调用 `onRenderSuccess` 或未回报 `width`/`height`；`viewCreator()` 返回 `undefined` 且 `data()` 也为空 |
| 曝光数据翻倍 | `onVisibleAreaChange` 返回 `true` 上报了曝光，同时渠道曝光回调中又上报了一次 |
| Banner 曝光异常偏高 | 渠道自带轮播/自动刷新未关闭 |
| 竞价不参与 / 出价为 0 | 未调用 `onAdRequstSuccess`；`ecpm` 未填或单位不是分；`bidType` 不是 `c2s` |
| 竞价胜出率异常低 | `onAdRequstSuccess` 调用时机太晚（应在最早能拿到价格时调用） |
| 回调重复触发 | 同一次 load 中成功/失败回调被调用多次；请在适配器内加一次性守卫 |
| 内存泄漏 / 页面无法释放 | 适配器持有 Bridge 或渠道 Listener 的强引用；请统一使用 `WeakRef` 并在 `destory()` 中清理 |

完整错误码见 [错误码](../../错误码/README.md)。

## 16. 参考示例工程

| 工程 | 说明 |
|---|---|
| `custom_gdt_adapter` | 接入真实渠道 SDK 的完整示例，含竞价参数采集、合规信息、视频回调 |
