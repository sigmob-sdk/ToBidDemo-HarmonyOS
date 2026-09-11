# 集成常见问题

## Q1. 报 800010，提示未初始化？

1. 是否 `await ToBidAdSDK.init(context, config)` 且成功？  
2. `context` 是否为 `UIAbilityContext`？  
3. 是否在 init 完成前就 `loadAd`？

## Q2. 报 800040，找不到适配器？

1. `oh-package.json5` 是否添加对应 `@tobid/*_adapter`？  
2. `build-profile.json5` 的 `runtimeOnly.packages` 是否与依赖包名完全一致？  
3. 后台瀑布流渠道与本地引入是否一致？

## Q3. 初始化成功但一直无填充（800110 / 800090）？

1. 检查 ToBid 后台广告位、瀑布流、应用状态。  
2. 检查过滤规则是否过滤光。  
3. 检查渠道 AppId 与包名/签名是否匹配渠道后台。  
4. Debug 日志中查看各渠道错误。

## Q4. Banner 自动刷新了但 UI 没变？

`onAdAutoRefreshSuccessed` 后必须把新的 `TBBannerAd` 赋给 `TBBannerAdComponent` 的 `bannerAd` 参数。SDK 不会自动改宿主 `@Local` 状态。

## Q5. 原生自渲染点击无跳转 / 无曝光？

1. 是否使用 `TBNativeAdComponent` 包裹？  
2. 是否在 `onAppear` 后调用 `registerViewForInteraction`？  
3. 传入的组件 `id` 是否与 Builder 内一致？

## Q6. 激励视频看完没发奖？

1. 是否实现 `onRewardArrived`？  
2. 用户是否触发了 `onSkipped`？  
3. S2S 校验是否配置正确（`options` 透传）？  
4. 检查 `reward.isRewardValid`。

## Q7. 开屏卡住进不了首页？

务必加超时兜底；在 `onAdLoadError` / `onAdShowError` / `onSkipped` / `onAdClose` 统一进首页并 `destroy()`。

## Q8. eCPM 什么时候读？

以**展示回调** `onAdShow(adInfo)` 中的 `adInfo.eCPM` 为准（单位：分）。不要在 load 成功瞬间当作最终展示收益。

## Q9. 如何打开详细日志？

`SDKConfigBuilder.debug(true)`。上线关闭。

## Q10. 自定义模板关闭后广告窗还在？

自定义模板内关闭/跳过必须调用 `TBCustomTemplateBridge.onAdDidClosed` / `onAdDidSkiped`。

## Q11. Demo 里初始化在哪里？

见 `entry/src/main/ets/entryability/EntryAbility.ets` → `SDK.getShared().start(this.context)`，以及 `entry/src/main/ets/ads/initialized/`。
