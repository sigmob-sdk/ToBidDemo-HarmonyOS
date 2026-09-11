# 插屏广告（TBInterstitialAd）



## 1. 接口说明

| 成员 | 说明 |
|------|------|
| `constructor(request)` | 创建 |
| `loadListener` / `interactionListener` / `videoListener` | 回调 |
| `loadAd()` / `showAd(options?)` / `ready()` / `destroy()` | 主流程 |
| `customTemplateListener` | 原转插屏自定义模板 |

## 2. 回调监听

### TBInterstitialAdInteractionListener

| 方法 | 说明 |
|------|------|
| `onAdShow(adInfo)` | 展示 |
| `onAdShowError(error)` | 展示失败 |
| `onAdClick(adInfo)` | 点击 |
| `onSkipped(adInfo)` | 跳过 |
| `onAdClose(adInfo)` | 关闭 |

> 插屏**没有** `onRewardArrived` / `onAdWillClose`（激励视频专有）。

加载回调复用 `TBAdLoadListener`（含可选自动预加载回调）。

## 3. 调用示例

```typescript
import {
  TBInterstitialAd, TBAdLoadListener, TBInterstitialAdInteractionListener, TBType, ToBidAdSDK
} from '@tobid/adsdk';

const interstitialAd = new TBInterstitialAd({ placementId: 'your_interstitial_placement_id' });

interstitialAd.loadListener = {
  onAdDidLoad: () => {},
  onAdLoadError: (e) => console.error(e.message),
  onAdDidAutoLoadSuccess: () => {},
  onAdDidAutoLoadError: (e) => console.warn(e.message)
};

interstitialAd.interactionListener = {
  onAdShow: (info) => console.info(info.networkName),
  onAdShowError: (e) => console.error(e.message),
  onAdClick: (_i) => {},
  onSkipped: (_i) => {},
  onAdClose: (_i) => {
    if (!interstitialAd.ready()) {
      interstitialAd.loadAd();
    }
  }
};

interstitialAd.loadAd();
// ...
if (interstitialAd.ready()) {
  interstitialAd.showAd({ sceneId: 'level_end' });
}
```

## 4. Scene

同激励视频，通过 `showAd` 的 `AdDisplayOptions` 传入。

## 5. 注意事项

1. 适合关卡结束、页面切换等自然节点。
2. 支持双缓冲自动预加载（平台开启时）。
3. 原转插屏自定义模板见 [原转自定义模板](../../高级设置/原转自定义模板/README.md)。
