import { Logger } from '@sigmob/common';
import { TBNativeAd, TBNativeAdLoaderListener, TBNativeAdInteractListener, TBAdVideoListener, TBDislikeListener } from '@tobid/adsdk';
import { Constants } from '../../../constants/Constants';
import { formatAdInfo } from '../../../utils/AdInfoUtils';
import { BusinessError } from '@kit.BasicServicesKit';
import { TBAdInfo } from '@tobid/adsdk';

/**
 * 自动加载广告存储管理器
 * 用于存储和管理播放中自动加载的广告数据
 */
class AutoLoadAdStorage {
  private static autoLoadedAds: Map<string, TBNativeAd> = new Map();

  /**
   * 获取自动加载的广告数据（如果有）
   * @param adUnitId 广告位ID
   * @returns 自动加载的广告数据，如果没有则返回 null
   */
  static poll(adUnitId: string): TBNativeAd | undefined {
    const ad = AutoLoadAdStorage.autoLoadedAds.get(adUnitId);
    if (ad) {
      AutoLoadAdStorage.autoLoadedAds.delete(adUnitId);
      Logger.info(Constants.TAG, `NativeAd 使用自动加载的广告: adUnitId=${adUnitId}`);
    }
    return ad;
  }

  /**
   * 存储自动加载的广告数据
   * @param adUnitId 广告位ID
   * @param ad 自动加载的广告
   */
  static store(adUnitId: string, ad: TBNativeAd): void {
    AutoLoadAdStorage.autoLoadedAds.set(adUnitId, ad);
    Logger.info(Constants.TAG, `NativeAd 存储自动加载的广告: adUnitId=${adUnitId}`);
  }

  /**
   * 清除指定广告位的存储
   * @param adUnitId 广告位ID
   */
  static clear(adUnitId: string): void {
    AutoLoadAdStorage.autoLoadedAds.delete(adUnitId);
  }

  /**
   * 清除所有存储
   */
  static clearAll(): void {
    AutoLoadAdStorage.autoLoadedAds.clear();
  }
}

/**
 * 原生广告加载监听器实现类
 * 用于避免对象字面量类型错误 (arkts-no-untyped-obj-literals)
 * 支持播放中自动加载功能，自动加载的广告会存储到 AutoLoadAdStorage 中供后续使用
 */
export class NativeAdLoaderListener implements TBNativeAdLoaderListener {
  private adUnitId: string;
  private onSuccess: (ad: TBNativeAd) => void;
  private onError: (error: string) => void;

  constructor(
    adUnitId: string,
    onSuccess: (ad: TBNativeAd) => void,
    onError: (error: string) => void
  ) {
    this.adUnitId = adUnitId;
    this.onSuccess = onSuccess;
    this.onError = onError;
  }

  onAdDidLoad(ads: TBNativeAd[]): void {
    Logger.debug(Constants.TAG, `NativeAd onAdLoadSuccessed: ${ads.length}, adUnitId=${this.adUnitId}`)
    if (ads.length > 0) {
      this.onSuccess(ads[0]);
    }
  }

  onAdLoadError(error: BusinessError): void {
    Logger.error(Constants.TAG, `NativeAd onAdLoadFailed: adUnitId=${this.adUnitId}, error: ${error}`);
    this.onError(`原生广告加载失败: ${error}`);
  }

  onAdDidAutoLoadSuccess(ads: TBNativeAd[]): void {
    Logger.debug(Constants.TAG, `NativeAd onAdAutoLoadSuccessed: ${ads.length}, adUnitId=${this.adUnitId}`)
    if (ads.length > 0) {
      // 存储自动加载的广告数据，供后续加载使用
      AutoLoadAdStorage.store(this.adUnitId, ads[0]);
    }
  }

  onAdDidAutoLoadError(error: BusinessError): void {
    Logger.error(Constants.TAG, `NativeAd onAdAutoLoadFailed: adUnitId=${this.adUnitId}, error: ${error}`);
    this.onError(`原生广告自动加载失败: ${error}`);
  }
}

/**
 * 导出自动加载广告存储管理器，供 NativeAdModel 使用
 */
export { AutoLoadAdStorage };

/**
 * 原生广告交互监听器实现类
 *
 * 注意（模板渲染下的关闭按钮）：
 * 模板渲染时整块广告 UI 由渠道 View 接管，宿主传入 TBNativeAdComponent 的 builder
 * 不会执行，因此宿主自己画的关闭按钮不会渲染。此时用户点的是渠道模板自带的关闭按钮，
 * SDK 只会把它转成 onAdClose 通知，不会主动移除广告视图。宿主必须在这里把视图摘掉，
 * 否则表现为"点了关闭没反应"。
 */
export class NativeAdInteractListener implements TBNativeAdInteractListener {
  private onClose?: () => void;

  constructor(onClose?: () => void) {
    this.onClose = onClose;
  }

  onRenderSuccess(adInfo: TBAdInfo, width: number, height: number): void {
    Logger.info(Constants.TAG, `NativeAd onRenderSuccess: adInfo=${formatAdInfo(adInfo)}, size=${width}x${height}`);
  }

  onRenderFail(adInfo: TBAdInfo, error: BusinessError<void>): void {
    Logger.error(Constants.TAG, `NativeAd onRenderFail: adInfo=${formatAdInfo(adInfo)}, error=${error.code} - ${error.message}`);
  }

  onAdShow(adInfo: TBAdInfo): void {
    Logger.info(Constants.TAG, `NativeAd onAdShow: adInfo=${formatAdInfo(adInfo)}`);
  }

  onAdClick(adInfo: TBAdInfo): void {
    Logger.info(Constants.TAG, `NativeAd onAdClick: adInfo=${formatAdInfo(adInfo)}`);
  }

  onAdClose(adInfo: TBAdInfo): void {
    Logger.info(Constants.TAG, `NativeAd onAdClose: adInfo=${formatAdInfo(adInfo)}`);
    this.onClose?.();
  }
}

/**
 * 原生广告视频监听器实现类
 */
export class NativeAdVideoListener implements TBAdVideoListener {
  onVideoPlayStart(obj: TBAdInfo): void {
    Logger.info(Constants.TAG, `NativeAd onVideoPlayStart: adInfo=${formatAdInfo(obj)}`);
  }

  onVideoAdComplete(obj: TBAdInfo): void {
    Logger.info(Constants.TAG, `NativeAd onVideoAdComplete: adInfo=${formatAdInfo(obj)}`);
  }

  onVideoPlayError(obj: TBAdInfo, error: BusinessError): void {
    Logger.error(Constants.TAG, `NativeAd onVideoPlayError: adInfo=${formatAdInfo(obj)}, error=${error.code} - ${error.message}`);
  }

  onProgressUpdate(obj: TBAdInfo, current: number, duration: number): void {
    Logger.debug(Constants.TAG, `NativeAd onProgressUpdate: adInfo=${formatAdInfo(obj)}, ${current}/${duration}`);
  }
}

/**
 * 原生广告Dislike监听器实现类
 */
export class NativeAdDislikeListener implements TBDislikeListener {
  onShow(obj: TBAdInfo): void {
    Logger.info(Constants.TAG, `NativeAd dislike.onShow: adInfo=${formatAdInfo(obj)}`);
  }

  onSelected(obj: TBAdInfo, position: number, value: string, enforce: boolean): void {
    Logger.info(Constants.TAG, `NativeAd dislike.onSelected: adInfo=${formatAdInfo(obj)}, position=${position}, value=${value}, enforce=${enforce}`);
  }

  onCancel(obj: TBAdInfo): void {
    Logger.info(Constants.TAG, `NativeAd dislike.onCancel: adInfo=${formatAdInfo(obj)}`);
  }
}
