import { ZPRowConfig, ZPRowMode, ZPSessionConfig } from '../tools/from/ZPForm';
import { ModeType } from '../tools/from/SelectorList';
import { GroupKv, placementOptions } from './GroupToolHelper';
import {
  getSlotCustomGroup,
  putSlotCustomGroup,
  removeSlotCustomGroup
} from '../utils/CustomGroupUtils';
import { SDK } from '../ads/initialized/Index';

export class SlotCustomGroupViewModel {
  groupKey: string = '';
  groupValue: string = '';
  placementId: string = '';

  constructor() {
    const options = placementOptions();
    if (options.length > 0) {
      this.placementId = options[0].value ?? '';
    }
  }

  options(): ModeType[] {
    return placementOptions();
  }

  entries(): GroupKv[] {
    const group = getSlotCustomGroup(this.placementId);
    return Object.keys(group).map((key: string): GroupKv => {
      const item: GroupKv = { key: key, value: group[key] ?? '' };
      return item;
    });
  }

  addGroup(): string | undefined {
    if (!this.placementId) {
      return '请选择广告位';
    }
    const key = this.groupKey.trim();
    const value = this.groupValue.trim();
    if (key.length === 0 || value.length === 0) {
      return '分组Key和分组Value不能为空';
    }
    putSlotCustomGroup(this.placementId, key, value);
    return undefined;
  }

  deleteGroup(key: string): void {
    removeSlotCustomGroup(this.placementId, key);
  }

  applyGroup(): void {
    SDK.getShared().slotCustomGroup();
  }

  buildInputSection(onPlacementChanged: () => void): ZPSessionConfig {
    const options = this.options();
    const selectedIndex = Math.max(0,
      options.findIndex((option: ModeType) => option.value === this.placementId));
    const session = new ZPSessionConfig();
    session.header = '选择广告位，输入 Key-Value 后点击添加 Group';
    session.configs = [
      new ZPRowConfig()
        .title('请选择广告位')
        .mode(ZPRowMode.Selector)
        .datas(options)
        .value(selectedIndex)
        .onValueChanged((v) => {
          const next = (v as ModeType).value ?? '';
          if (next === this.placementId) {
            return;
          }
          this.placementId = next;
          onPlacementChanged();
        }),
      new ZPRowConfig()
        .title('分组Key')
        .mode(ZPRowMode.TextInput)
        .placeholder('例如 aa')
        .value(this.groupKey)
        .onValueChanged((v) => {
          this.groupKey = `${v}`;
        }),
      new ZPRowConfig()
        .title('分组Value')
        .mode(ZPRowMode.TextInput)
        .placeholder('例如 22')
        .value(this.groupValue)
        .onValueChanged((v) => {
          this.groupValue = `${v}`;
        }),
    ];
    return session;
  }
}
