import { ToBidAdSDK, WaterfallFilter } from '@tobid/adsdk'
import { AdView } from '../../../component/adViews/AdView'
import { InlineFilterView } from '../../../component/InlineFilterView'
import { InlineLoadGroupView } from '../../../component/InlineLoadGroupView'
import { RouterParam } from '../../../constants/Types'
import { AdSlotType, App, SlotId } from '../../../models/App'
import { ViewModel } from '../viewmodel/ViewModel'

/**
 * 开屏广告页面构建器
 */
@Builder
export function PageBuilder(name: string, param: RouterParam) {
  View({ title: param.title })
}

/**
 * 开屏广告演示页面
 */
@ComponentV2
export struct View {
  @Param @Once title: string = ''
  @Local curSlotId: string = ''
  @Local slotIds: SlotId[] = []
  @Local enableBottomBrand: boolean = false
  private viewModel = new ViewModel()

  aboutToAppear(): void {
    // 对齐 iOS BaseFormViewController：进入广告页上报 scene_show(608)
    ToBidAdSDK.sceneExpose('SplashAdView', 'Demo进入场景[SplashAdView]')
    this.slotIds = App.load().slotIds.filter((data) => data.adType == AdSlotType.splashAd)
  }

  aboutToDisappear(): void {
    this.viewModel.destroy()
  }

  build() {
    NavDestination() {
      Scroll() {
        Column() {
          Row() {
            Text(this.enableBottomBrand ? '底部品牌区: 已启用' : '底部品牌区: 未启用')
              .fontSize(12)
              .fontColor('#666666')

            Toggle({ type: ToggleType.Switch, isOn: this.enableBottomBrand })
              .onChange((isOn: boolean) => {
                this.enableBottomBrand = isOn
                this.viewModel.enableBottomBrand = isOn
              })
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
          .alignItems(VerticalAlign.Center)
          .padding({ left: 15, right: 15, top: 12, bottom: 4 })

          AdView({
            curSlotId: this.curSlotId,
            $curSlotId: (value: string) => {
              this.curSlotId = value
            },
            slotIds: this.slotIds,
            enableLoadAndShow: true,
            enableLoadWaterfall: true,
            onAdLoadAndShow: (): void => this.viewModel.onAdLoadAndShow(this.curSlotId),
            onAdLoad: (): void => this.viewModel.onAdLoad(this.curSlotId),
            onAdPlay: (): void => this.viewModel.onAdPlay(this.curSlotId),
            onLoadWaterfall: (): void => this.viewModel.onLoadWaterfall(this.curSlotId),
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
