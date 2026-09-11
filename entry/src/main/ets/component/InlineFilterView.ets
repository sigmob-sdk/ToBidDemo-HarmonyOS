import { TBType, WaterfallFilter } from '@tobid/adsdk';
import { App } from '../models/App';
import {
  deserializeFilterGroups,
  FilterGroupRule,
  FilterOperator,
  FilterRule,
  serializeFilterGroups
} from '../models/FilterRule';
import { ModeType } from '../tools/from/SelectorList';
import { ZPRowConfig, ZPRowMode, ZPSection, ZPSessionConfig } from '../tools/from/ZPForm';
import { parseFilterValue } from '../utils/FilterUtils';

/**
 * 内嵌式过滤器配置组件
 *
 * 直接在广告页配置 instance 级过滤，并回调到广告实例。
 */
@ComponentV2
export struct InlineFilterView {
  /** 当前广告位 ID */
  @Param placementId: string = '';
  /** 过滤器变更回调 */
  @Event onFiltersChanged: (filters: WaterfallFilter[]) => void = (_filters: WaterfallFilter[]) => {};

  @Local isExpanded: boolean = false;
  @Local sections: ZPSessionConfig[] = [];
  @Local rebuildVersion: number = 0;
  @Local activeGroupId: string = '';
  @Local editField: string = TBType.FilterKey.channelId;
  @Local editOperator: string = '=';
  @Local editValue: string = '';

  private groups: FilterGroupRule[] = [];

  aboutToAppear(): void {
    this.loadFilters();
    this.applyFilters();
  }

  @Monitor('placementId')
  onPlacementIdChange(): void {
    this.isExpanded = false;
    this.loadFilters();
    this.applyFilters();
  }

  private loadFilters(): void {
    const app: App = App.load();
    const json: string | undefined = app.other.instanceFilterDatas;
    if (json) {
      this.groups = deserializeFilterGroups(json);
      this.groups = this.groups.filter((g: FilterGroupRule): boolean => g.placementId === this.placementId);
    }
    this.activeGroupId = this.groups[0]?.id ?? '';
    this.rebuildSections();
  }

  private saveFilters(): void {
    const app: App = App.load();
    const existingJson: string | undefined = app.other.instanceFilterDatas;
    let allGroups: FilterGroupRule[] = existingJson ? deserializeFilterGroups(existingJson) : [];
    allGroups = allGroups.filter((g: FilterGroupRule): boolean => g.placementId !== this.placementId);
    allGroups.push(...this.groups);
    app.other.instanceFilterDatas = serializeFilterGroups(allGroups);
    app.save();
  }

  private applyFilters(): void {
    const filters: WaterfallFilter[] = this.groups
      .filter((group: FilterGroupRule): boolean => group.conditions.length > 0)
      .map((group: FilterGroupRule): WaterfallFilter => {
        const filter: WaterfallFilter = new WaterfallFilter(group.placementId);
        group.conditions.forEach((condition: FilterRule): void => {
          const value: Object = parseFilterValue(condition.field, condition.value);
          switch (condition.operator) {
            case '=':
              filter.equalTo(condition.field, value);
              break;
            case '>':
              filter.greaterThan(condition.field, value);
              break;
            case '<':
              filter.lessThan(condition.field, value);
              break;
            case '>=':
              filter.greaterThanOrEqualTo(condition.field, value);
              break;
            case '<=':
              filter.lessThanOrEqualTo(condition.field, value);
              break;
            case 'in': {
              const values: Object[] = condition.value.split(',')
                .map((item: string): Object => parseFilterValue(condition.field, item.trim()))
                .filter((item: Object): boolean => !(typeof item === 'number' && isNaN(item as number)));
              if (values.length > 0) {
                filter.in(condition.field, values);
              }
              break;
            }
          }
        });
        return filter;
      });
    this.onFiltersChanged(filters);
  }

  private rebuildSections(): void {
    this.sections = [];

    this.groups.forEach((group: FilterGroupRule, groupIndex: number): void => {
      const section: ZPSessionConfig = new ZPSessionConfig();
      section.header = `条件组 ${groupIndex + 1}（组内 AND）`;
      section.footer = `不同条件组之间为 OR`;
      section.configs = group.conditions.map((rule: FilterRule, conditionIndex: number): ZPRowConfig =>
        new ZPRowConfig()
          .title(this.ruleSummary(rule))
          .mode(ZPRowMode.None)
          .detail('删除')
          .onClick(() => {
            this.removeCondition(group.id, conditionIndex);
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
            this.removeGroup(group.id);
          })
      );
      this.sections.push(section);
    });

    this.sections.push(this.buildEditorSection());
    this.rebuildVersion++;
  }

  private buildEditorSection(): ZPSessionConfig {
    const section: ZPSessionConfig = new ZPSessionConfig();
    section.header = this.activeGroupId ? '向当前组添加条件' : '新增条件组';

    if (!this.activeGroupId) {
      section.configs = [
        new ZPRowConfig()
          .title('＋ 新增 Filter 组')
          .mode(ZPRowMode.None)
          .onClick(() => {
            this.addGroup();
          })
      ];
      return section;
    }

    const enumOptions: ModeType[] = this.valueOptions(this.editField as TBType.FilterKey);
    const useSelector: boolean = this.editOperator !== 'in' && enumOptions.length > 0;
    const enumValueIndex: number = Math.max(0,
      enumOptions.findIndex((option: ModeType): boolean => option.value === this.editValue));
    const fieldOptions: ModeType[] = this.fieldOptions();
    const fieldIndex: number = Math.max(0,
      fieldOptions.findIndex((option: ModeType): boolean => option.value === this.editField));
    const operatorOptions: ModeType[] = this.operatorOptions();
    const operatorIndex: number = Math.max(0,
      operatorOptions.findIndex((option: ModeType): boolean => option.value === this.editOperator));

    const valueRow: ZPRowConfig = useSelector
      ? new ZPRowConfig()
        .title('值')
        .mode(ZPRowMode.Selector)
        .datas(enumOptions)
        .value(enumValueIndex)
        .onValueChanged((value: ModeType | boolean | string) => {
          const option: ModeType = value as ModeType;
          this.editValue = option.value ?? `${option.id}`;
        })
      : new ZPRowConfig()
        .title(this.editOperator === 'in' ? '值（逗号分隔）' : '值')
        .mode(ZPRowMode.TextInput)
        .placeholder(this.editOperator === 'in' ? '如: 9,13,16' : '数字或字符串')
        .value(this.editValue)
        .onValueChanged((value: ModeType | boolean | string) => {
          this.editValue = value as string;
        });

    section.configs = [
      new ZPRowConfig()
        .title('过滤字段')
        .mode(ZPRowMode.Selector)
        .datas(fieldOptions)
        .value(fieldIndex)
        .onValueChanged((value: ModeType | boolean | string) => {
          const option: ModeType = value as ModeType;
          const nextField: string = option.value ?? TBType.FilterKey.channelId;
          if (nextField !== this.editField) {
            this.editField = nextField;
            this.editValue = '';
            this.rebuildSections();
          }
        }),
      new ZPRowConfig()
        .title('操作符')
        .mode(ZPRowMode.Selector)
        .datas(operatorOptions)
        .value(operatorIndex)
        .onValueChanged((value: ModeType | boolean | string) => {
          const option: ModeType = value as ModeType;
          const nextOperator: string = option.value ?? '=';
          if (nextOperator !== this.editOperator) {
            this.editOperator = nextOperator;
            this.editValue = '';
            this.rebuildSections();
          }
        }),
      valueRow,
      new ZPRowConfig()
        .title('＋ 添加条件')
        .mode(ZPRowMode.None)
        .onClick(() => {
          if (this.editValue) {
            this.addCondition(this.activeGroupId, {
              field: this.editField as TBType.FilterKey,
              operator: this.editOperator as FilterOperator,
              value: this.editValue
            });
            this.editValue = '';
          }
        }),
      new ZPRowConfig()
        .title('＋ 新增 Filter 组')
        .mode(ZPRowMode.None)
        .onClick(() => {
          this.activeGroupId = '';
          this.rebuildSections();
        })
    ];
    return section;
  }

  private addGroup(): void {
    const id: string = `${Date.now()}-${this.groups.length}`;
    this.groups.push({ id: id, placementId: this.placementId, conditions: [] });
    this.activeGroupId = id;
    this.saveFilters();
    this.rebuildSections();
  }

  private removeGroup(groupId: string): void {
    this.groups = this.groups.filter((g: FilterGroupRule): boolean => g.id !== groupId);
    this.activeGroupId = this.groups[0]?.id ?? '';
    this.saveFilters();
    this.applyFilters();
    this.rebuildSections();
  }

  private addCondition(groupId: string, rule: FilterRule): void {
    const group: FilterGroupRule | undefined = this.groups.find(
      (g: FilterGroupRule): boolean => g.id === groupId);
    if (group) {
      group.conditions.push(rule);
      this.saveFilters();
      this.applyFilters();
      this.rebuildSections();
    }
  }

  private removeCondition(groupId: string, conditionIndex: number): void {
    const group: FilterGroupRule | undefined = this.groups.find(
      (g: FilterGroupRule): boolean => g.id === groupId);
    if (group) {
      group.conditions.splice(conditionIndex, 1);
      this.saveFilters();
      this.applyFilters();
      this.rebuildSections();
    }
  }

  private ruleSummary(rule: FilterRule): string {
    return `${rule.field} ${rule.operator} ${rule.value}`;
  }

  private fieldOptions(): ModeType[] {
    return [
      { id: 0, name: 'channelId（渠道ID）', value: TBType.FilterKey.channelId },
      { id: 1, name: 'ecpm（eCPM 分）', value: TBType.FilterKey.ecpm },
      { id: 2, name: 'bidType（竞价类型）', value: TBType.FilterKey.bidType },
      { id: 3, name: 'adnId（渠道广告位ID）', value: TBType.FilterKey.adnId },
      { id: 4, name: 'subAdType（混出类型）', value: TBType.FilterKey.subAdType },
      { id: 5, name: 'renderType（渲染类型）', value: TBType.FilterKey.renderType },
    ];
  }

  private operatorOptions(): ModeType[] {
    return [
      { id: 0, name: '= 等于', value: '=' },
      { id: 1, name: '> 大于', value: '>' },
      { id: 2, name: '< 小于', value: '<' },
      { id: 3, name: '>= 大于等于', value: '>=' },
      { id: 4, name: '<= 小于等于', value: '<=' },
      { id: 5, name: 'in 包含', value: 'in' },
    ];
  }

  private valueOptions(field: TBType.FilterKey): ModeType[] {
    switch (field) {
      case TBType.FilterKey.channelId:
        return [
          { id: TBType.Adn.sigmob, name: 'Sigmob (9)', value: '9' },
          { id: TBType.Adn.csj, name: '穿山甲 (13)', value: '13' },
          { id: TBType.Adn.gdt, name: '腾讯优量汇 (16)', value: '16' },
          { id: TBType.Adn.kuaishou, name: '快手 (19)', value: '19' },
          { id: TBType.Adn.baidu, name: '百度联盟 (21)', value: '21' },
          { id: TBType.Adn.gromore, name: 'GroMore (22)', value: '22' },
          { id: TBType.Adn.huawei, name: '华为 (25)', value: '25' },
        ];
      case TBType.FilterKey.bidType:
        return [
          { id: TBType.BidType.normal, name: '普通 (0)', value: '0' },
          { id: TBType.BidType.s2s, name: 'S2S (1)', value: '1' },
          { id: TBType.BidType.c2s, name: 'C2S (2)', value: '2' },
        ];
      case TBType.FilterKey.subAdType:
        return [
          { id: TBType.AdType.rewardVideoAd, name: '激励视频 (1)', value: '1' },
          { id: TBType.AdType.splashAd, name: '开屏 (2)', value: '2' },
          { id: TBType.AdType.interstitial, name: '插屏 (4)', value: '4' },
          { id: TBType.AdType.nativeAd, name: '原生 (5)', value: '5' },
          { id: TBType.AdType.bannerAd, name: 'Banner (7)', value: '7' },
        ];
      case TBType.FilterKey.renderType:
        return [
          { id: 0, name: '模板渲染 (0)', value: '0' },
          { id: 1, name: '自渲染 (1)', value: '1' },
        ];
      default:
        return [];
    }
  }

  build() {
    Column() {
      Row() {
        Text('Load 级过滤')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
        Text(this.groups.length > 0 ? '已配置' : '未配置')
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
              this.applyFilters();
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
