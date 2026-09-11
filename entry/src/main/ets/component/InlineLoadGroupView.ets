import { ModeType } from '../tools/from/SelectorList';
import { ZPRowConfig, ZPRowMode, ZPSection, ZPSessionConfig } from '../tools/from/ZPForm';
import { GroupKv } from '../viewModels/GroupToolHelper';
import {
  getInstanceCustomGroup,
  putInstanceCustomGroup,
  removeInstanceCustomGroup
} from '../utils/CustomGroupUtils';
import { toast } from '@sigmob/common';

/**
 * 广告页内嵌 Load 级自定义分组：Key-Value 添加后应用到当前广告实例 setCustomGroup。
 */
@ComponentV2
export struct InlineLoadGroupView {
  @Param placementId: string = '';
  @Event onCustomGroupChanged: (group: Record<string, string>) => void =
    (_group: Record<string, string>) => {};

  @Local isExpanded: boolean = false;
  @Local sections: ZPSessionConfig[] = [];
  @Local rebuildVersion: number = 0;
  @Local groupKey: string = '';
  @Local groupValue: string = '';

  aboutToAppear(): void {
    this.rebuildSections();
    this.notifyGroup();
  }

  @Monitor('placementId')
  onPlacementIdChange(): void {
    this.isExpanded = false;
    this.rebuildSections();
    this.notifyGroup();
  }

  private entries(): GroupKv[] {
    const group = getInstanceCustomGroup(this.placementId);
    const keys = Object.keys(group);
    const list: GroupKv[] = [];
    for (let i = 0; i < keys.length; i++) {
      const key = keys[i];
      const item: GroupKv = { key: key, value: group[key] ?? '' };
      list.push(item);
    }
    return list;
  }

  private notifyGroup(): void {
    if (!this.placementId) {
      return;
    }
    this.onCustomGroupChanged(getInstanceCustomGroup(this.placementId));
  }

  private addGroup(): void {
    const key = this.groupKey.trim();
    const value = this.groupValue.trim();
    if (key.length === 0 || value.length === 0) {
      toast('分组Key和分组Value不能为空');
      return;
    }
    if (!this.placementId) {
      toast('请先选择广告位');
      return;
    }
    putInstanceCustomGroup(this.placementId, key, value);
    this.rebuildSections();
  }

  private rebuildSections(): void {
    const input = new ZPSessionConfig();
    input.header = '输入 Key-Value 后点击添加 Group';
    input.configs = [
      new ZPRowConfig()
        .title('分组Key')
        .mode(ZPRowMode.TextInput)
        .placeholder('例如 aa')
        .value(this.groupKey)
        .onValueChanged((v: ModeType | boolean | string) => {
          this.groupKey = `${v}`;
        }),
      new ZPRowConfig()
        .title('分组Value')
        .mode(ZPRowMode.TextInput)
        .placeholder('例如 22')
        .value(this.groupValue)
        .onValueChanged((v: ModeType | boolean | string) => {
          this.groupValue = `${v}`;
        }),
      new ZPRowConfig()
        .title('添加 Group')
        .mode(ZPRowMode.None)
        .onClick(() => {
          this.addGroup();
        }),
    ];

    const list = new ZPSessionConfig();
    list.header = '已添加自定义分组规则';
    list.footer = '应用到广告实例 = setCustomGroup；仅本次进程有效';
    const entries = this.entries();
    list.configs = [];
    for (let i = 0; i < entries.length; i++) {
      const pair = entries[i];
      list.configs.push(
        new ZPRowConfig()
          .title(`${pair.key} = ${pair.value}`)
          .mode(ZPRowMode.None)
          .detail('删除')
          .onClick(() => {
            removeInstanceCustomGroup(this.placementId, pair.key);
            this.rebuildSections();
          })
      );
    }

    this.sections = [input, list];
    this.rebuildVersion++;
  }

  build() {
    Column() {
      Row() {
        Text('Load 级自定义分组')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
        Text(this.entries().length > 0 ? '已配置' : '未配置')
          .fontSize(12)
          .fontColor($r('app.color.font_gray_color'))
          .margin({ right: 8 })
        Image(this.isExpanded ? $r('app.media.icon_arrow_top') : $r('app.media.icon_arrow_bottom'))
          .width(16)
          .height(16)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .onClick(() => {
        this.isExpanded = !this.isExpanded;
      })

      if (this.isExpanded) {
        Column() {
          ForEach(this.sections, (section: ZPSessionConfig, index: number) => {
            ZPSection({
              header: section.header,
              footer: section.footer,
              configs: section.configs,
            })
          }, (_section: ZPSessionConfig, index: number) => `${this.rebuildVersion}-${index}`)

          Button('应用到广告实例')
            .width('90%')
            .margin({ top: 16, bottom: 16 })
            .onClick(() => {
              this.notifyGroup();
              toast('已 setCustomGroup');
            })
        }
      }
    }
    .width('100%')
    .backgroundColor(Color.White)
    .borderRadius(8)
    .margin({ left: 16, right: 16, top: 8, bottom: 8 })
  }
}
