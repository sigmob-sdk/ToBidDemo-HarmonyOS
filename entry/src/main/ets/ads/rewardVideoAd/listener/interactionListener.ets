import { TBAdInfo, TBReward, TBRewardAdInteractionListener } from "@tobid/adsdk";
import { BusinessError } from "@kit.BasicServicesKit"
import { Constants } from "../../../constants/Constants";
import { formatAdInfo } from "../../../utils/AdInfoUtils";
import { Logger, toast } from "@sigmob/common";

export class InteractionListener implements TBRewardAdInteractionListener {
  onAdShow(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `RewardVideoAd onAdShow: adInfo=${formatAdInfo(adInfo)}`)
    toast('onAdShow')
  }

  onAdShowError(error: BusinessError<void>): void {
    Logger.error(Constants.TAG, `RewardVideoAd onAdShowError: code=${error.code}, message=${error.message}`)
    toast(`onAdShowError: code=${error.code}, message=${error.message}`)
  }

  onSkipped(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `RewardVideoAd onSkipped: adInfo=${formatAdInfo(adInfo)}`)
    toast('onSkipped')
  }

  onAdClick(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `RewardVideoAd onAdClick: adInfo=${formatAdInfo(adInfo)}`)
    toast('onAdClick')
  }

  onAdWillClose(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `RewardVideoAd onAdWillClose: adInfo=${formatAdInfo(adInfo)}`)
    toast('onAdWillClose')
  }

  onAdClose(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `RewardVideoAd onAdClose: adInfo=${formatAdInfo(adInfo)}`)
    toast('onAdClose')
  }

  onRewardArrived(adInfo: TBAdInfo, reward: TBReward): void {
    Logger.debug(Constants.TAG, `RewardVideoAd onRewardArrived: adInfo=${formatAdInfo(adInfo)}, reward=${JSON.stringify(reward)}`)
    toast('onRewardArrived')
  }

  onVideoPlayComplete(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `RewardVideoAd onVideoPlayComplete: adInfo=${formatAdInfo(adInfo)}`)
    toast('onVideoPlayComplete')
  }

  onVideoPlayError(error: BusinessError<void>, adInfo: TBAdInfo): void {
    Logger.error(Constants.TAG, `RewardVideoAd onVideoPlayError: adInfo=${formatAdInfo(adInfo)}, code=${error.code}, message=${error.message}`)
    toast(`onVideoPlayError: code=${error.code}, message=${error.message}`)
  }
}