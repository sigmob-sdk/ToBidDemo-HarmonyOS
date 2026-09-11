# 开屏广告（TBSplashAd）



## 1. 接口说明

| 成员 | 说明 |
|------|------|
| `constructor(request)` | 创建；可用 `adWidth`/`adHeight` 传期望尺寸 |
| `loadAd()` | 加载 |
| `loadAdAndShow(options?)` | 加载成功后自动展示 |
| `loadWaterfall()` | 仅拉策略、不分发（对齐 iOS） |
| `showAd(options?)` | 展示 |
| `ready()` / `destroy()` | 就绪判断 / 销毁 |

## 2. 回调监听

### TBSplashAdInteractionListener

| 方法 | 说明 |
|------|------|
| `onAdShow(adInfo)` | 展示 |
| `onAdShowError(error)` | 展示失败 |
| `onAdClick(adInfo)` | 点击 |
| `onSkipped(adInfo)` | 跳过 |
| `onAdClose(adInfo)` | 关闭 |
| `onAdCounterZero(adInfo)` | 倒计时归零（随后通常会 close） |
| `onBottomBrandView(adInfo): TBNodeModel \| undefined` | 底部品牌区自定义节点；`undefined` 用默认 |
| `getBottomBrandViewHeight?(adInfo): number \| undefined` | 底部品牌区高度（vp） |

加载回调：`TBAdLoadListener`。

## 3. 模式一：加载后自动展示

```typescript
import { TBSplashAd, TBAdLoadListener, TBSplashAdInteractionListener, ToBidAdSDK } from '@tobid/adsdk';

const splashAd = new TBSplashAd({ placementId: 'your_splash_placement_id' });

splashAd.loadListener = {
  onAdDidLoad: () => {},
  onAdLoadError: (e) => {
    console.error(e.message);
    // 进入首页
  }
};

splashAd.interactionListener = {
  onAdShow: (_i) => {},
  onAdShowError: (_e) => { /* 进首页 */ },
  onAdClick: (_i) => {},
  onSkipped: (_i) => { /* 进首页 */ },
  onAdClose: (_i) => { /* 进首页 */ },
  onAdCounterZero: (_i) => {},
  onBottomBrandView: (_i) => undefined
};

splashAd.loadAdAndShow();
```

## 4. 模式二：预加载后手动展示

```typescript
splashAd.loadAd();
// onAdDidLoad 后：
if (splashAd.ready()) {
  splashAd.showAd();
}
```

## 5. 底部品牌区

- 通过 `onBottomBrandView` 返回 `TBNodeModel` 可自定义底部区域。
- `getBottomBrandViewHeight` 用于扣减广告区域高度；产品侧通常要求广告可视区域不低于屏高约 75%（与 iOS 文档口径一致，具体以后台/合规要求为准）。
- 也可参考导出工具类 `SplashBottomViewHelper`。

## 6. 超时兜底（推荐）

```typescript
const timer = setTimeout(() => {
  // 超时进首页，并 destroy
}, 3000);

splashAd.loadListener = {
  onAdDidLoad: () => {
    clearTimeout(timer);
    splashAd.showAd();
  },
  onAdLoadError: () => {
    clearTimeout(timer);
    // 进首页
  }
};
splashAd.loadAd();
```

## 7. 注意事项

1. 务必先完成 `ToBidAdSDK.init`。
2. 关闭/跳过/失败后及时 `destroy()`，避免泄漏。
3. 原转开屏自定义模板见高级设置文档。
