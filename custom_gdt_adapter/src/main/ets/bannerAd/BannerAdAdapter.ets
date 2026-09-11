import {
  TBCustomBannerAdAdapter,
  TBAdapterExtra,
  TBHeaderBiddingData,
  TBParameter,
  TBType
} from '@tobid/adsdk';
import {
  GDTAdSDK, GDTAdLoadConfig, GDTBannerAd, GDTAdSize
} from '@gdt/gdt-union-sdk';
import { Logger } from '@sigmob/common';
import { Helper } from '../acommon/Helper';
import { Constants } from '../acommon/Constants';
import { GDTBannerNativeAd } from '../acommon/GDTAdModels';
import { GDTBannerAdListener, GDTBannerAdInteractionListener } from './Listener';

export class BannerAdAdapter extends TBCustomBannerAdAdapter {
  private parameter: TBParameter | undefined;
  private onAdLoad: boolean = false;
  private bannerAd: GDTBannerAd | undefined;

  async biddingWithParams(params: TBParameter): Promise<TBHeaderBiddingData> {
    return Helper.biddingWithParams(params)
  }

  loadAd(parameter: TBParameter): void {
    Logger.info(Constants.TAG, '>>> CUSTOM CHANNEL MARKER: BannerAdAdapter.loadAd');
    this.parameter = parameter;
    this.onAdLoad = false;

    let adNum = this.bridge.request().adCount ?? 1;
    let adWidth = parameter.adSize.width > 0 ? parameter.adSize.width : GDTAdSize.FULL_WIDTH;
    let adHeight = parameter.adSize.height > 0 ? parameter.adSize.height : GDTAdSize.AUTO_HEIGHT;
    let config: GDTAdLoadConfig = {
      posId: parameter.placementId,
      adSize: new GDTAdSize(adWidth, adHeight),
      count: adNum
    };
    if (parameter.isHeaderBidding && parameter.bidType == TBType.BidType.s2s && parameter.hbResponse) {
      config.token = parameter.hbResponse.response_str;
    }

    GDTAdSDK.getAdLoader().loadBannerAd(config, new GDTBannerAdListener(new WeakRef(this)));
  }

  handleBannerAdLoad(ad: GDTBannerAd): void {
    this.bannerAd = ad;
    ad.setVideoOptions(Helper.videoOptions(this.parameter))
    ad.setInteractionListener(new GDTBannerAdInteractionListener(new WeakRef(this), ad));

    if (this.parameter?.isHeaderBidding) {
      let extra: TBAdapterExtra = {
        transId: `${ad.getEcpm()}`,
        ecpm: `${ad.getEcpm()}`
      };
      this.bridge.onAdRequstSuccess(this, extra);
    }

    this.onAdLoad = true;
    let nativeAd = new GDTBannerNativeAd(ad);
    this.bridge.onAdDidLoad(this, [nativeAd]);
  }


  destory(): void {
    this.bannerAd?.destroy();
    this.bannerAd = undefined;
    this.onAdLoad = false;
  }

  onError(code: number, message: string): void {
    this.onAdLoad = false;
    this.bridge.onAdDidLoadError(this, Helper.parseError(code, message));
  }

  getShowNetworkInfo(): Record<string, Object> {
    return Helper.networkOptions(this.parameter!);
  }
}
