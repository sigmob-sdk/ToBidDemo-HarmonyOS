# 横幅广告（TBBannerAdLoader / TBBannerAdComponent）



## 1. 接口说明

### TBBannerAdLoader

| 成员 | 说明 |
|------|------|
| `constructor(request)` | `adWidth`/`adHeight` 建议与平台一致（vp） |
| `loadListener: TBBannerAdLoaderListener` | 加载与自动刷新 |
| `loadAd()` / `ready()` / `destroy()` | 主流程 |
| `adInfo` / `getCacheAdInfoList()` | 信息查询 |

### TBBannerAdLoaderListener

| 方法 | 说明 |
|------|------|
| `onAdDidLoad(ads: TBBannerAd[])` | 首次加载成功 |
| `onAdLoadError(error)` | 加载失败 |
| `onAdAutoRefreshSuccessed(ads: TBBannerAd[])` | 自动刷新成功 |
| `onAdAutoRefreshFailed(error)` | 自动刷新失败 |

### TBBannerAdInteractListener（挂在 `TBBannerAd.interactListener`）

| 方法 | 说明 |
|------|------|
| `onRenderSuccess(adInfo, width, height)` | 渲染成功 |
| `onRenderFail(adInfo, error)` | 渲染失败 |
| `onAdShow(adInfo)` | 曝光 |
| `onAdClick(adInfo)` | 点击 |
| `onAdClose(adInfo)` | 关闭 |

### TBBannerAdComponent

| 参数 | 说明 |
|------|------|
| `@Param bannerAd: TBBannerAd` | 当前广告（变化时触发刷新 UI） |
| `@Param enableAnimation?: boolean` | 是否启用刷新过渡动画（默认 true） |
| `@Param animationDuration?: number` | 动画时长 ms（默认 400） |

## 2. 调用示例

```typescript
import {
  TBBannerAdLoader, TBBannerAd, TBBannerAdLoaderListener,
  TBBannerAdInteractListener, TBBannerAdComponent
} from '@tobid/adsdk';

@Local currentBannerAd?: TBBannerAd;
private loader = new TBBannerAdLoader({
  placementId: 'your_banner_placement_id',
  adWidth: 320,
  adHeight: 50
});

aboutToAppear() {
  this.loader.loadListener = {
    onAdDidLoad: (ads) => {
      if (ads.length > 0) {
        this.bind(ads[0]);
        this.currentBannerAd = ads[0];
      }
    },
    onAdLoadError: (e) => console.error(e.message),
    onAdAutoRefreshSuccessed: (ads) => {
      if (ads.length > 0) {
        this.bind(ads[0]);
        this.currentBannerAd = ads[0]; // 更新组件 param，触发刷新
      }
    },
    onAdAutoRefreshFailed: (e) => console.warn(e.message)
  } as TBBannerAdLoaderListener;
  this.loader.loadAd();
}

bind(ad: TBBannerAd) {
  ad.interactListener = {
    onRenderSuccess: (_i, _w, _h) => {},
    onRenderFail: (_i, e) => console.error(e.message),
    onAdShow: (_i) => {},
    onAdClick: (_i) => {},
    onAdClose: (_i) => {
      // 宿主需自行从布局移除 Banner 组件
      this.currentBannerAd = undefined;
    }
  } as TBBannerAdInteractListener;
}

build() {
  Column() {
    if (this.currentBannerAd) {
      TBBannerAdComponent({
        bannerAd: this.currentBannerAd,
        enableAnimation: true
      })
    }
  }
}
```

## 3. 自动刷新

自动刷新完全由 ToBid 后台下发的瀑布流配置驱动，**媒体侧无任何开关或间隔设置接口**。

### 3.1 间隔与开关

| 服务端字段 | 说明 |
|------------|------|
| `refresh_interval` | 刷新间隔数值。**`<= 0`（含 `-1`）表示关闭自动刷新** |
| `time_type` | 间隔单位：`1` 表示该值为**毫秒**；其他值表示为**秒**（SDK 内部 ×1000） |

- SDK **不做客户端最小间隔钳制**，完全信任服务端下发值。如需限制刷新频率，请在 ToBid 后台调整配置。
- 定时器在**每次加载成功（`onAdDidLoad` / `onAdAutoRefreshSuccessed` 对应的 callback_ready）后重设**，因此后台改动会在下一次加载成功后生效。

### 3.2 可见性感知

1. SDK 通过 `TBBannerAdComponent` 的 `onVisibleAreaChange` 感知可见性。
2. 到达刷新时间点时若组件**不可见**，本轮不发起请求，改为置「待刷新」标记。
3. 组件重新变为可见时，**立即补偿执行**这一次刷新。
4. 因此：Banner 组件未挂载/被遮挡/页面切走期间不会产生无效请求与无效曝光。

### 3.3 刷新流程与失败处理

1. 自动刷新会**跳过素材缓存**，重新请求策略并走完整瀑布流分发（等价于一次 `isAutoLoad = true` 的加载）。
2. 刷新成功回调 `onAdAutoRefreshSuccessed(ads)`，媒体只需把新广告赋给组件的 `bannerAd` 参数即可完成切换。
3. 刷新失败回调 `onAdAutoRefreshFailed(error)`；SDK 会按**上一次生效的间隔**继续排下一轮定时器（尚无有效间隔时按 30 秒），失败不会终止自动刷新链路。
4. `loader.destroy()` 会清除定时器；关闭广告后由宿主移除视图并调用 `destroy()`。

## 4. 注意事项

1. 期望尺寸需与平台配置匹配。
2. 首次加载失败不会自动无限重试，需业务侧决定是否再次 `loadAd()`（自动刷新链路只在首次加载成功后才建立）。
3. 原转 Banner 可设置 `customTemplateListener`。
