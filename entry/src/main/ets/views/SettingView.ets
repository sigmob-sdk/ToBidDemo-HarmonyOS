import { Logger } from "@sigmob/common"
import { ZPRowConfig, ZPSection } from "../tools/from/ZPForm";
import SettingViewModel from "../viewModels/SettingViewModel";

@ComponentV2
export struct SettingView {

  @Consumer('pageStack') pageStack: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    // do nothing
  }
  build() {
      List() {
        ForEach(SettingViewModel.getSessionDatas(), (item: ZPRowConfig) => {
          ListItem() {
            ZPSection({
              configs: [item.onClick(() => SettingViewModel.itemClick(item))]
            })
          }
        }, (item: ZPRowConfig, index: number) => index.toString())
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.mainPage_backgroundColor'))
  }
}