import {
  ICustomTemplateListener,
  TBNodeModel,
  TBCustomTemplateBridge,
  TBCustomTemplateParam,
  TBNativeAd
} from '@tobid/adsdk'
import { Logger } from '@sigmob/common'
import { App } from '../../models/App'
import { Constants } from '../../constants/Constants'
import { DemoCustomTemplate } from './DemoCustomTemplate'

/**
 * Demo 开发者自渲染监听
 *
 * - 开关「原转使用开发者自定义模板」开启：返回 Demo 层自定义模板（DemoCustomTemplate，布局已调整便于区分）；
 * - 开关关闭：聚合层不设置本监听器，SDK 直接使用内部原转模板（聚合层 custom_template=0，无「开发者自渲染」标识）。
 *
 * 开关在 App.other.useCustomNativeTemplate 配置，设置页「广告加载行为」分组可切换；
 * 模板在广告 load 时确定，开关变更后需重新加载广告生效。
 * 本类内保留开关判断作为防御：监听器在 load 时确定，展示时开关可能已变更。
 */
export class DemoCustomTemplateListener extends ICustomTemplateListener {

  customNativeAdViewWrapBuilder(
    nativeAd: TBNativeAd,
    bridge: TBCustomTemplateBridge,
    param: TBCustomTemplateParam
  ): TBNodeModel {
    const useCustomTemplate = App.load().other.useCustomNativeTemplate ?? false
    Logger.info(Constants.TAG,
      `DemoCustomTemplateListener: switch=${useCustomTemplate}, templateId=${param.templateId}, useCustomView=${nativeAd.strategy.element.options.useCustomView}, adnId=${nativeAd.adnId}`)
    if (!useCustomTemplate) {
      return super.customNativeAdViewWrapBuilder(nativeAd, bridge, param)
    }
    Logger.info(Constants.TAG, 'DemoCustomTemplateListener: use DemoCustomTemplate')
    const args: Record<string, Optional<Object>> = {}
    args['nativeAd'] = nativeAd
    args['bridge'] = bridge
    return {
      wrap: {
        wrap: wrapBuilder(wrapBuilderDemoTemplate),
        args: args
      }
    }
  }
}

@Builder
function wrapBuilderDemoTemplate(args: Record<string, Optional<Object>>) {
  DemoCustomTemplate({
    nativeAd: args.nativeAd as TBNativeAd,
    bridge: args.bridge as TBCustomTemplateBridge
  })
}
