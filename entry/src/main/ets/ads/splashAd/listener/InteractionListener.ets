import { TBSplashAdInteractionListener, TBAdInfo, TBNodeModel } from "@tobid/adsdk";
import { BusinessError } from "@kit.BasicServicesKit";
import { Constants } from "../../../constants/Constants";
import { formatAdInfo } from "../../../utils/AdInfoUtils";
import { Logger, toast } from "@sigmob/common";

/**
 * 开屏广告交互监听器
 *
 * 功能说明：
 * - 实现 TBSplashAdInteractionListener 接口
 * - 监听开屏广告的展示、点击、关闭、倒计时结束等交互事件
 * - 通过 toast 和日志输出事件信息，便于调试
 *
 * 事件说明：
 * - onAdShow: 广告展示成功
 * - onAdShowError: 广告展示失败
 * - onSkipped: 用户跳过广告
 * - onAdClick: 用户点击广告
 * - onAdClose: 用户关闭广告
 * - onAdCounterZero: 倒计时结束
 * - onBottomBrandView: 底部品牌区自定义渲染
 */
export class InteractionListener implements TBSplashAdInteractionListener {
  enableBottomBrand: boolean = false

  onAdShow(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `SplashAd onAdShow: adInfo=${formatAdInfo(adInfo)}`);
    toast('开屏广告 onAdShow');
  }

  onAdShowError(error: BusinessError): void {
    Logger.error(Constants.TAG, `SplashAd onAdShowError: code=${error.code}, message=${error.message}`);
    toast(`开屏广告 onAdShowError: code=${error.code}, message=${error.message}`);
  }

  onSkipped(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `SplashAd onSkipped: adInfo=${formatAdInfo(adInfo)}`);
    toast('开屏广告 onSkipped');
  }

  onAdClick(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `SplashAd onAdClick: adInfo=${formatAdInfo(adInfo)}`);
    toast('开屏广告 onAdClick');
  }

  onAdClose(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `SplashAd onAdClose: adInfo=${formatAdInfo(adInfo)}`);
    toast('开屏广告 onAdClose');
  }

  onAdCounterZero(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `SplashAd onAdCounterZero: adInfo=${formatAdInfo(adInfo)}`);
    toast('开屏广告 onAdCounterZero');
  }

  onBottomBrandView(adInfo: TBAdInfo): TBNodeModel | undefined {
    if (!this.enableBottomBrand) {
      return undefined
    }
    // 用序列号轮换颜色：每次回调（含 loadChannel + playAd 两次）后递增，
    // builder 在 playAd 后执行，读取到最新的唯一颜色，保证每次展示都不同
    brandColorSeq = (brandColorSeq + 1) % brandColorPalette.length
    splashBrandColor = brandColorPalette[brandColorSeq]
    return {
      wrap: {
        args: {},
        wrap: wrapBuilder(splashBuilder)
      }
    };
  }

  getBottomBrandViewHeight(adInfo: TBAdInfo): number | undefined {
    return this.enableBottomBrand ? 130 : undefined
  }
}

/**
 * 品牌区背景色序列号（每次回调自增，轮换取色）
 */
let brandColorSeq: number = 0
/**
 * 品牌区当前背景色（模块级变量，供 @Builder 渲染使用）
 */
let splashBrandColor: string = '#E64545'
/**
 * 背景色轮换色盘（红→蓝→绿→橙）
 */
let brandColorPalette: string[] = ['#E64545', '#1B6EF3', '#43A047', '#FF9800']

@Builder
function splashBuilder(args: Record<string, Optional<Object>>) {
  Row() {

  }
  .width('100%')
  .height(130)
  .backgroundColor(splashBrandColor)
}
