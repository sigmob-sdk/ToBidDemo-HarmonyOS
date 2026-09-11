import { Logger } from "@sigmob/common";
import { ZPRowConfig } from "../tools/from/ZPForm";
import { BusinessError } from "@kit.BasicServicesKit";
import { GlobalContext } from "../utils/GlobalContext";
import { Constants } from "../constants/Constants";

export class SettingViewModel {
  getSessionDatas(): ZPRowConfig[] {
    let items: ZPRowConfig[] = [];
    items.push(
      new ZPRowConfig()
        .tag(2)
        .icon($r('app.media.icon_setting'))
        .title('SDK参数设置')
        .value('SdkSettingPage')
    );
    items.push(
      new ZPRowConfig()
        .tag(4)
        .icon($r('app.media.icon_setting'))
        .title('设备权限')
        .value('DevicePermissionPage')
    );
    items.push(
      new ZPRowConfig()
        .tag(5)
        .icon($r('app.media.icon_setting'))
        .title('设备信息')
        .value('DeviceInfoPage')
    );
    items.push(
      new ZPRowConfig()
        .tag(8)
        .icon($r('app.media.icon_setting'))
        .title('SDK 日志')
        .value('SdkLogPage')
    );
    return items;
  }

  itemClick(row: ZPRowConfig): void {
    if (typeof (row.getValue()) === 'string') {
      let name = row.getValue() as string
      let pathStack = GlobalContext.getContext().get<NavPathStack>(Constants.NavPathStack)
      pathStack.pushDestinationByName(name, null).catch((error: BusinessError) => {
        Logger.error(Constants.TAG, error)
      })
      return
    }
  }
}
export default new SettingViewModel();
