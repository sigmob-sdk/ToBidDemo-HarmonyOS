import { TBAdInfo, TBInterstitialAdInteractionListener } from "@tobid/adsdk";
import { BusinessError } from "@kit.BasicServicesKit"
import { Constants } from "../../../constants/Constants";
import { formatAdInfo } from "../../../utils/AdInfoUtils";
import { Logger, toast } from "@sigmob/common";

/**
 * 插屏广告交互监听器
 * 
 * 功能说明：
 * - 实现 TBInterstitialAdInteractionListener 接口
 * - 监听插屏广告的展示、点击、关闭等交互事件
 * - 通过 toast 和日志输出事件信息，便于调试
 * 
 * 事件说明：
 * - onAdShow: 广告展示成功
 * - onAdShowError: 广告展示失败
 * - onAdClick: 用户点击广告
 * - onAdClose: 用户关闭广告
 * - onAdReady: 广告准备就绪（预加载场景）
 */
export class InteractionListener implements TBInterstitialAdInteractionListener {
  onSkipped(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `InterstitialAd onSkipped: adInfo=${formatAdInfo(adInfo)}`)
    toast('插屏广告 onSkipped')
  }
  /**
   * 广告展示成功回调
   * @param adInfo - 广告信息对象，包含广告位 ID、渠道信息等
   */
  onAdShow(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `InterstitialAd onAdShow: adInfo=${formatAdInfo(adInfo)}`)
    toast('插屏广告 onAdShow')
  }

  /**
   * 广告展示失败回调
   * @param error - 错误信息，包含错误码和错误描述
   */
  onAdShowError(error: BusinessError<void>): void {
    Logger.error(Constants.TAG, `InterstitialAd onAdShowError: code=${error.code}, message=${error.message}`)
    toast(`插屏广告 onAdShowError: code=${error.code}, message=${error.message}`)
  }

  /**
   * 广告点击回调
   * @param adInfo - 广告信息对象
   */
  onAdClick(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `InterstitialAd onAdClick: adInfo=${formatAdInfo(adInfo)}`)
    toast('插屏广告 onAdClick')
  }

  /**
   * 广告关闭回调
   * @param adInfo - 广告信息对象
   */
  onAdClose(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `InterstitialAd onAdClose: adInfo=${formatAdInfo(adInfo)}`)
    toast('插屏广告 onAdClose')
  }

  /**
   * 广告准备就绪回调（预加载场景）
   * @param adInfo - 广告信息对象
   */
  onAdReady(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `InterstitialAd onAdReady: adInfo=${formatAdInfo(adInfo)}`)
    toast('插屏广告 onAdReady')
  }
}
