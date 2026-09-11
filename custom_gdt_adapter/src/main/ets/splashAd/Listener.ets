import { GDTAdLoadListener, GDTInteractionListener, GDTSplashAd, GDTError } from '@gdt/gdt-union-sdk';
import { Logger } from '@sigmob/common';
import { Constants } from '../acommon/Constants';
import { Helper } from '../acommon/Helper';
import { SplashAdAdapter } from './SplashAdAdapter';

export class GDTSplashAdListener implements GDTAdLoadListener<GDTSplashAd> {
  private adapterRef: WeakRef<SplashAdAdapter>;

  constructor(adapterRef: WeakRef<SplashAdAdapter>) {
    this.adapterRef = adapterRef;
  }

  onError(err: GDTError): void {
    let adapter = this.adapterRef.deref();
    if (!adapter) return;
    adapter.onError(err.code, err.message);
  }

  onAdLoad(ad: GDTSplashAd): void {
    let adapter = this.adapterRef.deref();
    if (!adapter) return;
    adapter.handleSplashAdLoad(ad);
  }
}

export class GDTSplashAdInteractionListener implements GDTInteractionListener {
  private adapterRef: WeakRef<SplashAdAdapter>;

  constructor(adapterRef: WeakRef<SplashAdAdapter>) {
    this.adapterRef = adapterRef;
  }

  onAdExposure(): void {
    Logger.debug(Constants.TAG, 'GDTSplashAdInteractionListener.onAdExposure');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdShow(adapter);
    }
  }

  onAdClick(): void {
    Logger.debug(Constants.TAG, 'GDTSplashAdInteractionListener.onAdClick');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdClick(adapter);
    }
  }

  onAdClose(): void {
    Logger.debug(Constants.TAG, 'GDTSplashAdInteractionListener.onAdClose');
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdClose(adapter);
    }
  }

  onError(error: GDTError): void {
    Logger.error(Constants.TAG, `GDTSplashAdInteractionListener.onError: code = ${error.code}, message = ${error.message}`);
    let adapter = this.adapterRef.deref();
    if (adapter) {
      adapter.bridge.onAdShowError(adapter, Helper.parseError(error.code, error.message));
    }
  }
}
