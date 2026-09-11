// entry/src/main/ets/views/settings/SdkSettingView.ets
import { ZPSection, ZPSessionConfig } from '../../tools/from/ZPForm';
import { SdkSettingViewModel } from '../../viewModels/SdkSettingViewModel';
import { InputDialog } from '../../tools/dialog/InputDialog';
import { GlobalContext } from '../../utils/GlobalContext';
import { Constants } from '../../constants/Constants';
import { BusinessError } from '@kit.BasicServicesKit';
import { Logger, toast } from '@sigmob/common';
import { ToBidAdSDK } from '@tobid/adsdk';

@Builder
export function SdkSettingPageBuilder() {
  SdkSettingView()
}

@ComponentV2
export struct SdkSettingView {
  @Local sections: ZPSessionConfig[] = [];
  @Local rebuildVersion: number = 0;
  private viewModel = new SdkSettingViewModel();
  private inputDialogController?: CustomDialogController;

  aboutToAppear(): void {
    this.rebuildSections();
  }

  aboutToDisappear(): void {
    this.viewModel.save();
  }

  /** 重建所有分组配置（开关状态变更后需调用以刷新联动字段）*/
  private rebuildSections(): void {
    this.sections = [
      this.viewModel.buildBasicSection(),
      this.viewModel.buildPrivacySection(() => this.rebuildSections()),
      this.viewModel.buildLoadSection(),
      this.viewModel.buildAdvancedSection(
        () => this.navigateTo('PreInitSdkPage'),
        () => this.navigateTo('AdFilterPage'),
        () => this.showRemoveFilterDialog(),
        () => this.removeAllFilters(),
        () => this.navigateTo('AppCustomGroupPage'),
        () => this.navigateTo('SlotCustomGroupPage'),
        () => this.rebuildSections(),
      ),
    ];
    this.rebuildVersion++;
  }

  private navigateTo(name: string): void {
    const pathStack = GlobalContext.getContext().get<NavPathStack>(Constants.NavPathStack);
    pathStack.pushDestinationByName(name, null).catch((err: BusinessError) => {
      Logger.error(Constants.TAG, `navigateTo ${name} failed: ${err.message}`);
    });
  }

  /** 弹出输入框，按 placementId 移除对应的全局过滤器 */
  private showRemoveFilterDialog(): void {
    this.inputDialogController = new CustomDialogController({
      builder: InputDialog({
        controller: this.inputDialogController,
        title: '移除指定广告位过滤',
        placeholder: '请输入聚合广告位 ID',
        onConfirm: (placementId: string) => {
          if (!placementId) {
            Logger.debug(Constants.TAG, 'removeFilterByPlacementId: placementId 为空，未执行');
            return;
          }
          ToBidAdSDK.removeFilterWithPlacementId(placementId);
          Logger.debug(Constants.TAG, `removeFilterByPlacementId: 已移除 ${placementId} 的过滤规则`);
          toast(`已移除广告位 ${placementId} 的 SDK 过滤`);
        }
      }),
      autoCancel: true,
      alignment: DialogAlignment.Center
    });
    this.inputDialogController.open();
  }

  /** 清空广告位级 / 对象级本地配置，并同步清空 SDK 全局过滤 */
  private removeAllFilters(): void {
    this.viewModel.removeAllFilters();
    Logger.debug(Constants.TAG, 'removeAllFilters: 已清空本地与 SDK 过滤条件');
    toast('已移除所有过滤条件');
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
        }, (_: ZPSessionConfig, i: number) => `${this.rebuildVersion}-${i}`)
      }
      .width('100%')
      .height('100%')
    }
    .backgroundColor($r('app.color.mainPage_backgroundColor'))
    .title('SDK参数设置')
  }
}
