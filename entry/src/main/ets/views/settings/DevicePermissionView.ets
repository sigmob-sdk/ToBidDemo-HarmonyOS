// entry/src/main/ets/views/settings/DevicePermissionView.ets
import { ZPSection, ZPSessionConfig } from '../../tools/from/ZPForm';
import { DevicePermissionViewModel } from '../../viewModels/DevicePermissionViewModel';
import { Permissions, common } from '@kit.AbilityKit';

@Builder
export function DevicePermissionPageBuilder() {
  DevicePermissionView()
}

@ComponentV2
export struct DevicePermissionView {
  @Local sections: ZPSessionConfig[] = [];
  private viewModel = new DevicePermissionViewModel();

  aboutToAppear(): void {
    this.rebuildSections();
  }

  private rebuildSections(): void {
    this.sections = [
      this.viewModel.buildUserGrantSection((permission: Permissions) => {
        this.handlePermissionRequest(permission);
      }),
      this.viewModel.buildSystemGrantSection(),
    ];
  }

  private async handlePermissionRequest(permission: Permissions): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await this.viewModel.requestPermission(context, permission);
    this.rebuildSections();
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
    .title('设备权限')
  }
}
