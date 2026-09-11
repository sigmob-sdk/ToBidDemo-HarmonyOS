// entry/src/main/ets/ads/initialized/DemoPrivacyController.ets
import { ToBidCustomPrivacyController, TBType } from '@tobid/adsdk';
import { App } from '../../models/App';

/**
 * Demo 隐私控制器
 *
 * 将 Demo 设置页中「隐私与权限」分组的开关（允许获取系统位置、自定义经纬度、
 * 允许获取系统 OAID、自定义 OAID）传递给 SDK，使隐私开关对 SDK 实际生效。
 *
 * 使用 App.load() 实时读取配置，设置页保存后下次 start() 即可读到最新值。
 */
export class DemoPrivacyController extends ToBidCustomPrivacyController {
  private getOther() {
    return App.load().other;
  }

  /**
   * 是否允许 ToBidSDK 获取系统地理位置信息
   * 对应设置页「允许获取系统位置」开关
   */
  isCanUseLocation(): boolean {
    return this.getOther().isCanUseLocation ?? true;
  }

  /**
   * 媒体传入的地理位置信息（isCanUseLocation 返回 false 时生效）
   * 对应设置页「自定义纬度 / 自定义经度」
   */
  getLocation(): TBType.Location | undefined {
    const other = this.getOther();
    if (other.customLatitude !== undefined && other.customLongitude !== undefined) {
      return {
        latitude: other.customLatitude,
        longitude: other.customLongitude
      };
    }
    return undefined;
  }

  /**
   * 是否允许 ToBidSDK 获取系统 OAID
   * 对应设置页「允许获取系统 OAID」开关
   */
  isCanUseAppTrackingConsent(): boolean {
    return this.getOther().isCanUseOaid ?? true;
  }

  /**
   * 媒体传入的 OAID（isCanUseAppTrackingConsent 返回 false 时生效）
   * 对应设置页「自定义 OAID」
   */
  getDevOaid(): string | undefined {
    return this.getOther().customOaid;
  }
}