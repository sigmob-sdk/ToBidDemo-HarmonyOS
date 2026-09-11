import {
  TBCustomNativeAdAdapter,
  TBAdapterExtra,
  TBHeaderBiddingData,
  TBMediationNativeAd,
  TBParameter,
  TBType
} from '@tobid/adsdk';
import {
  GDTAdSDK, GDTAdLoadConfig, GDTNativeAd, GDTManualAd, GDTAdSize
} from '@gdt/gdt-union-sdk';
import { Logger } from '@sigmob/common';
import { Helper } from '../acommon/Helper';
import { Constants } from '../acommon/Constants';
import { GDTNativeAdWrapper, GDTManualAdWrapper } from '../acommon/GDTAdModels';
import {
  GDTNativeAdListener,
  GDTManualAdListener,
  GDTNativeAdInteractionListener,
  GDTNativeAdVideoListener,
  GDTManualAdInteractionListener,
  GDTManualAdVideoListener
} from './Listener';

export class NativeAdAdapter extends TBCustomNativeAdAdapter {
  private parameter: TBParameter | undefined;

  async biddingWithParams(params: TBParameter): Promise<TBHeaderBiddingData> {
    return Helper.biddingWithParams(params)
  }

  loadAd(parameter: TBParameter): void {
    Logger.info(Constants.TAG, '>>> CUSTOM CHANNEL MARKER: NativeAdAdapter.loadAd');
    this.parameter = parameter;

    let adNum = this.bridge.request().adCount ?? 1;
    // 模板自适应：宽/高为 0 时用 SDK 常量，避免模版主内容区域高度塌缩
    let adWidth = parameter.adSize.width > 0 ? parameter.adSize.width : GDTAdSize.FULL_WIDTH;
    let adHeight = parameter.adSize.height > 0 ? parameter.adSize.height : GDTAdSize.AUTO_HEIGHT;
    let config: GDTAdLoadConfig = {
      posId: parameter.placementId,
      count: adNum,
      adSize: new GDTAdSize(adWidth, adHeight)
    };
    if (parameter.isHeaderBidding && parameter.bidType == TBType.BidType.s2s && parameter.hbResponse) {
      config.token = parameter.hbResponse.response_str;
    }

    let loader = GDTAdSDK.getAdLoader();
    let templateType = parameter.element?.templateType;

    if (templateType === '0') {
      // 模板渲染
      loader.loadNativeAd(config, new GDTNativeAdListener(new WeakRef(this)));
    } else {
      // 自渲染
      loader.loadManualAd(config, new GDTManualAdListener(new WeakRef(this)));
    }
  }

  handleNativeAdLoad(ads: Array<GDTNativeAd>): void {
    if (!ads || ads.length === 0) {
      this.onError(-1, 'native ads is empty');
      return;
    }
    let wrappedAds: TBMediationNativeAd[] = [];
    if (this.parameter?.isHeaderBidding) {
      let firstAd = ads[0];
      let extra: TBAdapterExtra = {
        transId: `${firstAd.getEcpm()}`,
        ecpm: `${firstAd.getEcpm()}`
      };
      this.bridge.onAdRequstSuccess(this, extra);
    }
    let adapterRef = new WeakRef(this);
    let videoOptions = Helper.videoOptions(this.parameter)
    for (let ad of ads) {
      ad.setVideoOptions(videoOptions)
      ad.setInteractionListener(new GDTNativeAdInteractionListener(adapterRef, ad));
      ad.setVideoStateListener(new GDTNativeAdVideoListener(adapterRef, ad));
      wrappedAds.push(new GDTNativeAdWrapper(ad, TBType.NativeType.feedAd, {
        onSuccess: (): void => {
          let adapter = adapterRef.deref();
          if (!adapter) {
            return;
          }
          adapter.bridge.onRenderSuccess(adapter, ad, {});
        },
        onFail: (code: number, message: string): void => {
          let adapter = adapterRef.deref();
          if (!adapter) {
            return;
          }
          adapter.bridge.onRenderFail(adapter, ad, Helper.parseError(code, message));
        }
      }));
    }

    this.bridge.onAdDidLoad(this, wrappedAds);
  }

  handleManualAdLoad(ads: Array<GDTManualAd>): void {
    if (!ads || ads.length === 0) {
      this.onError(-1, 'manual ads is empty');
      return;
    }
    let wrappedAds: TBMediationNativeAd[] = [];
    let adapterRef = new WeakRef(this);
    let videoOptions = Helper.videoOptions(this.parameter)
    for (let ad of ads) {
      ad.setVideoOptions(videoOptions)
      ad.setInteractionListener(new GDTManualAdInteractionListener(adapterRef, ad));
      ad.setVideoStateListener(new GDTManualAdVideoListener(adapterRef, ad));
      wrappedAds.push(new GDTManualAdWrapper(ad, TBType.NativeType.feedAd));
    }

    if (this.parameter?.isHeaderBidding) {
      let firstAd = ads[0];
      let extra: TBAdapterExtra = {
        transId: `${firstAd.getEcpm()}`,
        ecpm: `${firstAd.getEcpm()}`
      };
      this.bridge.onAdRequstSuccess(this, extra);
    }

    this.bridge.onAdDidLoad(this, wrappedAds);
  }


  onError(code: number, message: string): void {
    this.bridge.onAdDidLoadError(this, Helper.parseError(code, message));
  }

  destory(): void {
  }

  getShowNetworkInfo(): Record<string, Object> {
    return Helper.networkOptions(this.parameter!);
  }
}
