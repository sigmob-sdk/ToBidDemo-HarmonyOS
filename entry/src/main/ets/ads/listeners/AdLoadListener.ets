import { TBAdInfo, TBAdLoadListener, TBAdVideoListener, TBDislikeListener, TBError } from "@tobid/adsdk";
import { BusinessError } from "@kit.BasicServicesKit"
import { Constants } from "../../constants/Constants";
import { formatAdInfo } from "../../utils/AdInfoUtils";
import { Logger, toast } from "@sigmob/common";

export class AdLoadListener implements TBAdLoadListener {

  onAdDidLoad() {
    Logger.debug(Constants.TAG, `AdLoadListener onAdDidLoad`)
    toast('onAdDidLoad')
  }

  onAdLoadError(error: BusinessError<void>) {
    const tbError = error as TBError
    const subCode = tbError.subCode !== undefined ? `, subCode=${tbError.subCode}` : ''
    Logger.error(Constants.TAG, `AdLoadListener onAdLoadError: code=${error.code}, message=${error.message}${subCode}`)
    toast(`onAdLoadError: code=${error.code}, message=${error.message}${subCode}`)
  }
}
export class VideoListener implements TBAdVideoListener {
  onVideoPlayStart(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `VideoListener onVideoPlayStart: adInfo=${formatAdInfo(adInfo)}`)
    toast('onVideoPlayStart')
  }

  onVideoAdComplete(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `VideoListener onVideoAdComplete: adInfo=${formatAdInfo(adInfo)}`)
    toast('onVideoAdComplete')
  }

  onVideoPlayError(adInfo: TBAdInfo, error: BusinessError<void>): void {
    Logger.error(Constants.TAG, `VideoListener onVideoPlayError: adInfo=${formatAdInfo(adInfo)}, code=${error.code}, message=${error.message}`)
    toast(`onVideoPlayError: code=${error.code}, message=${error.message}`)
  }

  onProgressUpdate(adInfo: TBAdInfo, current: number, duration: number): void {
    Logger.debug(Constants.TAG, `VideoListener onProgressUpdate: adInfo=${formatAdInfo(adInfo)}, ${current}/${duration}`)
  }

}

export class DislikeListener implements TBDislikeListener {
  onShow(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `DislikeListener onShow: adInfo=${formatAdInfo(adInfo)}`)
    toast('dislike.onShow')
  }

  onSelected(adInfo: TBAdInfo, position: number, value: string, enforce: boolean): void {
    Logger.debug(Constants.TAG, `DislikeListener onSelected: adInfo=${formatAdInfo(adInfo)}, position=${position}, value=${value}, enforce=${enforce}`)
    toast('dislike.onSelected')
  }

  onCancel(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `DislikeListener onCancel: adInfo=${formatAdInfo(adInfo)}`)
    toast('dislike.onCancel')
  }

}