import { AdNetworkListener, TBAdInfo } from '@tobid/adsdk';
import { BusinessError } from '@kit.BasicServicesKit';
import { Logger } from '@sigmob/common';
import { Constants } from '../../constants/Constants';
import { formatAdInfo } from '../../utils/AdInfoUtils';

export class IAdNetworkListener implements AdNetworkListener<Object>  {
  adNetworkBiddingStart(instance: Object, adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `adNetworkBiddingStart: adInfo=${formatAdInfo(adInfo)}` )
  }

  adNetworkBiddingSuccess(instance: Object, adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `adNetworkBiddingSuccess: adInfo=${formatAdInfo(adInfo)}` )
  }

  adNetworkBiddingFailed(instance: Object, adInfo: TBAdInfo, error: BusinessError<void>): void {
    Logger.debug(Constants.TAG, `adNetworkBiddingFailed: adInfo=${formatAdInfo(adInfo)}` )
  }

  adNetworkDidLoadStart(instance: Object, adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `adNetworkDidLoadStart: adInfo=${formatAdInfo(adInfo)}` )
  }

  adNetworkDidLoadSuccess(instance: Object, adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `adNetworkDidLoadSuccess: adInfo=${formatAdInfo(adInfo)}` )
  }

  adNetworkDidLoadFailed(instance: Object, adInfo: TBAdInfo, error: BusinessError<void>): void {
    Logger.debug(Constants.TAG, `adNetworkDidLoadFailed: adInfo=${formatAdInfo(adInfo)}` )
  }


}