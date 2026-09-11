# 原转自定义模板使用说明



## 1. 前提

1. ToBid 后台开启原转相关能力。  
2. 瀑布流使用原生自渲染素材混出到目标广告类型。  
3. 实现 `TBCustomTemplateListener` 并挂到对应广告对象的 `customTemplateListener`。

## 2. 协议

`TBCustomTemplateListener` 有两个方法：

| 方法 | 说明 |
|------|------|
| `customNativeAdViewWrapBuilder(nativeAd, bridge, param): TBNodeModel` | 返回自定义模板节点 |
| `orientationLock(nativeAd, param): TBType.Orientation` | 模板方向，默认竖屏 |

### 2.1 TBNodeModel 返回结构（注意嵌套层级）

`TBNodeModel` 有两条互斥的实现路径，**二选一**：

```typescript
interface TBNodeModel {
  wrap?: TBWrappedBuilder          // 路径 A：wrapBuilder 包装全局 @Builder
  nodeController?: NodeController  // 路径 B：自行管理节点（推荐）
}

interface TBWrappedBuilder {
  wrap: WrappedBuilder<[Record<string, Optional<Object>>]>
  args: Record<string, Optional<Object>>
}
```

> **常见错误**：把 `wrap` / `args` 平铺在 `TBNodeModel` 顶层。`args` 属于 `TBWrappedBuilder` 内层，写错层级无法编译。

### 2.2 完整示例

```typescript
import {
  TBCustomTemplateListener, TBCustomTemplateBridge, TBCustomTemplateParam,
  TBNativeAd, TBNodeModel, TBWrappedBuilder, TBType, TBRewardVideoAd
} from '@tobid/adsdk';

class MyTemplateListener implements TBCustomTemplateListener {
  customNativeAdViewWrapBuilder(
    nativeAd: TBNativeAd,
    bridge: TBCustomTemplateBridge,
    param: TBCustomTemplateParam
  ): TBNodeModel {
    // ArkTS 不支持属性简写，args 必须显式构造 Record<string, Optional<Object>>
    const args: Record<string, Optional<Object>> = {};
    args['nativeAd'] = nativeAd;
    args['bridge'] = bridge;
    args['param'] = param;

    const wrapped: TBWrappedBuilder = {
      wrap: wrapBuilder(myTemplateBuilder),
      args: args
    };
    // 注意：wrapped 整体作为 TBNodeModel.wrap 的值
    return { wrap: wrapped };
  }

  orientationLock(nativeAd: TBNativeAd, param: TBCustomTemplateParam): TBType.Orientation {
    // 建议优先尊重服务端下发的 param.renderOri（0-竖屏，1-横屏）
    return param.renderOri === '1' ? TBType.Orientation.landscape : TBType.Orientation.portrait;
  }
}

// 必须是全局 @Builder 函数，入参为 Record<string, Optional<Object>>
@Builder
function myTemplateBuilder(args: Record<string, Optional<Object>>) {
  MyTemplate({
    nativeAd: args.nativeAd as TBNativeAd,
    bridge: args.bridge as TBCustomTemplateBridge
  })
}

const rewardAd = new TBRewardVideoAd({ placementId: 'xxx' });
rewardAd.customTemplateListener = new MyTemplateListener();
```

也可直接 `extends ICustomTemplateListener`（SDK 已导出的默认实现），仅在需要接管时返回自己的模板，其余情况 `return super.customNativeAdViewWrapBuilder(nativeAd, bridge, param)` 回退到内置模板。

### 2.3 TBCustomTemplateBridge

| 回调 | 说明 |
|------|------|
| `onAdDidSkiped(nativeAd)` | 用户跳过，需通知 SDK |
| `onAdDidClosed(nativeAd)` | 用户关闭，需通知 SDK |

## 3. TBCustomTemplateParam

平台下发的模板参数，自定义模板应尽量尊重这些配置，否则后台调整不会生效：

| 字段 | 类型 | 说明 |
|------|------|------|
| `templateId` | string | 原转模板 ID，用于区分模板样式 |
| `renderType` | string | 渲染类型：`0`-全屏；`1`-半屏 |
| `renderOri` | string | 渲染方向：`0`-竖屏；`1`-横屏 |
| `skipTime` | number | 跳过按钮出现时长（秒），默认 0 |
| `totalTime` | number | 倒计时总时长（秒），默认 15 |
| `btnStyle` | string | 按钮样式：`0`-普通；`1`-光刃 |
| `shakeAd` | string | 广告类型：`0`-普通；`1`-摇一摇 |
| `isAutoClose` | boolean | 倒计时结束后是否自动关闭 |
| `enableFullScreenClick` | boolean | 是否允许全屏点击 |
| `adClickToCloseAutomatically` | boolean | 点击后是否自动关闭 |
| `canReceiveClickEvent` | boolean | 视频是否可点击跳转（仅自渲染支持，默认 true） |

## 4. 注意

1. 播放过程中方向锁生效后不可随意旋转。  
2. 未回调 `bridge` 的关闭/跳过，可能导致广告生命周期悬挂。  
3. 错误使用渲染类型可能触发 `800101`（原转场景必须使用原生**自渲染**广告）。  
4. `customTemplateListener` 在广告 **load 时**确定，运行中更换需重新加载才生效。
