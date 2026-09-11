import { SlotId } from "../../models/App"
import { ModeType } from "../../tools/from/SelectorList"
import { ZPRowConfig, ZPRowMode, ZPSection } from "../../tools/from/ZPForm"

@ComponentV2
export struct SlotSelector {
  @Param value: string = ''
  @Event $value: (value: string) => void = (_data: string) => {}
  @Param header: string = '选择广告位'
  @Param title: string = '请选择广告位'
  @Param slotIds: SlotId[] = []

  aboutToAppear(): void {
    if (this.slotIds.length > 0 && this.value === '') {
      this.$value(this.slotIds[0].adSlotId)
    }
  }

  private onSlotChanged(data: string | boolean | ModeType): void {
    if (typeof data === 'string') {
      this.$value(data)
      return
    }
    if (typeof data === 'boolean') {
      return
    }
    if (data.value) {
      this.$value(data.value)
    }
  }

  build() {
    ZPSection({
      header: this.header,
      configs: [
        new ZPRowConfig()
          .title(this.title)
          .mode(ZPRowMode.Selector)
          .datas(this.slotIds.map((item: SlotId, index: number) => {
            let value: ModeType = { id: index, name: item.displayName(), value: item.adSlotId }
            return value
          }))
          .value(0)
          .onValueChanged((data: string | boolean | ModeType) => this.onSlotChanged(data))
      ]
    })
  }
}
