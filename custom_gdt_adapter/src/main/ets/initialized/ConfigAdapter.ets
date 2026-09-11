import { Logger } from '@sigmob/common'
import { TBError, TBCustomConfigAdapter, TBPrivacyConfig, TBSDKInitConfig, TBType } from '@tobid/adsdk'
import { GDTAdSDK, GDTAdSDKConfig, GDTGlobalSetting } from '@gdt/gdt-union-sdk'
import BuildProfile from '../../../../BuildProfile'
import { Constants } from '../acommon/Constants'

export class ConfigAdapter extends TBCustomConfigAdapter {
  /**
   * 隐私更新：对齐 iOS GDTSDKConfig.setPersonalizedState
   * 鸿蒙 API：GDTGlobalSetting.setPersonalizedAdEnabled(true/false)
   */
  adPrivacyUpdate(privacy: TBPrivacyConfig): void {
    let enabled = privacy.personalizedAdvertising !== TBType.PersonalizedAdvertising.off
    // iOS setPersonalizedState：Off→1，On→0；鸿蒙用正向 enabled 语义
    Logger.info(Constants.TAG,
      `privacy personalized=${privacy.personalizedAdvertising}, setPersonalizedAdEnabled=${enabled}`)
    GDTGlobalSetting.setPersonalizedAdEnabled(enabled)
    // 优量汇鸿蒙 SDK 无程序化推荐开关，仅打日志
    Logger.info(Constants.TAG,
      `privacy programmatic=${privacy.programmaticRecommend ?? true}, programmaticRecommend=unsupported(ohos gdt sdk)`)
  }

  initializedAdapter(config: TBSDKInitConfig): void {
    Logger.info(Constants.TAG, '>>> CUSTOM CHANNEL MARKER: ConfigAdapter.initializedAdapter');
    // 自定义渠道：appId 从 config.extra.appId 获取（TBSDKInitConfig 注释说明）
    // 标准渠道：appId 从 config.appID 获取
    let appId = config.custom ? (config.extra?.['appId'] as string ?? config.appID) : config.appID
    let initConfig: GDTAdSDKConfig = {
      appId: appId
    }
    Logger.info(Constants.TAG, `initializedAdapter appId=${appId}, custom=${config.custom}`);
    this.bridge.initializeAdapterBefore(this, initConfig)
    GDTAdSDK.init(config.context, initConfig)
    GDTAdSDK.start().then((result) => {
      if (result.code === 0) {
        this.bridge.initializeSuccessed(this)
      } else {
        this.bridge.initializeFailed(this, new TBError(result.code, result.msg))
      }
    }).catch((error: Error) => {
      this.bridge.initializeFailed(this, new TBError(-1, error.message))
    })
  }

  networkSdkVersion(): string {
    return GDTAdSDK.getSDKVersion()
  }

  adapterVersion(): string | undefined {
    return BuildProfile.HAR_VERSION
  }
}
