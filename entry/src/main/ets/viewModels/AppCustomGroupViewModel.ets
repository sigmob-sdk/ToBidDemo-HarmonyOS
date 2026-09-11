import { ZPRowConfig, ZPRowMode, ZPSessionConfig } from '../tools/from/ZPForm';
import {
  getAppCustomGroup,
  putAppCustomGroup,
  removeAppCustomGroup
} from '../utils/CustomGroupUtils';
import { GroupKv } from './GroupToolHelper';
import { SDK } from '../ads/initialized/Index';

export class AppCustomGroupViewModel {
  groupKey: string = '';
  groupValue: string = '';

  entries(): GroupKv[] {
    const group = getAppCustomGroup();
    return Object.keys(group).map((key: string): GroupKv => {
      const item: GroupKv = { key: key, value: group[key] ?? '' };
      return item;
    });
  }

  addGroup(): string | undefined {
    const key = this.groupKey.trim();
    const value = this.groupValue.trim();
    if (key.length === 0 || value.length === 0) {
      return '分组Key和分组Value不能为空';
    }
    putAppCustomGroup(key, value);
    return undefined;
  }

  deleteGroup(key: string): void {
    removeAppCustomGroup(key);
  }

  applyGroup(): void {
    SDK.getShared().appCustomGroup();
  }

  buildInputSection(): ZPSessionConfig {
    const session = new ZPSessionConfig();
    session.header = '输入 Key-Value 后，点击添加 Group';
    session.configs = [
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
