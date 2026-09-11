# 原生广告（TBNativeAdLoader）



## 1. Loader 接口

| 成员 | 说明 |
|------|------|
| `constructor(request)` | 创建；自渲染建议传 `adWidth`/`adHeight` |
| `loadAd(count: number = 1)` | 批量加载 |
| `loadListener: TBNativeAdLoaderListener` | 加载回调 |
| `ready()` / `destroy()` / `getCacheAdInfoList()` | 状态与销毁 |

### TBNativeAdLoaderListener

| 方法 | 说明 |
|------|------|
| `onAdDidLoad(ads: TBNativeAd[])` | 成功 |
| `onAdLoadError(error)` | 失败 |
| `onAdDidAutoLoadSuccess(ads)` | 自动加载成功 |
| `onAdDidAutoLoadError(error)` | 自动加载失败 |

## 2. TBNativeAd

| 方法/属性 | 说明 |
|-----------|------|
| `interactListener` | 交互回调 |
| `videoListener` / `dislikeListener` | 视频 / 负反馈 |
| `data(): Optional<TBMaterialData>` | 自渲染素材。**模板渲染返回 `undefined`**，使用前必须判空 |
| `getRenderType()` | `template` / `render_self` |
| `getNativeType()` | feed / draw |
| `registerViewForInteraction(rootAdComponentId, uiContext, clickViewIds, creativeViewIds)` | 自渲染点击注册，**4 个参数全部必填**，详见 §4.1 |
| `applyRegisterViewForInteraction(uiContext, rootAdComponentId?)` | 节点挂载后补触发注册，详见 §4.1 |
| `getComplianceInfo(): Optional<TBMediationComplianceInfo>` | 下载类合规信息，可能为 `undefined` |
| `showDislikeDialog(uiContext, event?)` | 弹出渠道负反馈弹窗 |
| `ready()` / `destroy()` | 状态 / 销毁 |

### TBNativeAdInteractListener（即 TBAdInteractListener）

| 方法 | 说明 |
|------|------|
| `onRenderSuccess(adInfo, width, height)` | 模板渲染成功 |
| `onRenderFail(adInfo, error)` | 模板渲染失败 |
| `onAdShow(adInfo)` | 曝光 |
| `onAdClick(adInfo)` | 点击 |
| `onAdClose(adInfo)` | 关闭（模板侧触发；自渲染关闭由开发者实现） |

## 3. 模板渲染示例

```typescript
import { TBNativeAdComponent, TBNativeAd, TBType } from '@tobid/adsdk';

@ComponentV2
struct TemplateNativeItem {
  @Param @Once nativeAd: TBNativeAd;

  build() {
    if (this.nativeAd.getRenderType() === TBType.RenderType.template) {
      TBNativeAdComponent({
        nativeAd: this.nativeAd,
        builder: this.EmptyBuilder
      })
        .width('100%')
        .height(300)
    }
  }

  @Builder EmptyBuilder() {}
}
```

## 4. 自渲染示例

自渲染的关键是把**广告根节点 id 设在你自己 `@Builder` 内容的根容器上**（不要设在 `TBNativeAdComponent` 上，组件内部已有自己的容器 id），再在该节点 `onAppear` 时注册点击区域。

```typescript
@ComponentV2
struct SelfRenderItem {
  @Param @Once nativeAd: TBNativeAd;
  @Param @Once adId: string = '';
  @Local materialData: TBMaterialData | null = null;

  // 列表内每条广告的 id 必须唯一，否则渠道只能绑到其中一个节点
  private rootId(): string { return `native_root_${this.adId}` }
  private ctaId(): string { return `native_cta_${this.adId}` }
  private mediaId(): string { return `native_media_${this.adId}` }

  aboutToAppear(): void {
    this.materialData = this.nativeAd.data() ?? null;
    this.register();
  }

  private register(): void {
    const clickIds: string[] = [this.ctaId()];
    // 视频区域交由播放器接管手势，不注册为点击热区；纯图片可注册
    if (this.materialData?.getMaterialType() !== TBType.MaterialType.video) {
      clickIds.push(this.mediaId());
    }
    // 第 4 个参数必填：没有创意点击区域时传空数组
    this.nativeAd.registerViewForInteraction(this.rootId(), this.getUIContext(), clickIds, []);
  }

  build() {
    TBNativeAdComponent({
      nativeAd: this.nativeAd,
      builder: this.Content
    })
      .width('100%')
  }

  @LocalBuilder
  Content() {
    Column({ space: 8 }) {
      Text(this.materialData?.getAdTitle() ?? '')
      Stack() {
        Image(this.materialData?.getImageList()[0]?.imageUrl)
      }.id(this.mediaId())
      // CTA 不要用 Button：Button 自带 Click 手势会与渠道注入的手势仲裁冲突
      Row() {
        Text(this.materialData?.getActionDescription() ?? '查看详情')
      }.id(this.ctaId())
    }
    .id(this.rootId())          // 广告根节点
    .padding(12)
    .onAppear(() => {
      this.register();
      // 节点已真正挂载，补触发一次注册（幂等）
      this.nativeAd.applyRegisterViewForInteraction(this.getUIContext(), this.rootId());
    })
  }
}
```

### 4.1 registerViewForInteraction 使用要点

| 参数 | 必填 | 说明 |
|------|------|------|
| `rootAdComponentId` | 是 | 广告布局**根节点** id，必须是已挂载到 ArkUI 渲染树的节点 |
| `uiContext` | 是 | 当前组件的 `this.getUIContext()` |
| `clickViewIds` | 是 | 普通点击区域 id 集合，点击后跳落地页再转化 |
| `creativeViewIds` | 是 | 创意点击区域 id 集合，点击后直接转化。**没有也必须传 `[]`**，该参数不是可选参数 |

行为说明：

1. **`clickViewIds` 与 `creativeViewIds` 不能同时为空**，否则不会向渠道注册任何点击区域（SDK 会打 warn 日志），部分渠道还可能异常。
2. **节点必须已挂载**：内部会用 `getAttachedFrameNodeById` 校验，在 `aboutToAppear` 等预布局阶段调用会静默失败。因此推荐在根节点的 `onAppear` 中调用，或调用 `applyRegisterViewForInteraction` 在布局完成后补触发。SDK 内部在绘制完成回调中也会自动重试一次。
3. **注册是幂等的**：内部按 `rootId + clickIds + creativeIds` 签名去重，重复调用不会重复注册，可安全地在 `aboutToAppear` / `aboutToUpdate` / `onAppear` 中多次调用。
4. **仅对自渲染生效**：`getRenderType()` 为 `template` 时内部直接返回；**快手自渲染**也会跳过该注册流程（由 SDK 自动为子节点绑定点击事件），无需特殊处理，照常调用即可。
5. 点击区域**不要使用 `Button`**：`Button` 自带 Click 手势，与渠道 SDK 注入的手势仲裁后会出现 `Click gesture judge reject`，导致无法跳转落地页。用 `Row`/`Stack` + `Text` 模拟按钮。
6. **列表场景 id 必须全局唯一**（建议用广告唯一标识拼接），否则多条广告会绑到同一个节点。

## 5. 素材与合规

常用 `TBMaterialData` 方法：`getAdTitle` / `getAdDescription` / `getImageList` / `getAppIconUrl` / `getActionDescription` / `getVideoUrl` 等。  
下载类广告可通过 `getComplianceInfo()` 获取隐私/权限/开发者信息。

另可使用 `TBNativeMediaComponent`、`TBAdLogoComponent` 等辅助组件（见 `@tobid/adsdk` 导出）。

## 6. 注意事项

1. 建议单次 `loadAd` 数量不要过大（常见 ≤ 3）。
2. Dislike / 关闭后必须从列表移除视图并 `destroy` 对应 `TBNativeAd`。
3. 自渲染必须走 `TBNativeAdComponent` + `registerViewForInteraction`，否则曝光/点击可能异常。
4. 平台开启预加载时，请复用同一个 `TBNativeAdLoader` 实例。
5. 模板与自渲染会在同一个广告位混出，**必须先用 `getRenderType()` 分支**：模板不要读 `data()`（为 `undefined`），自渲染不要渲染模板容器。
