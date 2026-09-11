import {
  TBCustomInterstitialAdAdapter,
  TBAdapterExtra,
  TBHeaderBiddingData,
  TBParameter,
  TBType
} from '@tobid/adsdk';
import {
  GDTAdSDK,
  GDTAdLoadConfig,
  GDTInterstitialAd
} from '@gdt/gdt-union-sdk';
import { Logger } from '@sigmob/common';
import { Helper } from '../acommon/Helper';
import { Constants } from '../acommon/Constants';
import { GDTInterstitialAdListener, GDTInterstitialAdInteractionListener } from './Listener';

export class InterstitialAdAdapter extends TBCustomInterstitialAdAdapter {
  private parameter: TBParameter | undefined;
  private onAdLoad: boolean = false;
  private interstitialAd: GDTInterstitialAd | undefined;

  isAdReady(): boolean {
    return this.onAdLoad && this.interstitialAd !== undefined;
  }

  async biddingWithParams(params: TBParameter): Promise<TBHeaderBiddingData> {
    return Helper.biddingWithParams(params)
  }

  loadAd(parameter: TBParameter): void {
    Logger.info(Constants.TAG, '>>> CUSTOM CHANNEL MARKER: InterstitialAdAdapter.loadAd');
    this.parameter = parameter;
    this.onAdLoad = false;

    let config: GDTAdLoadConfig = {
      posId: parameter.placementId
    };
    if (parameter.isHeaderBidding && parameter.bidType == TBType.BidType.s2s && parameter.hbResponse) {
      config.token = parameter.hbResponse.response_str;
    }

    GDTAdSDK.getAdLoader().loadInterstitialAd(config, new GDTInterstitialAdListener(new WeakRef(this)));
  }

  handleInterstitialAdLoad(ad: GDTInterstitialAd): void {
    this.interstitialAd = ad;
    ad.setInteractionListener(new GDTInterstitialAdInteractionListener(new WeakRef(this)));

    if (this.parameter?.isHeaderBidding) {
      let extra: TBAdapterExtra = {
        transId: `${ad.getEcpm()}`,
        ecpm: `${ad.getEcpm()}`
      };
      this.bridge.onAdRequstSuccess(this, extra);
    }

    this.onAdLoad = true;
    this.bridge.onAdDidLoad(this);
  }


  showAd(parameter: TBParameter): void {
    this.onAdLoad = false;
    if (!this.interstitialAd) {
      return
    }
    this.interstitialAd.setVideoOptions(Helper.videoOptions(parameter))
    this.interstitialAd.show(parameter.context.windowStage);
  }

  onError(code: number, message: string): void {
    this.onAdLoad = false;
    this.bridge.onAdDidLoadError(this, Helper.parseError(code, message));
  }

  destory(): void {
    this.interstitialAd = undefined;
    this.onAdLoad = false;
  }

  getShowNetworkInfo(): Record<string, Object> {
    return Helper.networkOptions(this.parameter!);
  }
}
