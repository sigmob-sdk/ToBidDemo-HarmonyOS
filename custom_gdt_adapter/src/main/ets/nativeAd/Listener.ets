import {
  GDTMultiAdLoadListener,
  GDTInteractionListener,
  GDTVideoStateListener,
  GDTNativeAd,
  GDTManualAd,
  GDTError
} from '@gdt/gdt-union-sdk';
import { Logger } from '@sigmob/common';
import { Constants } from '../acommon/Constants';
import { Helper } from '../acommon/Helper';
import { NativeAdAdapter } from './NativeAdAdapter';

export class GDTNativeAdListener implements GDTMultiAdLoadListener<GDTNativeAd> {
  private adapterRef: WeakRef<NativeAdAdapter>;

  constructor(adapterRef: WeakRef<NativeAdAdapter>) {
    this.adapterRef = adapterRef;
  }

  onError(err: GDTError): void {
    let adapter = this.adapterRef.deref();
    if (!adapter) return;
    adapter.onError(err.code, err.message);
  }

  onAdLoad(ads: Array<GDTNativeAd>): void {
    let adapter = this.adapterRef.deref();
    if (!adapter) return;
    adapter.handleNativeAdLoad(ads);
  }
}

export class GDTManualAdListener implements GDTMultiAdLoadListener<GDTManualAd> {
  private adapterRef: WeakRef<NativeAdAdapter>;

  constructor(adapterRef: WeakRef<NativeAdAdapter>) {
    this.adapterRef = adapterRef;
  }

  onError(err: GDTError): void {
    let adapter = this.adapterRef.deref();
    if (!adapter) return;
    adapter.onError(err.code, err.message);
  }

  onAdLoad(ads: Array<GDTManualAd>): void {
    let adapter = this.adapterRef.deref();
    if (!adapter) return;
    adapter.handleManualAdLoad(ads);
  }
}

export class GDTNativeAdInteractionListener implements GDTInteractionListener {
  private adapterRef: WeakRef<NativeAdAdapter>;
  private ad: GDTNativeAd;

  constructor(adapterRef: WeakRef<NativeAdAdapter>, ad: GDTNativeAd) {
    this.adapterRef = adapterRef;
    this.ad = ad;
  }

  onAdExposure(): void {
    Logger.debug(Constants.TAG, 'GDTNativeAdInteractionListener.onAdExposure');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdShow(adapter, this.ad);
    }
  }

  onAdClick(): void {
    Logger.debug(Constants.TAG, 'GDTNativeAdInteractionListener.onAdClick');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdClick(adapter, this.ad);
    }
  }

  onAdClose(): void {
    Logger.debug(Constants.TAG, 'GDTNativeAdInteractionListener.onAdClose');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdClose(adapter, this.ad);
    }
  }

  onError(error: GDTError): void {
    // Native bridge 没有 onAdShowError，忽略展示阶段的错误回调
  }
}

export class GDTNativeAdVideoListener implements GDTVideoStateListener {
  private adapterRef: WeakRef<NativeAdAdapter>;
  private ad: GDTNativeAd;

  constructor(adapterRef: WeakRef<NativeAdAdapter>, ad: GDTNativeAd) {
    this.adapterRef = adapterRef;
    this.ad = ad;
  }

  onVideoStart(): void {
    Logger.debug(Constants.TAG, 'GDTNativeAdVideoListener.onVideoStart');
    let adapter = this.adapterRef.deref();
    if (adapter?.videoBridge) {
      adapter.videoBridge.onVideoPlayStart(adapter, this.ad);
    }
  }

  onVideoComplete(): void {
    Logger.debug(Constants.TAG, 'GDTNativeAdVideoListener.onVideoComplete');
    let adapter = this.adapterRef.deref();
    if (adapter?.videoBridge) {
      adapter.videoBridge.onVideoAdComplete(adapter, this.ad);
    }
  }

  onVideoError(err: GDTError): void {
    Logger.error(Constants.TAG, `GDTNativeAdVideoListener.onVideoError: code = ${err.code}, message = ${err.message}`);
    let adapter = this.adapterRef.deref();
    if (adapter?.videoBridge) {
      adapter.videoBridge.onVideoPlayError(adapter, Helper.parseError(err.code, err.message), this.ad);
    }
  }
}

export class GDTManualAdInteractionListener implements GDTInteractionListener {
  private adapterRef: WeakRef<NativeAdAdapter>;
  private ad: GDTManualAd;

  constructor(adapterRef: WeakRef<NativeAdAdapter>, ad: GDTManualAd) {
    this.adapterRef = adapterRef;
    this.ad = ad;
  }

  onAdExposure(): void {
    Logger.debug(Constants.TAG, 'GDTManualAdInteractionListener.onAdExposure');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdShow(adapter, this.ad);
    }
  }

  onAdClick(): void {
    Logger.debug(Constants.TAG, 'GDTManualAdInteractionListener.onAdClick');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdClick(adapter, this.ad);
    }
  }

  onAdClose(): void {
    Logger.debug(Constants.TAG, 'GDTManualAdInteractionListener.onAdClose');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdClose(adapter, this.ad);
    }
  }

  onError(error: GDTError): void {
    // Native bridge 没有 onAdShowError，忽略展示阶段的错误回调
  }
}

export class GDTManualAdVideoListener implements GDTVideoStateListener {
  private adapterRef: WeakRef<NativeAdAdapter>;
  private ad: GDTManualAd;

  constructor(adapterRef: WeakRef<NativeAdAdapter>, ad: GDTManualAd) {
    this.adapterRef = adapterRef;
    this.ad = ad;
  }

  onVideoStart(): void {
    Logger.debug(Constants.TAG, 'GDTManualAdVideoListener.onVideoStart');
    let adapter = this.adapterRef.deref();
    if (adapter?.videoBridge) {
      adapter.videoBridge.onVideoPlayStart(adapter, this.ad);
    }
  }

  onVideoComplete(): void {
    Logger.debug(Constants.TAG, 'GDTManualAdVideoListener.onVideoComplete');
    let adapter = this.adapterRef.deref();
    if (adapter?.videoBridge) {
      adapter.videoBridge.onVideoAdComplete(adapter, this.ad);
    }
  }

  onVideoError(err: GDTError): void {
    Logger.error(Constants.TAG, `GDTManualAdVideoListener.onVideoError: code = ${err.code}, message = ${err.message}`);
    let adapter = this.adapterRef.deref();
    if (adapter?.videoBridge) {
      adapter.videoBridge.onVideoPlayError(adapter, Helper.parseError(err.code, err.message), this.ad);
    }
  }
}
