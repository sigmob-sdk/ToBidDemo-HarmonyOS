import {
  TBCustomRewardVideoAdAdapter,
  TBAdapterExtra,
  TBHeaderBiddingData,
  TBParameter,
  TBType
} from '@tobid/adsdk';
import { Logger } from '@sigmob/common';
import {
  GDTAdSDK, GDTAdLoadConfig, GDTRewardAd
} from '@gdt/gdt-union-sdk';
import { Constants } from '../acommon/Constants';
import { Helper } from '../acommon/Helper';
import { GDTRewardAdListener, GDTRewardAdInteractionListener, GDTRewardAdVideoListener } from './Listener';

export class RewardVideoAdAdapter extends TBCustomRewardVideoAdAdapter {
  private parameter: TBParameter | undefined;
  private onAdLoad: boolean = false;
  private rewardAd: GDTRewardAd | undefined;

  isAdReady(): boolean {
    return this.onAdLoad && this.rewardAd !== undefined;
  }

  async biddingWithParams(params: TBParameter): Promise<TBHeaderBiddingData> {
    return Helper.biddingWithParams(params)
  }

  loadAd(parameter: TBParameter): void {
    Logger.info(Constants.TAG, '>>> CUSTOM CHANNEL MARKER: RewardVideoAdAdapter.loadAd');
    this.parameter = parameter;
    this.onAdLoad = false;
    let config: GDTAdLoadConfig = {
      posId: parameter.placementId
    };
    if (parameter.isHeaderBidding && parameter.bidType == TBType.BidType.s2s && parameter.hbResponse) {
      config.token = parameter.hbResponse.response_str;
    }

    GDTAdSDK.getAdLoader().loadRewardAd(config, new GDTRewardAdListener(new WeakRef(this)));
  }

  handleRewardAdLoad(ad: GDTRewardAd): void {
    this.rewardAd = ad;
    const adRequest = this.bridge.request()
    const extraInfo = JSON.stringify(adRequest.options ?? {})
    ad.setSsvOption({
      userId: adRequest.userId ?? '',
      extraInfo: extraInfo
    })
    Logger.debug(Constants.TAG,
      `RewardVideoAdAdapter.setSsvOption: userId=${adRequest.userId ?? ''}, extraInfo=${extraInfo}`)
    ad.setInteractionListener(new GDTRewardAdInteractionListener(new WeakRef(this)));
    ad.setVideoStateListener(new GDTRewardAdVideoListener(new WeakRef(this)));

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
    if (!this.rewardAd) {
      return
    }
    this.rewardAd.setVideoOptions(Helper.videoOptions(parameter))
    this.rewardAd.show(parameter.context.windowStage);
  }

  onError(code: number, message: string): void {
    this.onAdLoad = false;
    this.bridge.onAdDidLoadError(this, Helper.parseError(code, message));
  }

  destory(): void {
    this.rewardAd = undefined;
    this.onAdLoad = false;
  }

  getShowNetworkInfo(): Record<string, Object> {
    return Helper.networkOptions(this.parameter!);
  }
}
