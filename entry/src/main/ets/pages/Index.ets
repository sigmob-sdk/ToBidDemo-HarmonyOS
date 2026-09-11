import { Constants } from '../constants/Constants';
import { GlobalContext } from '../utils/GlobalContext';
import { HomeView } from '../views/HomeView';
import { SettingView } from '../views/SettingView';


@Entry
@ComponentV2
struct Index {
  @Local currentIndex: number = 0;
  private tabsController: TabsController = new TabsController();
  @Provider('pageStack') pageStack: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    GlobalContext.getContext().setObject(Constants.NavPathStack, this.pageStack)
  }

  build() {
    Navigation(this.pageStack) {
      Tabs({ barPosition: BarPosition.End, index: this.currentIndex }) {
        TabContent() {
          NavDestination(){
            HomeView()
          }
          .title($r('app.string.home_title'))
          .hideBackButton(true)
        }
        .backgroundColor($r('app.color.mainPage_backgroundColor'))
        .tabBar(this.TabBuilder($r('app.string.home_title'), 0,
          $r('app.media.icon_ad'), $r('app.media.icon_ad_gray')))

        TabContent() {
          NavDestination() {
            SettingView()
          }
          .title($r('app.string.setting_title'))
          .hideBackButton(true)
        }
        .backgroundColor($r('app.color.mainPage_backgroundColor'))
        .tabBar(this.TabBuilder($r('app.string.setting_title'), 1,
          $r('app.media.icon_setting'), $r('app.media.icon_setting_gray')))
      }
      .barMode(BarMode.Fixed)
      .scrollable(false)
    }
    .titleMode(NavigationTitleMode.Mini)
    .mode(NavigationMode.Stack)
    .hideBackButton(true)
    .hideTitleBar(true)

  }

  @Builder
  TabBuilder(title: string | Resource, index: number, selectedImg: Resource, normalImg: Resource) {
    Column() {
      Image(this.currentIndex === index ? selectedImg : normalImg)
        .width($r('app.float.mainPage_baseTab_size'))
        .height($r('app.float.mainPage_baseTab_size'))
      Text(title)
        .margin({ top: $r('app.float.mainPage_baseTab_top') })
        .fontSize($r('app.float.main_tab_fontSize'))
        .fontColor(this.currentIndex === index ? $r('app.color.tabs_selected') : $r('app.color.tabs_normal'))
    }
    .justifyContent(FlexAlign.Center)
    .height($r('app.float.mainPage_barHeight'))
    .width(Constants.FULL_PARENT)
    .onClick(() => {
      this.currentIndex = index;
      this.tabsController.changeIndex(this.currentIndex);
    })
  }
}