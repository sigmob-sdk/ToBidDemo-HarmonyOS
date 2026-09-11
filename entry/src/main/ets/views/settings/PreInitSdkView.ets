// entry/src/main/ets/views/settings/PreInitSdkView.ets
import { ZPRowConfig, ZPRowMode, ZPSection, ZPSessionConfig } from '../../tools/from/ZPForm';
import { PreInitSdkViewModel } from '../../viewModels/PreInitSdkViewModel';
import { TBSDKConfigure } from '@tobid/adsdk';
import { ModeType } from '../../tools/from/SelectorList';

@Builder
export function PreInitSdkPageBuilder() {
  PreInitSdkView()
}

@ComponentV2
export struct PreInitSdkView {
  @Local sections: ZPSessionConfig[] = [];
  private viewModel = new PreInitSdkViewModel();
  // 用于新增表单的临时状态
  @Local editAdnId: number = 9;   // 默认 Sigmob
  @Local editAppId: string = '';
  @Local editAppKey: string = '';

  aboutToAppear(): void {
    this.rebuildSections();
  }

  private rebuildSections(): void {
    this.sections = [];

    // 已有条目列表
    this.viewModel.items.forEach((item, index) => {
      const s = new ZPSessionConfig();
      const adnName = this.viewModel.adnOptions().find(o => o.id === item.adnId)?.name ?? `adnId=${item.adnId}`;
      s.header = `渠道 ${index + 1}：${adnName}`;
      s.configs = [
        new ZPRowConfig().title('AppId').mode(ZPRowMode.Text).value(item.appId),
        new ZPRowConfig().title('AppKey').mode(ZPRowMode.Text).value(item.appKey ?? '（未填写）'),
        new ZPRowConfig()
          .title('删除此渠道')
          .mode(ZPRowMode.None)
          .onClick(() => {
            this.viewModel.removeItem(index);
            this.rebuildSections();
          }),
      ];
      this.sections.push(s);
    });

    // 新增表单
    const addSection = new ZPSessionConfig();
    addSection.header = '添加渠道';
    addSection.footer = '填写完毕后点击「添加」保存';
    addSection.configs = [
      new ZPRowConfig()
        .title('渠道 (adnId)')
        .mode(ZPRowMode.Selector)
        .datas(this.viewModel.adnOptions())
        .value(this.viewModel.adnOptionIndex(this.editAdnId))
        .onValueChanged((v) => { this.editAdnId = (v as ModeType).id; }),
      new ZPRowConfig()
        .title('AppId')
        .mode(ZPRowMode.TextInput)
        .placeholder('必填')
        .value(this.editAppId)
        .onValueChanged((v) => { this.editAppId = v as string; }),
      new ZPRowConfig()
        .title('AppKey（可选）')
        .mode(ZPRowMode.TextInput)
        .placeholder('可空')
        .value(this.editAppKey)
        .onValueChanged((v) => { this.editAppKey = v as string; }),
      new ZPRowConfig()
        .title('＋ 添加')
        .mode(ZPRowMode.None)
        .onClick(() => {
          if (!this.editAppId) return;
          const item: TBSDKConfigure = {
            adnId: this.editAdnId,
            appId: this.editAppId,
            appKey: this.editAppKey || undefined,
          };
          this.viewModel.addItem(item);
          this.editAppId = '';
          this.editAppKey = '';
          this.rebuildSections();
        }),
    ];
    this.sections.push(addSection);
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
        }, (_: ZPSessionConfig, i: number) => i.toString())
      }
      .width('100%')
      .height('100%')
    }
    .backgroundColor($r('app.color.mainPage_backgroundColor'))
    .title('渠道预初始化配置')
  }
}
