import {
  GDTNativeAd,
  GDTManualAd,
  GDTBannerAd,
  GDTAdPattern
} from '@gdt/gdt-union-sdk';
import {
  TBAdImage,
  TBMaterialData,
  TBMediationComplianceInfo,
  TBMediationNativeAd,
  TBMediationViewCreator,
  TBNodeModel,
  TBType
} from '@tobid/adsdk';
import { UIContext, window } from '@kit.ArkUI';
import { NodeController } from '@ohos.arkui.node';
import { Logger } from '@sigmob/common';
import { Constants } from './Constants';

// ==================== View Creators ====================

export interface GDTNativeRenderCallbacks {
  onSuccess: () => void;
  onFail: (code: number, message: string) => void;
}

class GDTNativeAdViewCreator implements TBMediationViewCreator {
  private ad: GDTNativeAd;
  private renderSucceeded: boolean = false;
  private callbacks?: GDTNativeRenderCallbacks;
  private viewReadyListener?: () => void;

  constructor(ad: GDTNativeAd, callbacks?: GDTNativeRenderCallbacks) {
    this.ad = ad;
    this.callbacks = callbacks;
  }

  setViewReadyListener(listener: (() => void) | undefined): void {
    this.viewReadyListener = listener;
  }

  getMediaNode(): Optional<TBNodeModel> {
    return this.getViewNode();
  }

  getViewNode(): Optional<TBNodeModel> {
    // 优量汇模板：必须等 onRenderSuccess 后再取 getAdComponent，否则只有 logo/关闭按钮
    if (!this.renderSucceeded) {
      return undefined;
    }
    let nodeController = this.ad.getAdComponent();
    if (!nodeController) {
      return undefined;
    }
    return { nodeController: nodeController };
  }

  render(windowStage: window.WindowStage, ctx: UIContext): void {
    this.ad.setRenderListener({
      onRenderSuccess: () => {
        this.renderSucceeded = true;
        this.viewReadyListener?.();
        this.callbacks?.onSuccess();
      },
      onRenderFail: (err) => {
        this.renderSucceeded = false;
        this.callbacks?.onFail(err.code, err.message);
      }
    })
    this.ad.render(windowStage, ctx)
  }
}

class GDTManualAdViewCreator implements TBMediationViewCreator {
  private ad: GDTManualAd;
  private renderSucceeded: boolean = false;
  private viewReadyListener?: () => void;
  private pendingMute?: boolean;

  constructor(ad: GDTManualAd) {
    this.ad = ad;
  }

  setMediaViewMute(isMute: boolean): void {
    this.pendingMute = isMute;
    this.applyMute();
  }

  private applyMute(): void {
    if (this.pendingMute === undefined) {
      return;
    }
    this.ad.getVideoController()?.setAudioMute(this.pendingMute);
  }

  setViewReadyListener(listener: (() => void) | undefined): void {
    this.viewReadyListener = listener;
  }

  getMediaNode(): Optional<TBNodeModel> {
    if (this.ad.getAdPattern() === GDTAdPattern.Video && !this.renderSucceeded) {
      return undefined;
    }
    let nodeController = this.ad.getAdComponent();
    if (!nodeController) {
      return undefined;
    }
    return { nodeController: nodeController };
  }

  getViewNode(): Optional<TBNodeModel> {
    return this.getMediaNode();
  }

  render(windowStage: window.WindowStage, ctx: UIContext): void {
    this.ad.setRenderListener({
      onRenderSuccess: (): void => {
        this.renderSucceeded = true;
        this.applyMute();
        this.viewReadyListener?.();
      },
      onRenderFail: (_err): void => {
        this.renderSucceeded = false;
      }
    });
    this.ad.render(windowStage, ctx);
  }
}

class GDTBannerViewCreator implements TBMediationViewCreator {
  private ad: GDTBannerAd;
  private renderSucceeded: boolean = false;
  private viewReadyListener?: () => void;

  constructor(ad: GDTBannerAd) {
    this.ad = ad;
  }

  setViewReadyListener(listener: (() => void) | undefined): void {
    this.viewReadyListener = listener;
  }

  getMediaNode(): Optional<TBNodeModel> {
    return undefined;
  }

  getViewNode(): Optional<TBNodeModel> {
    if (!this.renderSucceeded) {
      return undefined;
    }
    let nodeController = this.ad.getAdComponent();
    if (!nodeController) {
      return undefined;
    }
    return { nodeController: nodeController };
  }

  render(windowStage: window.WindowStage, ctx: UIContext): void {
    this.ad.setRenderListener({
      onRenderSuccess: (): void => {
        this.renderSucceeded = true;
        this.viewReadyListener?.();
      },
      onRenderFail: (err): void => {
        this.renderSucceeded = false;
        Logger.error(Constants.TAG, `GDTBannerViewCreator.onRenderFail: code=${err.code}, message=${err.message}`);
      }
    });
    this.ad.render(windowStage, ctx);
  }
}

// ==================== Material Data ====================

class GDTManualAdMaterialData extends TBMaterialData {
  private ad: GDTManualAd;

  constructor(ad: GDTManualAd) {
    super();
    this.ad = ad;
  }

  getMaterialType(): TBType.MaterialType {
    let pattern = this.ad.getAdPattern();
    if (pattern === GDTAdPattern.Video) {
      return TBType.MaterialType.video;
    }
    if (pattern === GDTAdPattern.ThreeImage) {
      return TBType.MaterialType.groupImage;
    }
    if (this.getVideoDuration() > 0) {
      return TBType.MaterialType.video;
    }
    let images = this.getImageList();
    if (images.length >= 3) {
      return TBType.MaterialType.groupImage;
    }
    if (images.length > 0) {
      return TBType.MaterialType.largeImage;
    }
    return TBType.MaterialType.unknow;
  }

  getInteractionType(): TBType.AdInteractionType {
    return TBType.AdInteractionType.unknow;
  }

  getActionDescription(): Optional<string> {
    let data = this.ad.getAdData();
    return data.getButtonText();
  }

  getAdTitle(): Optional<string> {
    let data = this.ad.getAdData();
    return data.getTitle();
  }

  getAdDescription(): Optional<string> {
    let data = this.ad.getAdData();
    return data.getDesc();
  }

  getAdSource(): Optional<string> {
    return undefined;
  }

  getAdLogo(): string | Resource | undefined {
    // GDT SDK 不提供渠道logo URL（GDTAdData 仅含广告素材字段），
    // 渠道logo由 getAdLogoNode() 返回官方 getAdLogoView() 视图，此处不得返回广告icon
    return undefined;
  }

  getAdLogoNode(): Optional<NodeController> {
    return this.ad.getAdLogoView();
  }

  getImageList(): TBAdImage[] {
    let data = this.ad.getAdData();
    let imgUrl = data.getImgUrl();
    let imgWidth = data.getImgWidth();
    let imgHeight = data.getImgHeight();
    if (imgUrl && imgUrl.length > 0) {
      return [new TBAdImage(imgWidth, imgHeight, imgUrl)];
    }
    let imgList = data.getImgList();
    if (imgList && imgList.length > 0) {
      return imgList.map(url => new TBAdImage(0, 0, url));
    }
    return [];
  }

  getAppIconUrl(): string | undefined {
    let data = this.ad.getAdData();
    let iconUrl = data.getIconUrl();
    if (iconUrl && iconUrl.length > 0) {
      return iconUrl;
    }
    return undefined;
  }

  getAppScore(): number {
    return 0;
  }

  getAppDownloadCountDes(): string | undefined {
    return undefined;
  }

  getCoverUrl(): TBAdImage | undefined {
    // GDT 视频素材的 imgUrl 即视频封面，供原转开屏等场景渲染高斯模糊背景
    if (this.getMaterialType() === TBType.MaterialType.video) {
      let images = this.getImageList();
      if (images.length > 0) {
        return images[0];
      }
    }
    return undefined;
  }

  getVideoUrl(): string | undefined {
    return undefined;
  }

  getVideoDuration(): number {
    let data = this.ad.getAdData();
    return data.getVideoDuration();
  }
}

// ==================== Ad Wrappers ====================

export class GDTNativeAdWrapper extends TBMediationNativeAd {
  private ad: GDTNativeAd;
  private nativeType: TBType.NativeType;
  private _viewCreator: GDTNativeAdViewCreator;

  constructor(ad: GDTNativeAd, nativeType: TBType.NativeType, callbacks?: GDTNativeRenderCallbacks) {
    super();
    this.ad = ad;
    this.nativeType = nativeType;
    this._viewCreator = new GDTNativeAdViewCreator(ad, callbacks);
  }

  getRenderType(): TBType.RenderType {
    return TBType.RenderType.template;
  }

  getNativeType(): TBType.NativeType {
    return this.nativeType;
  }

  getOriginAd(): Object {
    return this.ad;
  }

  viewCreator(): Optional<TBMediationViewCreator> {
    return this._viewCreator;
  }

  data(): Optional<TBMaterialData> {
    return undefined;
  }

  setTemplateViewReadyListener(listener: (() => void) | undefined): void {
    this._viewCreator.setViewReadyListener(listener)
  }

  render(windowStage: window.WindowStage, ctx: UIContext): void {
    this._viewCreator.render(windowStage, ctx)
  }

  destroy(): void {
    this.ad.destroy();
  }

  getComplianceInfo(): Optional<TBMediationComplianceInfo> {
    return undefined;
  }
}

export class GDTManualAdWrapper extends TBMediationNativeAd {
  private ad: GDTManualAd;
  private nativeType: TBType.NativeType;
  private _data: TBMaterialData;
  private _viewCreator: GDTManualAdViewCreator;

  constructor(ad: GDTManualAd, nativeType: TBType.NativeType) {
    super();
    this.ad = ad;
    this.nativeType = nativeType;
    this._data = new GDTManualAdMaterialData(ad);
    this._viewCreator = new GDTManualAdViewCreator(ad);
  }

  getRenderType(): TBType.RenderType {
    return TBType.RenderType.render_self;
  }

  getNativeType(): TBType.NativeType {
    return this.nativeType;
  }

  getOriginAd(): Object {
    return this.ad;
  }

  viewCreator(): Optional<TBMediationViewCreator> {
    return this._viewCreator;
  }

  data(): Optional<TBMaterialData> {
    return this._data;
  }

  render(windowStage: window.WindowStage, ctx: UIContext): void {
    this._viewCreator.render(windowStage, ctx);
  }

  setTemplateViewReadyListener(listener: (() => void) | undefined): void {
    this._viewCreator.setViewReadyListener(listener);
  }

  destroy(): void {
    this.ad.destroy();
  }

  getComplianceInfo(): Optional<TBMediationComplianceInfo> {
    return undefined;
  }

  setMediaViewMute(isMute: boolean): void {
    this._viewCreator.setMediaViewMute(isMute);
  }

  registerViewForInteraction(rootAdComponentId: string, uiContext: UIContext,
    clickViewIds: string[], creativeViewIds: string[]) {
    this.ad.registerViewForInteraction(uiContext, rootAdComponentId, clickViewIds);
  }

  onVisibleAreaChange(isVisible: boolean, currentRatio: number): boolean {
    return false;
  }
}

export class GDTBannerNativeAd extends TBMediationNativeAd {
  private ad: GDTBannerAd;
  private _viewCreator: GDTBannerViewCreator;

  constructor(ad: GDTBannerAd) {
    super();
    this.ad = ad;
    this._viewCreator = new GDTBannerViewCreator(ad);
  }

  getRenderType(): TBType.RenderType {
    return TBType.RenderType.template;
  }

  getNativeType(): TBType.NativeType {
    return TBType.NativeType.feedAd;
  }

  getOriginAd(): Object {
    return this.ad;
  }

  viewCreator(): Optional<TBMediationViewCreator> {
    return this._viewCreator;
  }

  data(): Optional<TBMaterialData> {
    return undefined;
  }

  setTemplateViewReadyListener(listener: (() => void) | undefined): void {
    this._viewCreator.setViewReadyListener(listener);
  }

  render(windowStage: window.WindowStage, ctx: UIContext): void {
    this._viewCreator.render(windowStage, ctx);
  }

  destroy(): void {
    this.ad.destroy();
  }

  getComplianceInfo(): Optional<TBMediationComplianceInfo> {
    return undefined;
  }
}
