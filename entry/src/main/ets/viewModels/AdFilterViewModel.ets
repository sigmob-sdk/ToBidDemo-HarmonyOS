// entry/src/main/ets/viewModels/AdFilterViewModel.ets
import { App } from '../models/App';
import {
  deserializeFilterGroups,
  FilterGroupRule,
  FilterRule,
  serializeFilterGroups
} from '../models/FilterRule';
import { TBType } from '@tobid/adsdk';
import { ModeType } from '../tools/from/SelectorList';
import { SDK } from '../ads/initialized/Index';

export type FilterStorageScope = 'placement' | 'instance';

export class AdFilterViewModel {
  app: App;
  items: FilterGroupRule[] = [];
  readonly scope: FilterStorageScope;

  constructor(scope: FilterStorageScope = 'placement') {
    this.scope = scope;
    this.app = App.load();
    const data = scope === 'placement'
      ? this.app.other.filterDatas
      : this.app.other.instanceFilterDatas;
    this.items = deserializeFilterGroups(data ?? '[]');
  }

  flush(): void {
    const data = serializeFilterGroups(this.items);
    if (this.scope === 'placement') {
      this.app.other.filterDatas = data;
    } else {
      this.app.other.instanceFilterDatas = data;
    }
    this.app.save();
    if (this.scope === 'placement') {
      // 广告位级规则变更后立即同步到 SDK。
      SDK.getShared().syncFilters();
    }
  }

  addGroup(placementId: string): string {
    const id = `${Date.now()}-${this.items.length}`;
    this.items.push({ id: id, placementId: placementId, conditions: [] });
    this.flush();
    return id;
  }

  removeGroup(groupId: string): void {
    this.items = this.items.filter((group: FilterGroupRule) => group.id !== groupId);
    this.flush();
  }

  addCondition(groupId: string, rule: FilterRule): void {
    const group = this.items.find((item: FilterGroupRule) => item.id === groupId);
    if (!group) {
      return;
    }
    group.conditions.push(rule);
    this.flush();
  }

  removeCondition(groupId: string, conditionIndex: number): void {
    const group = this.items.find((item: FilterGroupRule) => item.id === groupId);
    if (!group) {
      return;
    }
    group.conditions.splice(conditionIndex, 1);
    this.flush();
  }

  /** 过滤字段选项 */
  fieldOptions(): ModeType[] {
    return [
      { id: 0, name: 'channelId（渠道ID）',    value: TBType.FilterKey.channelId },
      { id: 1, name: 'ecpm（eCPM 分）',         value: TBType.FilterKey.ecpm },
      { id: 2, name: 'bidType（竞价类型）',      value: TBType.FilterKey.bidType },
      { id: 3, name: 'adnId（渠道广告位ID）',    value: TBType.FilterKey.adnId },
      { id: 4, name: 'subAdType（混出类型）',    value: TBType.FilterKey.subAdType },
      { id: 5, name: 'renderType（渲染类型）',   value: TBType.FilterKey.renderType },
    ];
  }

  /** 操作符选项 */
  operatorOptions(): ModeType[] {
    return [
      { id: 0, name: '= 等于',      value: '=' },
      { id: 1, name: '> 大于',      value: '>' },
      { id: 2, name: '< 小于',      value: '<' },
      { id: 3, name: '>= 大于等于', value: '>=' },
      { id: 4, name: '<= 小于等于', value: '<=' },
      { id: 5, name: 'in 包含',    value: 'in' },
    ];
  }

  /** channelId 字段对应的渠道下拉选项 */
  adnOptions(): ModeType[] {
    return [
      { id: TBType.Adn.sigmob,   name: 'Sigmob (9)',       value: '9' },
      { id: TBType.Adn.csj,      name: '穿山甲 (13)',       value: '13' },
      { id: TBType.Adn.gdt,      name: '腾讯优量汇 (16)',   value: '16' },
      { id: TBType.Adn.kuaishou, name: '快手 (19)',         value: '19' },
      { id: TBType.Adn.baidu,    name: '百度联盟 (21)',     value: '21' },
      { id: TBType.Adn.gromore,  name: 'GroMore (22)',      value: '22' },
      { id: TBType.Adn.huawei,   name: '华为 (25)',         value: '25' },
    ];
  }

  /** 与 iOS Demo 一致，为枚举型字段提供可读选项。 */
  valueOptions(field: TBType.FilterKey): ModeType[] {
    switch (field) {
      case TBType.FilterKey.channelId:
        return this.adnOptions();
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

  /** 广告位下拉选项，从 App.slotIds 读取 */
  placementOptions(): ModeType[] {
    const seen = new Set<string>();
    const options: ModeType[] = [];
    let idx = 0;
    for (const slot of this.app.slotIds) {
      if (!seen.has(slot.adSlotId)) {
        seen.add(slot.adSlotId);
        const typeName = this.adTypeName(slot.adType);
        options.push({
          id: idx++,
          name: `${slot.adSlotId} (${typeName})`,
          value: slot.adSlotId,
        });
      }
    }
    return options;
  }

  private adTypeName(adType: number): string {
    switch (adType) {
      case 1: return '激励视频';
      case 2: return '开屏';
      case 5: return '原生';
      case 4: return '插屏';
      case 6: return '插屏';
      case 7: return 'Banner';
      default: return '未知';
    }
  }

  /** 将单条条件转为摘要文本 */
  ruleSummary(rule: FilterRule): string {
    return `${rule.field} ${rule.operator} ${rule.value}`;
  }
}
