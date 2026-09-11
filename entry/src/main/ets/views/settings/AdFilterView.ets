import { TBType } from '@tobid/adsdk';
import { FilterGroupRule, FilterOperator, FilterRule } from '../../models/FilterRule';
import { ModeType } from '../../tools/from/SelectorList';
import { ZPRowConfig, ZPRowMode, ZPSection, ZPSessionConfig } from '../../tools/from/ZPForm';
import { AdFilterViewModel, FilterStorageScope } from '../../viewModels/AdFilterViewModel';

@Builder
export function AdFilterPageBuilder() {
  AdFilterView({ scope: 'placement', pageTitle: '过滤器设置（广告位级）' })
}

@ComponentV2
export struct AdFilterView {
  @Param @Once scope: FilterStorageScope = 'placement';
  @Param @Once pageTitle: string = '过滤器设置';
  @Local sections: ZPSessionConfig[] = [];
  @Local rebuildVersion: number = 0;
  @Local activeGroupId: string = '';
  @Local editPlacementId: string = '';
  @Local editField: string = TBType.FilterKey.channelId;
  @Local editOperator: string = '=';
  @Local editValue: string = '';
  private viewModel?: AdFilterViewModel;

  aboutToAppear(): void {
    this.viewModel = new AdFilterViewModel(this.scope);
    this.activeGroupId = this.viewModel.items[0]?.id ?? '';
    this.rebuildSections();
  }

  private rebuildSections(): void {
    if (!this.viewModel) {
      return;
    }
    this.sections = [];
    this.viewModel.items.forEach((group: FilterGroupRule, groupIndex: number) => {
      const section = new ZPSessionConfig();
      section.header = `条件组 ${groupIndex + 1}（组内 AND）`;
      section.footer = `[${group.placementId}]；不同条件组之间为 OR`;
      section.configs = group.conditions.map((rule: FilterRule, conditionIndex: number) =>
        new ZPRowConfig()
          .title(this.viewModel!.ruleSummary(rule))
          .mode(ZPRowMode.None)
          .detail('点击删除')
          .onClick(() => {
            this.viewModel!.removeCondition(group.id, conditionIndex);
            this.rebuildSections();
          })
      );
      section.configs.push(
        new ZPRowConfig()
          .title(this.activeGroupId === group.id ? '✓ 当前编辑组' : '设为当前编辑组')
          .mode(ZPRowMode.None)
          .onClick(() => {
            this.activeGroupId = group.id;
            this.rebuildSections();
          }),
        new ZPRowConfig()
          .title('删除此条件组')
          .mode(ZPRowMode.None)
          .onClick(() => {
            this.viewModel!.removeGroup(group.id);
            this.activeGroupId = this.viewModel!.items[0]?.id ?? '';
            this.rebuildSections();
          })
      );
      this.sections.push(section);
    });
    this.sections.push(this.buildEditorSection());
    this.rebuildVersion++;
  }

  private buildEditorSection(): ZPSessionConfig {
    const section = new ZPSessionConfig();
    section.header = this.activeGroupId ? '向当前组添加条件' : '新增条件组';
    section.footer = this.activeGroupId
      ? '同组条件全部命中时，该广告源才会被过滤'
      : '先选择广告位并新建一个条件组';

    if (!this.activeGroupId) {
      section.configs = [
        this.placementRow(),
        new ZPRowConfig()
          .title('＋ 新增Filter组')
          .mode(ZPRowMode.None)
          .onClick(() => {
            if (!this.editPlacementId || !this.viewModel) {
              return;
            }
            this.activeGroupId = this.viewModel.addGroup(this.editPlacementId);
            this.rebuildSections();
          })
      ];
      return section;
    }

    const enumOptions = this.viewModel?.valueOptions(this.editField as TBType.FilterKey) ?? [];
    const useSelector = this.editOperator !== 'in' && enumOptions.length > 0;
    const enumValueIndex = Math.max(0,
      enumOptions.findIndex((option: ModeType) => option.value === this.editValue));
    const fieldOptions = this.viewModel?.fieldOptions() ?? [];
    const fieldIndex = Math.max(0,
      fieldOptions.findIndex((option: ModeType) => option.value === this.editField));
    const operatorOptions = this.viewModel?.operatorOptions() ?? [];
    const operatorIndex = Math.max(0,
      operatorOptions.findIndex((option: ModeType) => option.value === this.editOperator));
    const valueRow = useSelector
      ? new ZPRowConfig()
        .title('值')
        .mode(ZPRowMode.Selector)
        .datas(enumOptions)
        .value(enumValueIndex)
        .onValueChanged((value) => {
          const option = value as ModeType;
          this.editValue = option.value ?? `${option.id}`;
        })
      : new ZPRowConfig()
        .title(this.editOperator === 'in' ? '值（逗号分隔）' : '值')
        .mode(ZPRowMode.TextInput)
        .placeholder(this.editOperator === 'in' ? '多个值用英文逗号分隔' : '数字或字符串')
        .value(this.editValue)
        .onValueChanged((value) => {
          this.editValue = value as string;
        });

    section.configs = [
      new ZPRowConfig()
        .title('过滤字段')
        .mode(ZPRowMode.Selector)
        .datas(fieldOptions)
        .value(fieldIndex)
        .onValueChanged((value) => {
          const nextField = (value as ModeType).value ?? TBType.FilterKey.channelId;
          if (nextField === this.editField) {
            return;
          }
          this.editField = nextField;
          this.editValue = '';
          this.rebuildSections();
        }),
      new ZPRowConfig()
        .title('操作符')
        .mode(ZPRowMode.Selector)
        .datas(operatorOptions)
        .value(operatorIndex)
        .onValueChanged((value) => {
          const nextOperator = (value as ModeType).value ?? '=';
          if (nextOperator === this.editOperator) {
            return;
          }
          this.editOperator = nextOperator;
          this.editValue = '';
          this.rebuildSections();
        }),
      valueRow,
      new ZPRowConfig()
        .title('＋ 添加条件')
        .mode(ZPRowMode.None)
        .onClick(() => {
          if (!this.editValue || !this.viewModel) {
            return;
          }
          this.viewModel.addCondition(this.activeGroupId, {
            field: this.editField as TBType.FilterKey,
            operator: this.editOperator as FilterOperator,
            value: this.editValue
          });
          this.editValue = '';
          this.rebuildSections();
        }),
      new ZPRowConfig()
        .title('＋ 新增Filter组')
        .mode(ZPRowMode.None)
        .onClick(() => {
          this.activeGroupId = '';
          this.editPlacementId = '';
          this.rebuildSections();
        })
    ];
    return section;
  }

  private placementRow(): ZPRowConfig {
    return new ZPRowConfig()
      .title('聚合广告位Id')
      .mode(ZPRowMode.Selector)
      .datas(this.viewModel?.placementOptions() ?? [])
      .value(0)
      .onValueChanged((value) => {
        this.editPlacementId = (value as ModeType).value ?? '';
      });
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
        }, (_: ZPSessionConfig, index: number) => `${this.rebuildVersion}-${index}`)
      }
      .width('100%')
      .height('100%')
    }
    .backgroundColor($r('app.color.mainPage_backgroundColor'))
    .title(this.pageTitle)
  }
}
