import { GDTAdLoadListener, GDTInteractionListener, GDTBannerAd, GDTError } from '@gdt/gdt-union-sdk';
import { Logger } from '@sigmob/common';
import { Constants } from '../acommon/Constants';
import { BannerAdAdapter } from './BannerAdAdapter';

export class GDTBannerAdListener implements GDTAdLoadListener<GDTBannerAd> {
  private adapterRef: WeakRef<BannerAdAdapter>;

  constructor(adapterRef: WeakRef<BannerAdAdapter>) {
    this.adapterRef = adapterRef;
  }

  onError(err: GDTError): void {
    let adapter = this.adapterRef.deref();
    if (!adapter) return;
    adapter.onError(err.code, err.message);
  }

  onAdLoad(ad: GDTBannerAd): void {
    let adapter = this.adapterRef.deref();
    if (!adapter) return;
    adapter.handleBannerAdLoad(ad);
  }
}

export class GDTBannerAdInteractionListener implements GDTInteractionListener {
  private adapterRef: WeakRef<BannerAdAdapter>;
  private ad: GDTBannerAd;

  constructor(adapterRef: WeakRef<BannerAdAdapter>, ad: GDTBannerAd) {
    this.adapterRef = adapterRef;
    this.ad = ad;
  }

  onAdExposure(): void {
    Logger.debug(Constants.TAG, 'GDTBannerAdInteractionListener.onAdExposure');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdShow(adapter, this.ad);
    }
  }

  onAdClick(): void {
    Logger.debug(Constants.TAG, 'GDTBannerAdInteractionListener.onAdClick');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdClick(adapter, this.ad);
    }
  }

  onAdClose(): void {
    Logger.debug(Constants.TAG, 'GDTBannerAdInteractionListener.onAdClose');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdClose(adapter, this.ad);
    }
  }

  onError(error: GDTError): void {
    // Banner bridge 没有 onAdShowError，忽略展示阶段的错误回调
  }
}
