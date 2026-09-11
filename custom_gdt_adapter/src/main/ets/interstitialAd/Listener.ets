import { GDTAdLoadListener, GDTInteractionListener, GDTInterstitialAd, GDTError } from '@gdt/gdt-union-sdk';
import { Logger } from '@sigmob/common';
import { Constants } from '../acommon/Constants';
import { Helper } from '../acommon/Helper';
import { InterstitialAdAdapter } from './InterstitialAdAdapter';

export class GDTInterstitialAdListener implements GDTAdLoadListener<GDTInterstitialAd> {
  private adapterRef: WeakRef<InterstitialAdAdapter>;

  constructor(adapterRef: WeakRef<InterstitialAdAdapter>) {
    this.adapterRef = adapterRef;
  }

  onError(err: GDTError): void {
    let adapter = this.adapterRef.deref();
    if (!adapter) return;
    adapter.onError(err.code, err.message);
  }

  onAdLoad(ad: GDTInterstitialAd): void {
    let adapter = this.adapterRef.deref();
    if (!adapter) return;
    adapter.handleInterstitialAdLoad(ad);
  }
}

export class GDTInterstitialAdInteractionListener implements GDTInteractionListener {
  private adapterRef: WeakRef<InterstitialAdAdapter>;

  constructor(adapterRef: WeakRef<InterstitialAdAdapter>) {
    this.adapterRef = adapterRef;
  }

  onAdExposure(): void {
    Logger.debug(Constants.TAG, 'GDTInterstitialAdInteractionListener.onAdExposure');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdShow(adapter);
    }
  }

  onAdClick(): void {
    Logger.debug(Constants.TAG, 'GDTInterstitialAdInteractionListener.onAdClick');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdClick(adapter);
    }
  }

  onAdClose(): void {
    Logger.debug(Constants.TAG, 'GDTInterstitialAdInteractionListener.onAdClose');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdClose(adapter);
    }
  }

  onError(error: GDTError): void {
    Logger.error(Constants.TAG, `GDTInterstitialAdInteractionListener.onError: code = ${error.code}, message = ${error.message}`);
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdShowError(adapter, Helper.parseError(error.code, error.message));
    }
  }
}
