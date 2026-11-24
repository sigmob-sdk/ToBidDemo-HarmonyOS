import { AdView } from "../../../component/adViews/AdView"
import { InlineFilterView } from "../../../component/InlineFilterView"
import { InlineLoadGroupView } from "../../../component/InlineLoadGroupView"
import { RouterParam } from "../../../constants/Types"
import { AdSlotType, App, SlotId } from "../../../models/App"
import { ViewModel } from "../viewModel/ViewModel"
import { ToBidAdSDK, WaterfallFilter } from "@tobid/adsdk"

/**
 * 插屏广告页面构建器
 */
@Builder
export function PageBuilder(name: string, param: RouterParam) {
  View({ title: param.title })
}

/**
 * 插屏广告演示页面
 */
@ComponentV2
export struct View {
  @Param @Once title: string = ''
  @Local curSlotId: string = ''
  @Local slotIds: SlotId[] = []
  private viewModel = new ViewModel()

  aboutToAppear(): void {
    // 对齐 iOS BaseFormViewController：进入广告页上报 scene_show(608)
    ToBidAdSDK.sceneExpose('InterstitialAdView', 'Demo进入场景[InterstitialAdView]')
    this.slotIds = App.load().slotIds.filter((data) => data.adType == AdSlotType.intersititialAd)
  }

  aboutToDisappear(): void {
    this.viewModel.destroy()
  }

  build() {
    NavDestination() {
      Scroll() {
        Column() {
          AdView({
            curSlotId: this.curSlotId,
            $curSlotId: (value: string) => {
              this.curSlotId = value
            },
            slotIds: this.slotIds,
            onAdLoad: (): void => this.viewModel.onAdLoad(this.curSlotId),
            onAdPlay: (): void => this.viewModel.onAdPlay(this.curSlotId),
            onCheckReady: (): void => this.viewModel.onCheckReady(this.curSlotId),
          })

          if (this.curSlotId) {
            InlineFilterView({
              placementId: this.curSlotId,
              onFiltersChanged: (filters: WaterfallFilter[]): void => {
                this.viewModel.updateFilters(this.curSlotId, filters)
              }
            })
            InlineLoadGroupView({
              placementId: this.curSlotId,
              onCustomGroupChanged: (group: Record<string, string>): void => {
                this.viewModel.updateCustomGroup(this.curSlotId, group)
              }
            })
          }
        }
        .width('100%')
        .padding({ bottom: 24 })
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .backgroundColor($r('app.color.mainPage_backgroundColor'))
    }
    .title(this.title)
  }
}
