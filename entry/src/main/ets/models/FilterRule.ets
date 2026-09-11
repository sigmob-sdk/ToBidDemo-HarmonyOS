// entry/src/main/ets/models/FilterRule.ets
import { TBType } from '@tobid/adsdk';
import { Logger } from '@sigmob/common';
import { Constants } from '../constants/Constants';

/** 过滤操作符联合类型 */
export type FilterOperator = '=' | '>' | '<' | '>=' | '<=' | 'in';

/** 同一组内的条件按 AND 关系组合。 */
export interface FilterRule {
  field: TBType.FilterKey;
  operator: FilterOperator;
  value: string;  // 统一用字符串存储，读取时按 field 类型转换（number 字段调用方负责 Number(value)）
}

/** 不同条件组之间按 OR 关系组合。 */
export interface FilterGroupRule {
  id: string;
  placementId: string;
  conditions: FilterRule[];
}

interface LegacyFilterRule extends FilterRule {
  placementId: string;
}

/**
 * 将条件组序列化为 JSON 字符串。
 */
export function serializeFilterGroups(groups: FilterGroupRule[]): string {
  if (!groups || groups.length === 0) return '[]';
  return JSON.stringify(groups);
}

/**
 * 将 JSON 字符串反序列化为条件组。
 * 兼容旧版平铺规则：每条旧规则迁移为独立组，以保持原有 OR 语义。
 */
export function deserializeFilterGroups(json: string): FilterGroupRule[] {
  try {
    const values = JSON.parse(json) as Object[];
    if (values.length === 0) {
      return [];
    }
    const first = values[0] as Record<string, Object>;
    if (Array.isArray(first['conditions'])) {
      return values as FilterGroupRule[];
    }
    const groups: FilterGroupRule[] = [];
    (values as LegacyFilterRule[]).forEach((rule: LegacyFilterRule, index: number) => {
      const condition: FilterRule = {
        field: rule.field,
        operator: rule.operator,
        value: rule.value
      };
      const group: FilterGroupRule = {
        id: `legacy-${index}`,
        placementId: rule.placementId,
        conditions: [condition]
      };
      groups.push(group);
    });
    return groups;
  } catch (e) {
    Logger.warn(Constants.TAG, `[FilterRule] deserializeFilterGroups failed: ${JSON.stringify(e)}`);
    return [];
  }
}

/** 兼容旧调用方名称。 */
export function serializeFilterRules(rules: FilterGroupRule[]): string {
  return serializeFilterGroups(rules);
}

/** 兼容旧调用方名称。 */
export function deserializeFilterRules(json: string): FilterGroupRule[] {
  return deserializeFilterGroups(json);
}
