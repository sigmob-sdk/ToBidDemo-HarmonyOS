import { GDTAdLoadListener, GDTInteractionListener, GDTVideoStateListener, GDTRewardAd, GDTError } from '@gdt/gdt-union-sdk';
import { Logger } from '@sigmob/common';
import { Constants } from '../acommon/Constants';
import { Helper } from '../acommon/Helper';
import { TBReward } from '@tobid/adsdk';
import { RewardVideoAdAdapter } from './RewardVideoAdAdapter';

export class GDTRewardAdListener implements GDTAdLoadListener<GDTRewardAd> {
  private adapterRef: WeakRef<RewardVideoAdAdapter>;

  constructor(adapterRef: WeakRef<RewardVideoAdAdapter>) {
    this.adapterRef = adapterRef;
  }

  onError(err: GDTError): void {
    let adapter = this.adapterRef.deref();
    if (!adapter) return;
    adapter.onError(err.code, err.message);
  }

  onAdLoad(ad: GDTRewardAd): void {
    let adapter = this.adapterRef.deref();
    if (!adapter) return;
    adapter.handleRewardAdLoad(ad);
  }
}

export class GDTRewardAdInteractionListener implements GDTInteractionListener {
  private adapterRef: WeakRef<RewardVideoAdAdapter>;

  constructor(adapterRef: WeakRef<RewardVideoAdAdapter>) {
    this.adapterRef = adapterRef;
  }

  onAdExposure(): void {
    Logger.debug(Constants.TAG, 'GDTRewardAdInteractionListener.onAdExposure');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdShow(adapter);
    }
  }

  onAdClick(): void {
    Logger.debug(Constants.TAG, 'GDTRewardAdInteractionListener.onAdClick');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdClick(adapter);
    }
  }

  onAdClose(): void {
    Logger.debug(Constants.TAG, 'GDTRewardAdInteractionListener.onAdClose');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdClose(adapter);
    }
  }

  onError(error: GDTError): void {
    Logger.error(Constants.TAG, `GDTRewardAdInteractionListener.onError: code = ${error.code}, message = ${error.message}`);
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdShowError(adapter, Helper.parseError(error.code, error.message));
    }
  }

  onReward(map: Map<string, string>): void {
    Logger.debug(Constants.TAG, 'GDTRewardAdInteractionListener.onReward');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onRewardArrived(adapter, new TBReward(true));
    }
  }
}

export class GDTRewardAdVideoListener implements GDTVideoStateListener {
  private adapterRef: WeakRef<RewardVideoAdAdapter>;

  constructor(adapterRef: WeakRef<RewardVideoAdAdapter>) {
    this.adapterRef = adapterRef;
  }

  onVideoStart(): void {
    Logger.debug(Constants.TAG, 'GDTRewardAdVideoListener.onVideoStart');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.videoBridge.onVideoPlayStart(adapter);
    }
  }

  onVideoComplete(): void {
    Logger.debug(Constants.TAG, 'GDTRewardAdVideoListener.onVideoComplete');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.videoBridge.onVideoAdComplete(adapter);
    }
  }

  onVideoError(err: GDTError): void {
    Logger.error(Constants.TAG, `GDTRewardAdVideoListener.onVideoError: code = ${err.code}, message = ${err.message}`);
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.videoBridge.onVideoPlayError(adapter, Helper.parseError(err.code, err.message));
    }
  }
}
