# SDK 升级迁移指南（旧版 2.x → 新版 5.0.0）

> 适用对象：已接入 **重构前 ToBid HarmonyOS SDK（1.3.x / 2.0.x）** 的媒体，需要升级到 **5.0.0**。
>
> 本文所有「新版」结论均以 `@tobid/adsdk` 公开导出与 Demo `entry/` 为准。
>
> **5.0.0 是不兼容升级**：入口类、初始化签名、监听器属性名、加载方法名、素材取值方式、枚举命名均有变化，升级后代码**无法直接编译通过**，必须按本文逐项改造。

---

## 0. 迁移速查表（一页看完）

| 分类 | 旧版（2.x） | 新版（5.0.0） | 变更性质 |
|------|-------------|---------------|----------|
| 入口类 | `ToBidAd` | `ToBidAdSDK` | 重命名 |
| 初始化配置 | `new ToBidAdConfig({ appId, appKey })` | `new SDKConfigBuilder().appId(x).build()` | 重写；**不再需要 appKey** |
| 初始化调用 | `ToBidAd.initialized(context, windowStage, config)` | `ToBidAdSDK.init(context, config)` | **不再需要 windowStage** |
| 初始化状态 | `ToBidAd.initState()` | `ToBidAdSDK.getInitState()` | 重命名 |
| 状态枚举 | `InitState.failure` | `TBType.InitState.error` | 枚举成员重命名 |
| 渠道枚举 | `TBType.Channel` | `TBType.Adn` | 重命名（枚举值不变） |
| 加载方法 | `loadAdData()` | `loadAd()` | 重命名（全广告类型） |
| 加载监听属性 | `adLoadListener` | `loadListener` | 重命名（全广告类型） |
| 交互监听属性 | `adInteractionListener` | `interactionListener` | 重命名（全屏广告） |
| 视频回调 | 混在交互监听器里 | 独立 `videoListener` | 拆分 |
| Banner/原生加载回调 | `onAdLoadSuccessed` / `onAdLoadFailed` | `onAdDidLoad` / `onAdLoadError` | 重命名 |
| 原生素材取值 | `nativeAd.getAdTitle()` … | `nativeAd.data()?.getAdTitle()` … | 收敛到 `data()` |
| 点击注册容器 | `TBClickViewIdList` | 普通 `string[]` | 类已删除 |
| 点击注册签名 | `registerViewForInteraction(clickIds, creativeIds)` | `registerViewForInteraction(rootId, uiContext, clickIds, creativeIds)` | 新增 2 个必填参数 |
| 自定义流量分组 | `AppGroupFilter` / `PlacementGroupFilter` | `ToBidAdSDK.initCustomGroup()` / `initCustomGroupWithPlacementId()` | 类已删除 |
| 过滤器注册 | `adConfig.addFilter(filter)` | `ToBidAdSDK.addFilter(filter)` / `ad.addFilter(filter)` | 迁移到运行期 API |
| 过滤器 Key | `filterType.WaterfallFilterKey.xxx` | `TBType.FilterKey.xxx` | 命名空间变更 |
| 隐私控制器 | `TBCustomPrivacyController` | `ToBidCustomPrivacyController` | 重命名 |
| 程序化推荐 | `programmaticRecommend(TBType.ProgrammaticRecommend)` | `setProgrammaticRecommend(boolean)` | **参数类型变更**，枚举已删除 |
| 开屏底部品牌区 | `customBottomViewWrapBuilder(parameter, adInfo): tbnode.Data` | `onBottomBrandView(adInfo): TBNodeModel \| undefined` | 重写 |
| 自定义节点模型 | `tbnode.Data` | `TBNodeModel` + `TBWrappedBuilder` | 重命名 + 结构调整 |
| 自定义渠道基类 | `TBMediaNativeAd` / `TBMediaViewCreator` / `TBMediaComplianceInfo` | `TBMediationNativeAd` / `TBMediationViewCreator` / `TBMediationComplianceInfo` | 重命名 |
| 自定义渠道初始化模型 | `TBInitializedConfig` | `TBSDKInitConfig` | 重命名 + 字段名变化 |

---

## 1. 依赖与工程配置

### 1.1 依赖声明

包名 `@tobid/adsdk` 未变，仅升级版本：

```json5
{
  "dependencies": {
    "@tobid/adsdk": "5.1.4",
    "@sigmob/common": "^1.0.5"
  }
}
```

升级 HAR 后建议执行：

```bash
ohpm clean cache
ohpm install
```

### 1.2 `runtimeOnly` 配置保持不变（不要删）

旧版要求为动态 import 的 Adapter 声明 `runtimeOnly`，**新版依然必需**，机制未变：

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

漏配的表现是加载阶段固定返回 `800040`。详见 [第三方广告网络配置说明](../第三方广告网络配置说明/README.md)。

### 1.3 Adapter 包名核对

| 渠道 | 包名 | 备注                                                            |
|------|------|---------------------------------------------------------------|
| 华为 | `@tobid/huawei_adapter` | 依赖系统 AdsKit                                                   |
| 穿山甲 | `@tobid/csj_adapter` | —                                                             |
| 优量汇 | `@tobid/gdt_adapter` | —                                                             |
| 快手 | `@tobid/kuaishou_adapter` | HAR 文件名为 `tobid_ks_adapter-5.1.4.har`，包名仍是 `kuaishou_adapter` |
| GroMore | `@tobid/gromore_adapter` | 与穿山甲共用渠道 SDK，版本须一致                                            |
| Sigmob | — | 新版**未提供可用实现**，若旧工程引入过请移除                                      |

### 1.4 权限

旧版 5 项权限在新版仍然有效，新增 3 项建议声明：`ohos.permission.ACCELEROMETER`、`ohos.permission.VIBRATE`、`ohos.permission.STORE_PERSISTENT_DATA`。详见 [权限与合规说明](../权限与合规说明/README.md)。

---

## 2. 初始化改造

### 2.1 之前

```typescript
import { ToBidAd, ToBidAdConfig } from '@tobid/adsdk';

onWindowStageCreate(windowStage: window.WindowStage): void {
  const adConfig: ToBidAdConfig = new ToBidAdConfig({
    appId: 'your appId',
    appKey: 'your appKey'
  });
  ToBidAd.initialized(this.context, windowStage, adConfig).then(() => {}).catch((e: BusinessError) => {});
}

const state = ToBidAd.initState();
```

### 2.2 之后

```typescript
import { ToBidAdSDK, SDKConfigBuilder, TBType } from '@tobid/adsdk';

onWindowStageCreate(windowStage: window.WindowStage): void {
  windowStage.loadContent('pages/Index', async (err) => {
    if (err.code) {
      return;
    }
    const config = new SDKConfigBuilder()
      .appId('your appId')
      .debug(false)              // 上线关闭
      .build();
    try {
      await ToBidAdSDK.init(this.context, config);
    } catch (e) {
      console.error(`init failed: ${JSON.stringify(e)}`);
    }
  });
}

const state = ToBidAdSDK.getInitState();   // TBType.InitState: none / initializing / complete / error
```

### 2.3 改造要点

1. **`appKey` 已废弃**：`SDKConfigBuilder` 只有 `appId`，聚合侧密钥不再由客户端传入。
2. **`windowStage` 不再作为 init 参数**：`init(context, config)` 只要 `UIAbilityContext`。
3. `InitState.failure` → `TBType.InitState.error`，状态判断代码需同步改。
4. 旧版 `adConfig.addFilter(...)`（分组 / 过滤）**不能再挂在配置对象上**，改为初始化后调用 `ToBidAdSDK` 静态方法，见第 3、4 节。
5. `SDKConfigBuilder` 新增可选能力：`debug()`、`customController()`、`adNetworkListener()`、`preInitConfigures()`。

### 2.4 前置初始化

旧版 `adConfig.setSDKConfigures(configures)` → 新版 `SDKConfigBuilder.preInitConfigures(configures)`；`TBSDKConfigure` 字段（`adnId` / `appId` / `appKey`）未变，但 `adnId` 取值改用 `TBType.Adn.*`。

---

## 3. 自定义流量分组改造（类已删除）

`AppGroupFilter` 与 `PlacementGroupFilter` 在新版中**已不存在**，链式 `equalTo` 写法整体废弃，改为直接传 `Record<string, string>`。

### 之前

```typescript
const appGroup = new AppGroupFilter();
appGroup.equalTo('user_source', 'huawei').equalTo('channel', 'toutiao');
adConfig.addFilter(appGroup);

const placementGroup = new PlacementGroupFilter('your placementId');
placementGroup.equalTo('scene', 'home');
adConfig.addFilter(placementGroup);
```

### 之后

```typescript
import { ToBidAdSDK, TBRewardVideoAd } from '@tobid/adsdk';

// 应用级（原 AppGroupFilter）
ToBidAdSDK.initCustomGroup({ user_source: 'huawei', channel: 'toutiao' });

// 广告位级（原 PlacementGroupFilter）
ToBidAdSDK.initCustomGroupWithPlacementId({ scene: 'home' }, 'your placementId');

// 新能力：实例级，仅影响该广告对象本次加载
const ad = new TBRewardVideoAd({ placementId: 'your placementId' });
ad.setCustomGroup({ vip: 'true' });
```

### 语义差异（必须注意）

1. 旧版两个 Filter 都会汇入请求的 `ext_options`；新版**分成两条链路**：应用级写 `ext_options`，广告位级/实例级写 `slot_group`。若后台分组规则原先按 `ext_options` 匹配广告位级参数，需要在后台一并调整。
2. 新版两个 API 均为**覆盖语义**（每次调用先清空再写入），不再累积。
3. 不再强制"必须在初始化之前调用"，但仍建议在首次 `loadAd` 之前设置好。

完整规则见 [自定义流量分组](../高级设置/自定义流量分组/README.md)。

---

## 4. 广告过滤改造

`WaterfallFilter` 类名与链式操作符（`equalTo` / `in` / `greaterThan` / `lessThan` / `greaterThanOrEqualTo` / `lessThanOrEqualTo` / `or` / `and`）**保持不变**，变化在注册方式与 Key 命名空间。

### 之前

```typescript
const filter = new WaterfallFilter('123456');
filter
  .equalTo(filterType.WaterfallFilterKey.channelId, TBType.Channel.csj)
  .greaterThan(filterType.WaterfallFilterKey.ecpm, 100)
  .lessThan(filterType.WaterfallFilterKey.ecpm, 200);
adConfig.addFilter(filter);
```

### 之后

```typescript
import { ToBidAdSDK, WaterfallFilter, TBType } from '@tobid/adsdk';

const filter = new WaterfallFilter('123456')
  .equalTo(TBType.FilterKey.channelId, TBType.Adn.csj)
  .greaterThan(TBType.FilterKey.ecpm, 100)
  .lessThan(TBType.FilterKey.ecpm, 200);

ToBidAdSDK.addFilter(filter);                              // 全局，进程内长期有效
// 或者：ad.addFilter(filter)                               // 仅该广告对象本次加载

ToBidAdSDK.removeFilterWithPlacementId('123456');          // 新增：按广告位移除
ToBidAdSDK.removeFilter();                                 // 新增：清空全部
```

要点：

1. `filterType.WaterfallFilterKey` → `TBType.FilterKey`；`TBType.Channel` → `TBType.Adn`。
2. 过滤器语义未变，仍是**命中即剔除**（`equalTo(channelId, csj)` 表示屏蔽穿山甲）。
3. 新增运行期移除能力，以及实例级过滤器（`ad.addFilter` / `ad.removeFilter`）。
4. 全局过滤器与实例级过滤器是**叠加**关系，不是覆盖。

完整规则见 [广告过滤](../高级设置/广告过滤/README.md)。

---

## 5. 隐私设置改造

| 旧版 | 新版 | 说明 |
|------|------|------|
| `ToBidAd.personalizedAdvertising(state)` | `ToBidAdSDK.setPersonalizedAdvertising(state)` | 枚举 `TBType.PersonalizedAdvertising` 未变 |
| `ToBidAd.getPersonalizedAdvertising()` | `ToBidAdSDK.getPersonalizedAdvertisingState()` | 重命名 |
| `ToBidAd.ageState(state)` | `ToBidAdSDK.setAdult(state)` | 枚举 `TBType.Age` 未变 |
| — | `ToBidAdSDK.getAdultState()` | 新增查询 |
| `ToBidAd.userAge(age)` | `ToBidAdSDK.setUserAge(age)` | 重命名 |
| `ToBidAd.programmaticRecommend(TBType.ProgrammaticRecommend)` | `ToBidAdSDK.setProgrammaticRecommend(boolean)` | **枚举 `ProgrammaticRecommend` 已删除**，改传 `true/false` |
| `ToBidAd.getProgrammaticRecommend(): TBType.ProgrammaticRecommend` | `ToBidAdSDK.getProgrammaticRecommend(): boolean` | 返回类型变更 |
| `ToBidAd.openPrivacyView()` | `ToBidAdSDK.openPrivacyView()` | 仅入口类改名 |
| `abstract class TBCustomPrivacyController` | `abstract class ToBidCustomPrivacyController` | 类重命名 |
| `adConfig` 中设置控制器 | `SDKConfigBuilder.customController(...)` | 注入方式变更 |

隐私控制器的方法集（`isCanUseLocation` / `getLocation` / `isCanUseAppTrackingConsent` / `getDevOaid` / `isCanUseWifiState` / `getMacAddress`）语义保持一致，但注意：

- `getDevOaid()` 旧版为 `async` 返回 `Promise<string>`，新版为**同步** `string | undefined`；
- `getLocation()` 新版返回 `TBType.Location | undefined`。

```typescript
import { ToBidCustomPrivacyController, TBType } from '@tobid/adsdk';

class MyPrivacy extends ToBidCustomPrivacyController {
  isCanUseAppTrackingConsent(): boolean {
    return true;
  }

  getDevOaid(): string | undefined {
    return undefined;
  }
}

const config = new SDKConfigBuilder().appId('x').customController(new MyPrivacy()).build();
```

详见 [隐私设置](../高级设置/隐私设置/README.md)。

---

## 6. 全屏广告改造（激励视频 / 插屏 / 开屏）

### 6.1 通用改名

```typescript
// 之前
rewardVideoAd.adLoadListener = this;
rewardVideoAd.adInteractionListener = this;
rewardVideoAd.loadAdData();

// 之后
rewardVideoAd.loadListener = { /* ... */ };
rewardVideoAd.interactionListener = { /* ... */ };
rewardVideoAd.videoListener = { /* ... */ };   // 视频回调独立出来
rewardVideoAd.loadAd();
```

`ready()`、`showAd(options?)`、`destroy()`、`getCacheAdInfoList()` 名称与语义未变。

### 6.2 加载监听器 `TBAdLoadListener`

| 旧版 | 新版 |
|------|------|
| `onAdDidLoad()` | `onAdDidLoad()`（不变） |
| `onAdLoadError(error)` | `onAdLoadError(error)`（不变） |
| — | `onAdDidAutoLoadSuccess?()` 新增（可选，平台开启预加载时自动加载下一条） |
| — | `onAdDidAutoLoadError?(error)` 新增（可选） |

### 6.3 激励视频交互监听器

| 旧版 `TBRewardAdInteractionListener` | 新版 | 迁移动作 |
|--------------------------------------|------|----------|
| `onAdShow` / `onAdShowError` / `onAdClick` / `onSkipped` / `onAdClose` / `onRewardArrived` | 保持不变 | 无需改动 |
| `onVideoComplete(adInfo)` | **移除** → `videoListener.onVideoAdComplete(adInfo)` | 逻辑迁到 `videoListener` |
| `onVideoError(error, adInfo)` | **移除** → `videoListener.onVideoPlayError(adInfo, error)` | 迁移并**注意参数顺序反转** |
| — | `onAdWillClose(adInfo)` 新增 | 关闭动画开始前时机 |

```typescript
rewardVideoAd.videoListener = {
  onVideoPlayStart: (_info) => {},
  onVideoAdComplete: (_info) => {},                      // 原 onVideoComplete
  onVideoPlayError: (_info, _error) => {},               // 原 onVideoError（参数顺序变了）
  onProgressUpdate: (_info, _current, _duration) => {}   // 新增
};
```

### 6.4 插屏

改名规则同上；`TBInterstitialAdInteractionListener` 为 `onAdShow` / `onAdShowError` / `onAdClick` / `onSkipped` / `onAdClose`，**不含** `onRewardArrived` / `onAdWillClose`。

### 6.5 开屏

| 旧版 | 新版 | 说明 |
|------|------|------|
| `onCounterZero(adInfo)` | `onAdCounterZero(adInfo)` | 重命名 |
| `customBottomViewWrapBuilder(parameter: TBParameter, adInfo): tbnode.Data \| undefined` | `onBottomBrandView(adInfo): TBNodeModel \| undefined` | **签名重写**：去掉 `TBParameter` 参数，返回类型换为 `TBNodeModel` |
| — | `getBottomBrandViewHeight?(adInfo): number \| undefined` | 新增：指定品牌区高度（vp） |
| `loadAdData()` + 自行 `showAd()` | `loadAd()` / `loadAdAndShow(options?)` | 新增"加载成功即展示"模式 |

底部品牌区返回值结构变化（旧 `tbnode.Data` 三字段平铺 → 新 `TBNodeModel` 内层包 `TBWrappedBuilder`）：

```typescript
// 之前：{ wrap, args, controller }
// 之后：
onBottomBrandView(_adInfo: TBAdInfo): TBNodeModel | undefined {
  const wrapped: TBWrappedBuilder = {
    wrap: wrapBuilder(myGlobalBuilder),
    args: { key: 'value' } as Record<string, Optional<Object>>
  };
  return { wrap: wrapped };
}
```

`controller`（`NodeController`）方式仍可用，与 `wrap` 二选一。可配合 `SplashBottomViewHelper` 使用，详见 [开屏广告](../广告类型/开屏广告/README.md)。

---

## 7. Banner 改造

### 7.1 加载

```typescript
// 之前
const loader = new TBBannerAdLoader(request);
loader.adLoadListener = this;      // onAdLoadSuccessed / onAdLoadFailed
loader.loadAdData();

// 之后
const loader = new TBBannerAdLoader(request);
loader.loadListener = {
  onAdDidLoad: (ads) => { /* 原 onAdLoadSuccessed */ },
  onAdLoadError: (e) => { /* 原 onAdLoadFailed */ },
  onAdAutoRefreshSuccessed: (ads) => { /* 新增：自动刷新成功，需更新组件 param */ },
  onAdAutoRefreshFailed: (e) => { /* 新增 */ }
};
loader.loadAd();
```

**自动刷新是新版必须处理的一条链路**：刷新成功后 SDK 不会自己替换视图，媒体需要在 `onAdAutoRefreshSuccessed` 中把新的 `TBBannerAd` 赋给组件的 `bannerAd` 参数，否则界面停在旧广告上。刷新间隔、可见性补偿规则见 [横幅广告](../广告类型/横幅广告/README.md)。

### 7.2 组件

| 旧版 | 新版 |
|------|------|
| `TBBannerAdComponent({ bannerAd, builder })` | `TBBannerAdComponent({ bannerAd, enableAnimation?, animationDuration? })` |

- **`builder` 参数已移除**：Banner 不再支持媒体传入自渲染子视图，渲染统一由 SDK 内部完成（模板渠道走渠道视图，原转 Banner 走内部节点）。
- 原先靠 `builder` + `registerViewForInteraction` 自绘 Banner 的代码需要删除；若确实需要自定义 Banner 样式，改用**原转自定义模板**（`bannerAd.customTemplateListener`），见 [原转自定义模板](../高级设置/原转自定义模板/README.md)。
- 新增刷新过渡动画开关 `enableAnimation`（默认 `true`）与 `animationDuration`（默认 400ms）。

### 7.3 监听器

`TBBannerAdInteractListener`（`onRenderSuccess` / `onRenderFail` / `onAdShow` / `onAdClick` / `onAdClose`）保持不变，仍挂在 `TBBannerAd.interactListener` 上。

---

## 8. 原生广告改造（改动最大）

### 8.1 加载与回调

```typescript
// 之前
loader.adLoadListener = this;   // onAdLoadSuccessed(ads) / onAdLoadFailed(error)
loader.loadAdData();

// 之后
loader.loadListener = {
  onAdDidLoad: (ads) => {},
  onAdLoadError: (e) => {},
  onAdDidAutoLoadSuccess: (ads) => {},
  onAdDidAutoLoadError: (e) => {}
};
loader.loadAd();
```

### 8.2 素材取值全部改走 `data()`

旧版素材 getter 直接挂在 `TBNativeAd` 上，新版收敛到 `data(): Optional<TBMaterialData>`：

```typescript
// 之前
const title = nativeAd.getAdTitle();
const images = nativeAd.getImageList();
const cta = nativeAd.getActionDescription();

// 之后
const material = nativeAd.data();
const title = material?.getAdTitle();
const images = material?.getImageList() ?? [];
const cta = material?.getActionDescription();
```

- 方法名本身未变（`getAdTitle` / `getAdDescription` / `getAdSource` / `getAdLogo` / `getImageList` / `getAppIconUrl` / `getVideoUrl` / `getMaterialType` / `getInteractionType` / `getActionDescription` …），只是**多了一层 `data()`**。
- 返回类型普遍变为 `Optional<T>`，**必须判空**；模板渲染广告的 `data()` 相关字段为空是正常的。
- `getRenderType()` 仍在广告对象上（`nativeAd.getRenderType()`）。
- 合规信息：`nativeAd.getComplianceInfo()` 返回 `Optional<TBMediationComplianceInfo>`（旧版类型名为 `TBComplianceInfo`）。
- 新增 `getAdLogoNode(): Optional<NodeController>`：部分渠道只提供官方 logo 组件而不提供 URL，渲染时应优先使用它。

### 8.3 点击注册重写（最容易踩坑）

```typescript
// 之前：SDK 提供的容器类 + 2 参数
readonly clickViewIds: TBClickViewIdList<string> = new TBClickViewIdList();
Image(icon).id(this.clickViewIds.addAdId(util.generateRandomUUID()))
// ...
.onAppear(() => {
  nativeAd.registerViewForInteraction(this.clickViewIds, this.creativeViewIds);
})

// 之后：普通 string[] + 4 参数（全部必填）
private rootId: string = `native_root_${this.index}`;
private clickIds: string[] = [`native_title_${this.index}`, `native_desc_${this.index}`];

Column() {
  // ... 子组件用上面数组里的 id
}
.id(this.rootId)                      // rootId 设在「开发者自己内容的根容器」上
.onAppear(() => {
  this.nativeAd.registerViewForInteraction(
    this.rootId,
    this.getUIContext(),
    this.clickIds,
    []                                // 无创意点击区就传空数组，不能省略
  );
})
```

迁移要点：

1. **`TBClickViewIdList` 类已删除**，改用普通 `string[]`；原先 `addAdId(uuid)` 的"边生成边收集"写法需要改成**先定义稳定的 id 字符串**再引用。
2. `registerViewForInteraction` 新增 `rootAdComponentId` 与 `uiContext` 两个**必填**参数，`creativeViewIds` 也是必填（无创意区传 `[]`）。
3. `rootAdComponentId` 要设在**开发者自己 Builder 内容的根容器**上，不要设在 `TBNativeAdComponent` 上（组件内部已有自己的 id）。
4. 组件 id 仍要求**全局唯一**，列表场景需带上行索引等区分。
5. 可点击区域**不要用 `Button`**：`Button` 自带 Click 手势，会导致渠道手势判定被拒。
6. 2.0.0 版本引入的 `TBNativeAdComponent.onComponentAppear` 参数**已移除**：新版改由 `registerViewForInteraction` 内部做挂载校验（未挂载则不注册），并提供 `applyRegisterViewForInteraction(uiContext, rootId?)` 用于在容器 `onAppear` 时重试。旧代码里为绕过穿山甲 650+ 计费问题而写的 `onComponentAppear` 逻辑，直接改成在自己根容器的 `.onAppear` 中调用即可。

### 8.4 组件与视频组件

`TBNativeAdComponent({ nativeAd, builder })` 与 `TBNativeMediaComponent({ nativeAd })` 用法保持一致；模板渲染仍是不传 `builder`。

详见 [原生广告](../广告类型/原生广告/README.md)。

---

## 9. 自定义广告网络（Adapter）改造

仅当你实现过**自定义渠道 Adapter** 时需要关注。协议类名（`TBCustomConfigAdapter` / `TBCustomSplashAdAdapter` / `TBCustomRewardVideoAdAdapter` / `TBCustomInterstitialAdAdapter` / `TBCustomNativeAdAdapter` / `TBCustomBannerAdAdapter` 及各自 `*Bridge`）**未变**，变化集中在模型类：

| 旧版 | 新版 |
|------|------|
| `TBMediaNativeAd` | `TBMediationNativeAd` |
| `TBMediaViewCreator` | `TBMediationViewCreator` |
| `TBMediaComplianceInfo` | `TBMediationComplianceInfo` |
| `TBInitializedConfig` | `TBSDKInitConfig` |
| `tbnode.Data` / `tbnode.Params` | `TBNodeModel` / `TBWrappedBuilder` |

`TBSDKInitConfig` 字段变化：

| 旧字段 | 新字段 |
|--------|--------|
| `appId` | `appID` |
| `adnId` | `channelId` |
| `isCustom` | `custom` |
| — | `appName?` / `publisherId?` / `privacyController?` 新增 |

其他要点：

- 原生 Adapter 需实现 `data(): Optional<TBMaterialData>` 与 `viewCreator(): Optional<TBMediationViewCreator>`，素材不再逐个 getter 平铺在广告对象上。
- `registerViewForInteraction` 在 `TBMediationNativeAd` 上同样是 4 参数签名。
- 注册方式变化：**不再需要宿主 import 自定义 Adapter**，SDK 依据后台策略下发的模块名与类名动态 import + 反射实例化；后台需正确填写模块名与各 Adapter 类名，且模块名要进 `runtimeOnly`。

详见 [自定义广告网络](../高级设置/自定义广告网络/README.md)。

---

## 10. 新版新增能力（旧版没有，可选接入）

| 能力 | API / 文档 |
|------|-----------|
| 预置分组（首启本地策略，减少首刷等待） | `ToBidAdSDK.setPresetPlacementConfigPath(path)`，见 [预置分组](../高级设置/预置分组/README.md) |
| 三方收益回传 | 见 [三方收益回传](../高级设置/三方收益回传/README.md)（注意 eCPM 为**千次**价、单位分，单次曝光收益需 `/100000`） |
| 原转自定义模板 | `customTemplateListener`，见 [原转自定义模板](../高级设置/原转自定义模板/README.md) |
| 场景曝光上报 | `ToBidAdSDK.sceneExpose(sceneId, sceneName)` |
| 用户标识 | `ToBidAdSDK.setUserId(value)` / `ToBidAdSDK.getUid()` |
| 渠道初始化监听 | `SDKConfigBuilder.adNetworkListener(AdNetworkInitListener)` |
| 实例级过滤器 / 分组 | `ad.addFilter()` / `ad.removeFilter()` / `ad.setCustomGroup()` |
| 双缓冲自动预加载 | `onAdDidAutoLoadSuccess` / `onAdDidAutoLoadError` |
| 统一错误码 | 见 [错误码](../错误码/README.md)（800010~800170） |

---

## 11. 迁移检查清单

编译期（改完即可编过）：

- [ ] `ToBidAd` 全量替换为 `ToBidAdSDK`
- [ ] `ToBidAdConfig` 替换为 `SDKConfigBuilder`，移除 `appKey`
- [ ] `initialized(context, windowStage, config)` → `init(context, config)`
- [ ] `initState()` → `getInitState()`；`InitState.failure` → `InitState.error`
- [ ] `TBType.Channel` → `TBType.Adn`
- [ ] `loadAdData()` → `loadAd()`（全部广告类型）
- [ ] `adLoadListener` → `loadListener`；`adInteractionListener` → `interactionListener`
- [ ] Banner/原生 `onAdLoadSuccessed` / `onAdLoadFailed` → `onAdDidLoad` / `onAdLoadError`
- [ ] 激励 `onVideoComplete` / `onVideoError` 迁到 `videoListener`（注意参数顺序）
- [ ] 开屏 `onCounterZero` → `onAdCounterZero`；`customBottomViewWrapBuilder` → `onBottomBrandView`
- [ ] `AppGroupFilter` / `PlacementGroupFilter` → `initCustomGroup` / `initCustomGroupWithPlacementId`
- [ ] `filterType.WaterfallFilterKey` → `TBType.FilterKey`；`adConfig.addFilter` → `ToBidAdSDK.addFilter`
- [ ] `TBCustomPrivacyController` → `ToBidCustomPrivacyController`，改用 `customController()` 注入
- [ ] `programmaticRecommend(枚举)` → `setProgrammaticRecommend(boolean)`
- [ ] 原生素材取值加一层 `data()?.`
- [ ] `TBClickViewIdList` 改 `string[]`，`registerViewForInteraction` 补齐 4 参数
- [ ] 删除 `TBNativeAdComponent` 的 `onComponentAppear`、`TBBannerAdComponent` 的 `builder`
- [ ] `tbnode.Data` → `TBNodeModel`

工程配置：

- [ ] 确认快手包名为 `@tobid/kuaishou_adapter`（`dependencies` 与 `runtimeOnly` 都要一致）
- [ ] 移除 Sigmob 适配器依赖
- [ ] `runtimeOnly.packages` 与 `dependencies` 逐项对齐
- [ ] 删除旧的 `import '@tobid/xxx_adapter'` 注册语句（无害但无必要）

运行期验证：

- [ ] 各广告位可正常加载展示，无 `800040`
- [ ] 原生自渲染能收到 `onAdShow` 与点击回调（说明注册生效）
- [ ] Banner 自动刷新后界面确实换了新广告
- [ ] 激励视频 `onRewardArrived` 正常发奖
- [ ] 后台分组规则命中情况符合预期（注意应用级/广告位级字段口径变化）

---

## 12. 常见迁移故障对照

| 症状 | 可能原因 |
|------|----------|
| 加载固定返回 `800040` | Adapter 依赖未引入 / `runtimeOnly` 漏配 / 包名仍写旧的 `kuaishou_adapter` |
| 初始化直接 reject | `appId` 为空；或上一次 init 已进入 `error` 状态（新版 `error` 态不会自动重试） |
| 原生有填充但无曝光、无点击回调 | `registerViewForInteraction` 仍是旧 2 参数写法；或 `rootId` 设在了 `TBNativeAdComponent` 上；或 CTA 用了 `Button` |
| 原生素材全为空 | 仍在用 `nativeAd.getAdTitle()` 等旧 getter（已不存在），需改 `data()?.getAdTitle()` |
| Banner 显示一次后不再变化 | 未实现 `onAdAutoRefreshSuccessed`，或未把新广告赋给组件 `bannerAd` 参数 |
| Banner 自渲染布局丢失 | `TBBannerAdComponent.builder` 已移除，需改用原转自定义模板 |
| 分组规则不生效 | 应用级写 `ext_options`、广告位级写 `slot_group`，后台匹配字段未同步调整 |
| 过滤器把所有广告都滤掉了 | 过滤语义是**命中即剔除**，条件写成了"只要某渠道" |
| 程序化推荐开关编译报错 | `TBType.ProgrammaticRecommend` 枚举已删除，改传 `boolean` |
