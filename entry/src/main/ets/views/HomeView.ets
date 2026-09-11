import { Logger } from "@sigmob/common"
import { ZPRowConfig, ZPSection } from "../tools/from/ZPForm";
import HomeViewModel from "../viewModels/HomeViewModel";

@ComponentV2
export struct HomeView {
  @Consumer('pageStack') pageStack: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
  }

  build() {
    List() {
      ForEach(HomeViewModel.getSessionDatas(), (item: ZPRowConfig) => {
        ListItem() {
          ZPSection({
            configs: [item.onClick(() => HomeViewModel.itemClick(item))]
          })
        }
      }, (item: ZPRowConfig, index: number) => index.toString())
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.mainPage_backgroundColor'))
  }
}