import { ZPRowConfig, ZPRowMode, ZPSection, ZPSessionConfig } from '../../tools/from/ZPForm';
import { SlotCustomGroupViewModel } from '../../viewModels/SlotCustomGroupViewModel';
import { GroupKv } from '../../viewModels/GroupToolHelper';
import { toast } from '@sigmob/common';

@Builder
export function SlotCustomGroupPageBuilder() {
  SlotCustomGroupView()
}

@ComponentV2
export struct SlotCustomGroupView {
  @Local sections: ZPSessionConfig[] = [];
  @Local rebuildVersion: number = 0;
  private viewModel = new SlotCustomGroupViewModel();

  aboutToAppear(): void {
    this.rebuildSections();
  }

  private rebuildSections(): void {
    this.sections = [this.viewModel.buildInputSection((): void => {
      this.rebuildSections();
    })];
    this.sections.push(this.buildListSection());
    this.rebuildVersion++;
  }

  private buildListSection(): ZPSessionConfig {
    const list = new ZPSessionConfig();
    list.header = '已添加自定义分组规则';
    list.footer = '仅本次进程有效；点「应用 Group」后按广告位传入 SDK';
    const entries = this.viewModel.entries();
    list.configs = entries.map((pair: GroupKv) =>
      new ZPRowConfig()
        .title(`${pair.key} = ${pair.value}`)
        .mode(ZPRowMode.None)
        .detail('删除')
        .onClick(() => {
          this.viewModel.deleteGroup(pair.key);
          this.rebuildSections();
        })
    );
    list.configs.push(
      new ZPRowConfig()
        .title('添加 Group')
        .mode(ZPRowMode.None)
        .onClick(() => {
          const err = this.viewModel.addGroup();
          if (err) {
            toast(err);
            return;
          }
          this.rebuildSections();
        }),
      new ZPRowConfig()
        .title('应用 Group')
        .mode(ZPRowMode.None)
        .onClick(() => {
          this.viewModel.applyGroup();
          toast('已应用到 SDK');
        })
    );
    return list;
  }

  build() {
    NavDestination() {
      List() {
        ForEach(this.sections, (section: ZPSessionConfig) => {
          ListItem() {
            ZPSection({
              header: section.header,
              footer: section.footer,
              configs: section.configs,
            })
          }
        }, (_: ZPSessionConfig, i: number) => `${this.rebuildVersion}-${i}`)
      }
      .width('100%')
      .height('100%')
    }
    .backgroundColor($r('app.color.mainPage_backgroundColor'))
    .title('广告位级自定义分组')
  }
}
