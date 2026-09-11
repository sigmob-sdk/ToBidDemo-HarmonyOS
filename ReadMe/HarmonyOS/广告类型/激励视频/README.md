# 激励视频广告（TBRewardVideoAd）



## 1. 接口说明

```typescript
import {
  TBRewardVideoAd, TBAdLoadListener, TBRewardAdInteractionListener,
  TBAdVideoListener, TBType, ToBidAdSDK
} from '@tobid/adsdk';
```

| 成员 | 说明 |
|------|------|
| `constructor(request: TBType.AdRequest)` | 创建实例（建议一广告位一实例） |
| `loadListener` | 加载回调 |
| `interactionListener` | 展示/奖励回调 |
| `videoListener` | 视频播放回调（可选） |
| `adNetworkListener` | 单源竞价/加载回调（可选） |
| `customTemplateListener` | 原转自定义模板（可选） |
| `loadAd()` | 加载 |
| `showAd(options?: TBType.AdDisplayOptions)` | 展示 |
| `ready(): boolean` | 是否可播 |
| `getCacheAdInfoList()` | 缓存广告信息 |
| `destroy()` | 销毁 |
| `adInfo` | 当前广告信息（getter） |
| `addFilter` / `removeFilter` / `setCustomGroup` | 实例级过滤与分组 |

## 2. 回调监听

### TBAdLoadListener

| 方法 | 说明 |
|------|------|
| `onAdDidLoad()` | 加载成功，可 `showAd` |
| `onAdLoadError(error)` | 加载失败 |
| `onAdDidAutoLoadSuccess?()` | 播放中自动预加载成功 |
| `onAdDidAutoLoadError?(error)` | 自动预加载失败 |

### TBRewardAdInteractionListener

| 方法 | 说明 |
|------|------|
| `onAdShow(adInfo)` | 开始展示 |
| `onAdShowError(error)` | 展示失败 |
| `onAdClick(adInfo)` | 点击 |
| `onSkipped(adInfo)` | 跳过（通常无奖励） |
| `onAdWillClose(adInfo)` | 即将关闭 |
| `onAdClose(adInfo)` | 已关闭 |
| `onRewardArrived(adInfo, reward)` | 奖励到达 |

### TBReward

| 字段 | 说明 |
|------|------|
| `isRewardValid` | 是否有效 |
| `rewardName` | 名称 |
| `rewardAmount` | 数量 |
| `transId` | 聚合交易 ID |
| `thirdTransId` | 渠道交易 ID |

### TBAdVideoListener（可选）

| 方法 | 说明 |
|------|------|
| `onVideoPlayStart(adInfo)` | 开始播放 |
| `onVideoAdComplete(adInfo)` | 播放完成 |
| `onVideoPlayError(adInfo, error)` | 播放失败 |
| `onProgressUpdate(adInfo, current, duration)` | 进度（毫秒） |

## 3. 调用示例

```typescript
export class RewardAdController {
  private rewardAd: TBRewardVideoAd = new TBRewardVideoAd({
    placementId: 'your_reward_placement_id',
    // options: { /* S2S 奖励校验透传参数 */ }
  });

  setup(): void {
    this.rewardAd.loadListener = {
      onAdDidLoad: () => console.info('reward loaded'),
      onAdLoadError: (e) => console.error(`load fail ${e.code} ${e.message}`),
      onAdDidAutoLoadSuccess: () => console.info('auto load ok'),
      onAdDidAutoLoadError: (e) => console.warn(e.message)
    };

    this.rewardAd.interactionListener = {
      onAdShow: (info) => console.info(`show ${info.networkName}`),
      onAdShowError: (e) => console.error(e.message),
      onAdClick: (_info) => {},
      onSkipped: (_info) => {},
      onAdWillClose: (_info) => {},
      onAdClose: (_info) => {
        if (!this.rewardAd.ready()) {
          this.load();
        }
      },
      onRewardArrived: (_info, reward) => {
        if (reward.isRewardValid) {
          // 发放奖励
        }
      }
    };

    this.rewardAd.videoListener = {
      onVideoPlayStart: (_i) => {},
      onVideoAdComplete: (_i) => {},
      onVideoPlayError: (_i, _e) => {},
      onProgressUpdate: (_i, _c, _d) => {}
    };
  }

  load(): void {
    if (ToBidAdSDK.getInitState() !== TBType.InitState.complete) {
      return;
    }
    this.rewardAd.loadAd();
  }

  show(): void {
    if (!this.rewardAd.ready()) {
      return;
    }
    this.rewardAd.showAd({ sceneId: 'game_over', sceneDesc: '结算页' });
  }

  destroy(): void {
    this.rewardAd.destroy();
  }
}
```

## 4. Scene

`showAd({ sceneId, sceneDesc })` 中的 `sceneId` 需在 ToBid 后台配置。部分渠道对 Scene 支持程度不同。

## 5. 服务端奖励校验

在 `AdRequest.options` 中透传业务参数；同时在对应 ADN 后台配置服务端校验。具体字段以平台与渠道要求为准。

## 6. 注意事项

1. 建议**每个广告位复用一个实例**。
2. `onRewardArrived` 可能在 `onAdClose` 之前触发；跳过通常不发奖。
3. 平台开启预加载时，播放中会自动 load 下一条，并回调 `onAdDidAutoLoadSuccess`。
