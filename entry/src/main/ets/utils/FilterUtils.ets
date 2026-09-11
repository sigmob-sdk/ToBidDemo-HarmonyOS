import { TBType, WaterfallFilter } from '@tobid/adsdk';
import { App } from '../models/App';
import {
  deserializeFilterGroups,
  FilterGroupRule,
  FilterRule
} from '../models/FilterRule';

const NUMBER_FIELDS: string[] = [
  TBType.FilterKey.channelId,
  TBType.FilterKey.ecpm,
  TBType.FilterKey.bidType,
  TBType.FilterKey.subAdType,
  TBType.FilterKey.renderType,
];

export function parseFilterValue(field: TBType.FilterKey, value: string): Object {
  return NUMBER_FIELDS.includes(field) ? Number(value) : value;
}

function addCondition(filter: WaterfallFilter, condition: FilterRule): void {
  const value = parseFilterValue(condition.field, condition.value);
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
      const values = condition.value.split(',')
        .map((item: string) => parseFilterValue(condition.field, item.trim()))
        .filter((item: Object) => !(typeof item === 'number' && isNaN(item as number)));
      if (values.length > 0) {
        filter.in(condition.field, values);
      }
      break;
    }
  }
}

/**
 * 每个 FilterGroupRule 构建为一个 WaterfallFilter。
 * 组内多个条件连续添加，语义为 AND；多个 Filter 实例之间语义为 OR。
 */
export function buildWaterfallFilters(groups: FilterGroupRule[]): WaterfallFilter[] {
  return groups
    .filter((group: FilterGroupRule) => group.placementId !== '' && group.conditions.length > 0)
    .map((group: FilterGroupRule) => {
      const filter = new WaterfallFilter(group.placementId);
      group.conditions.forEach((condition: FilterRule) => addCondition(filter, condition));
      return filter;
    });
}

export function loadInstanceFilters(): WaterfallFilter[] {
  const json = App.load().other.instanceFilterDatas;
  if (!json) {
    return [];
  }
  return buildWaterfallFilters(deserializeFilterGroups(json));
}
