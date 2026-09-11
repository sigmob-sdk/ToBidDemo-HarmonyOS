import { Logger, sigcommon } from '@sigmob/common';
import { ZPRowConfig, ZPRowMode } from '../tools/from/ZPForm';
import { BusinessError } from '@kit.BasicServicesKit';
import { GlobalContext } from '../utils/GlobalContext';
import { Constants } from '../constants/Constants';
import { RouterParam } from '../constants/Types';
import { ToBidAdSDK } from '@tobid/adsdk';

export class HomeViewModel {
  getSessionDatas(): ZPRowConfig[] {
    let items: ZPRowConfig[] = [];
    items.push(
      new ZPRowConfig()
        .icon($r('app.media.icon_ad'))
        .title('开屏广告')
        .value('SplashAdPage')
    );
    items.push(
      new ZPRowConfig()
        .icon($r('app.media.icon_ad'))
        .title('激励视频广告')
        .value('RewardVideoAdPage')
    );
    items.push(
      new ZPRowConfig()
        .icon($r('app.media.icon_ad'))
        .title('插屏广告')
        .value('InterstitialPage')
    );
    items.push(
      new ZPRowConfig()
        .icon($r('app.media.icon_ad'))
        .title('原生广告示例')
        .value('NativeAdPage')
    );
    items.push(
      new ZPRowConfig()
        .icon($r('app.media.icon_ad'))
        .title('Banner广告示例')
        .value('BannerAdPage')
    );
    items.push(
      new ZPRowConfig()
        .tag(-1)
        .mode(ZPRowMode.Text)
        .value(ToBidAdSDK.sdkVersion())
        .icon($r('app.media.icon_sdk'))
        .title('聚合SDK版本')
    );

    items.push(
      new ZPRowConfig()
        .tag(-1)
        .mode(ZPRowMode.Text)
        .value(sigcommon.sdkVersion())
        .icon($r('app.media.icon_sdk'))
        .title('Common版本')
    );
    return items;
  }

  itemClick(row: ZPRowConfig): void {
    if (row.getTag() == -1) {
      return
    }
    if (typeof (row.getValue()) !== 'string') {
      return
    }
    let name = row.getValue() as string
    let title = row.getTitle() as string
    Logger.info(Constants.TAG, `itemClick: name=${name}, title=${title}`)
    let param: RouterParam = {
      title: title
    }
    let pathStack = GlobalContext.getContext().get<NavPathStack>(Constants.NavPathStack)
    Logger.info(Constants.TAG, `itemClick: pathStack=${pathStack ? 'exists' : 'null'}`)
    pathStack.pushDestinationByName(name, param).then(() => {
      Logger.info(Constants.TAG, `itemClick: pushDestinationByName success for ${name}`)
    }).catch((error: BusinessError) => {
      Logger.error(Constants.TAG, `itemClick: pushDestinationByName failed for ${name}, error=${JSON.stringify(error)}`)
    })
  }
}
export default new HomeViewModel();

