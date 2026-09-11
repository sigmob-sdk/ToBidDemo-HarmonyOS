// entry/src/main/ets/views/settings/DeviceInfoView.ets
import { ZPSection, ZPSessionConfig } from '../../tools/from/ZPForm';
import { DeviceInfoViewModel } from '../../viewModels/DeviceInfoViewModel';

@Builder
export function DeviceInfoPageBuilder() {
  DeviceInfoView()
}

@ComponentV2
export struct DeviceInfoView {
  @Local sections: ZPSessionConfig[] = [];
  private viewModel = new DeviceInfoViewModel();

  async aboutToAppear() {
    this.sections = await this.viewModel.buildAllSections();
  }

  build() {
    NavDestination() {
      List({ space: 0 }) {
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
      .listDirection(Axis.Vertical)
      .edgeEffect(EdgeEffect.Spring)
    }
    .backgroundColor($r('app.color.mainPage_backgroundColor'))
    .title('设备信息')
  }
}
