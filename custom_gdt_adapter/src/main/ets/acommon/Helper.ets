import { GDTAdSDK, GDTAutoPlayPolicy, GDTVideoOptions } from '@gdt/gdt-union-sdk';
import { Logger } from '@sigmob/common';
import { TBBidResultModel, TBError, TBHeaderBiddingData, TBKey, TBParameter } from '@tobid/adsdk';
import { Constants } from './Constants';

export class Helper {
  static parseError(code: number, message: string): TBError {
    return new TBError(code, message);
  }

  /** autoPlayMuted=1 静音，默认 0 非静音 */
  static isAutoPlayMuted(parameter?: TBParameter): boolean {
    return parameter?.element.autoPlayMuted === '1'
  }

  /** showCoverImg=1 展示封面图，默认 0 不展示 */
  static isShowCoverImg(parameter?: TBParameter): boolean {
    return parameter?.element.showCoverImg === '1'
  }
  /** showProgressBar=1 展示进度条，默认 0 不展示 */
  static isShowProgressBar(parameter?: TBParameter): boolean {
    return parameter?.element.showProgressBar === '1'
  }

  static autoPlayPolicy(parameter?: TBParameter): GDTAutoPlayPolicy {
    const policy = parameter?.element.autoPlayPolicy
    if (policy === 'ALWAYS') {
      return GDTAutoPlayPolicy.ALWAYS
    }
    if (policy === 'NEVER') {
      return GDTAutoPlayPolicy.NEVER
    }
    return GDTAutoPlayPolicy.WIFI
  }

  static videoOptions(parameter?: TBParameter): GDTVideoOptions {
    return {
      autoPlayMuted: Helper.isAutoPlayMuted(parameter),
      autoPlayPolicy: Helper.autoPlayPolicy(parameter),
      showProgressBar: Helper.isShowProgressBar(parameter),
      showCoverImg: Helper.isShowCoverImg(parameter)
    }
  }

  static networkOptions(parameter: TBParameter): Record<string, Object> {
    return {  };
  }

  static didReceiveBidResult(result: TBBidResultModel, ad: Object): void {

  }

  /**
   * S2S 竞价取参（对齐 iOS：buyer_id / sdk_info + thrmei）
   */
  static async biddingWithParams(params: TBParameter): Promise<TBHeaderBiddingData> {
    const buyerId = await GDTAdSDK.getBuyerId()
    if (!buyerId) {
      Logger.warn(Constants.TAG, 'biddingWithParams: getBuyerId empty')
      return new TBHeaderBiddingData()
    }
    const sdkInfo = await GDTAdSDK.getSDKInfo(params.placementId)
    const data = new TBHeaderBiddingData({
      'sdk_info': sdkInfo ?? '',
      'buyer_id': buyerId
    })
    data.thrmei = Helper.buildThrmei(params)
    Logger.debug(Constants.TAG, `biddingWithParams hasBuyerId=true, hasSdkInfo=${!!sdkInfo}, thrmei=${data.thrmei}`)
    return data
  }

  private static buildThrmei(params: TBParameter): string {
    const ritId = Helper.extraString(params, TBKey.MediationRitID, '0')
    const experimentId = Helper.extraString(params, TBKey.ExperimentId, '0')
    const strategyId = Helper.extraString(params, TBKey.StrategyId, '0')
    const loadId = Helper.extraString(params, TBKey.LinkID, '0')
    return `${ritId}_${experimentId}_${strategyId}_${loadId}`
  }

  private static extraString(params: TBParameter, key: string, defaultValue: string): string {
    const value = params.extra[key]
    if (value === undefined || value === null) {
      return defaultValue
    }
    return `${value}`
  }
}
