import { ZPRowConfig, ZPRowMode, ZPSection, ZPSessionConfig } from '../../tools/from/ZPForm';
import { AppCustomGroupViewModel } from '../../viewModels/AppCustomGroupViewModel';
import { GroupKv } from '../../viewModels/GroupToolHelper';
import { toast } from '@sigmob/common';

@Builder
export function AppCustomGroupPageBuilder() {
  AppCustomGroupView()
}

@ComponentV2
export struct AppCustomGroupView {
  @Local sections: ZPSessionConfig[] = [];
  @Local rebuildVersion: number = 0;
  private viewModel = new AppCustomGroupViewModel();

  aboutToAppear(): void {
    this.rebuildSections();
  }

  private rebuildSections(): void {
    this.sections = [this.viewModel.buildInputSection()];

    const list = new ZPSessionConfig();
    list.header = '已添加分组';
    list.footer = '仅本次进程有效；点「应用 Group」后传入 SDK';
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
    this.sections.push(list);
    this.rebuildVersion++;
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
    .title('应用级自定义分组')
  }
}
