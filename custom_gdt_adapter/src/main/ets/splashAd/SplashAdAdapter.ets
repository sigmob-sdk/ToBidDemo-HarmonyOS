import {
  TBCustomSplashAdAdapter,
  TBAdapterExtra,
  TBHeaderBiddingData,
  TBParameter,
  TBType,
  SplashBottomViewHelper
} from '@tobid/adsdk';
import {
  GDTAdSDK,
  GDTAdLoadConfig,
  GDTSplashAd,
  GDTAdSize
} from '@gdt/gdt-union-sdk';
import { DisplayUtil } from '@sigmob/common';
import { Logger } from '@sigmob/common';
import { Helper } from '../acommon/Helper';
import { Constants } from '../acommon/Constants';
import { GDTSplashAdListener, GDTSplashAdInteractionListener } from './Listener';

export class SplashAdAdapter extends TBCustomSplashAdAdapter {
  private parameter: TBParameter | undefined;
  private onAdLoad: boolean = false;
  private splashAd: GDTSplashAd | undefined;

  isAdReady(): boolean {
    return this.onAdLoad && this.splashAd !== undefined;
  }

  async biddingWithParams(params: TBParameter): Promise<TBHeaderBiddingData> {
    return Helper.biddingWithParams(params)
  }

  loadAd(parameter: TBParameter): void {
    Logger.info(Constants.TAG, '>>> CUSTOM CHANNEL MARKER: SplashAdAdapter.loadAd');
    this.parameter = parameter;
    this.onAdLoad = false;

    let request = this.bridge.request();
    let adWidth = request.adWidth ?? DisplayUtil.cwidth();
    let adHeight = SplashBottomViewHelper.resolveAcceptHeight(parameter, request.adHeight);
    let config: GDTAdLoadConfig = {
      posId: parameter.placementId,
      adSize: new GDTAdSize(adWidth, adHeight)
    };
    if (parameter.isHeaderBidding && parameter.bidType == TBType.BidType.s2s && parameter.hbResponse) {
      config.token = parameter.hbResponse.response_str;
    }

    GDTAdSDK.getAdLoader().loadSplashAd(config, new GDTSplashAdListener(new WeakRef(this)));
  }

  handleSplashAdLoad(ad: GDTSplashAd): void {
    this.splashAd = ad;
    ad.setInteractionListener(new GDTSplashAdInteractionListener(new WeakRef(this)));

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
    if (!this.splashAd) {
      return;
    }
    this.splashAd.setVideoOptions(Helper.videoOptions(parameter))
    let bottomController = SplashBottomViewHelper.getBottomNodeController(parameter);
    if (bottomController) {
      this.splashAd.show(parameter.context.windowStage, bottomController);
      return;
    }
    this.splashAd.show(parameter.context.windowStage);
  }

  onError(code: number, message: string): void {
    this.onAdLoad = false;
    this.bridge.onAdDidLoadError(this, Helper.parseError(code, message));
  }

  destory(): void {
    SplashBottomViewHelper.clear();
    this.splashAd = undefined;
    this.onAdLoad = false;
  }

  getShowNetworkInfo(): Record<string, Object> {
    return Helper.networkOptions(this.parameter!);
  }
}
