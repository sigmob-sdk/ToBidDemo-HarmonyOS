import { Constants } from "../../constants/Constants"
import { SlotId } from "../../models/App"
import { ZPRowConfig, ZPRowMode, ZPSection } from "../../tools/from/ZPForm"
import { SlotSelector } from "./SlotSelector"

@ComponentV2
export struct AdView {
  @Param curSlotId: string = ''
  @Event $curSlotId: (value: string) => void = (data) => {}
  @Param slotIds: SlotId[] = []
  @Param enableLoadAndShow: boolean = false
  @Param enableLoadWaterfall: boolean = false
  @Event onAdLoadAndShow: () => void = () => {}
  @Event onAdLoad: () => void = () => {}
  @Event onAdPlay: () => void = () => {}
  @Event onLoadWaterfall: () => void = () => {}
  @Event onCheckReady: () => void = () => {}


  build() {
    List() {
      this.buildSlotIdItem()
      this.buildAdLoadPlay()
    }
    .width(Constants.FULL_PARENT)
    .backgroundColor($r('app.color.mainPage_backgroundColor'))
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.None)
  }

  @Builder
  buildSlotIdItem() {
    ListItem() {
      SlotSelector({
        slotIds: this.slotIds,
        value: this.curSlotId,
        $value: (data: string) => this.$curSlotId(data)
      })
    }
  }

  @Builder
  buildAdLoadPlay() {
    ListItem() {
      ZPSection({
        header: '广告加载和播放',
        configs: this.buildActionConfigs()
      })
    }
  }

  private buildActionConfigs(): ZPRowConfig[] {
    const configs: ZPRowConfig[] = []
    if (this.enableLoadAndShow) {
      configs.push(
        new ZPRowConfig()
          .title('LoadAdAndShow')
          .mode(ZPRowMode.Text)
          .icon($r('app.media.icon_play'))
          .onClick(() => this.onAdLoadAndShow())
      )
    }
    configs.push(
      new ZPRowConfig()
        .title('加载广告')
        .mode(ZPRowMode.Text)
        .icon($r('app.media.icon_load'))
        .onClick(() => this.onAdLoad()),
      new ZPRowConfig()
        .title('播放广告')
        .mode(ZPRowMode.Text)
        .icon($r('app.media.icon_play'))
        .onClick(() => this.onAdPlay()),
    )
    if (this.enableLoadWaterfall) {
      configs.push(
        new ZPRowConfig()
          .title('LoadWaterfall')
          .mode(ZPRowMode.Text)
          .icon($r('app.media.icon_load'))
          .onClick(() => this.onLoadWaterfall())
      )
    }
    configs.push(
      new ZPRowConfig()
        .title('查看isReady状态')
        .mode(ZPRowMode.Text)
        .onClick(() => this.onCheckReady())
    )
    return configs
  }
}