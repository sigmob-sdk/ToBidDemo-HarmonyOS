import { TBCustomPrivacyController, TBType } from '@tobid/adsdk'

export  class CustomPrivacyController extends TBCustomPrivacyController {

  isCanUseLocation(): boolean {
    return false
  }

  getLocation(): TBType.Location {
    return {}
  }

  isCanUseAppTrackingConsent(): boolean {
    return false
  }

  getDevOaid(): string | undefined {
    return undefined
  }

  isCanUseWifiState(): boolean {
    return false
  }

  getMacAddress(): string | undefined {
    return undefined
  }

}