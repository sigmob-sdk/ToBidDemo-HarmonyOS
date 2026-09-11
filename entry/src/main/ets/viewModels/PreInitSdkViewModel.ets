// entry/src/main/ets/viewModels/PreInitSdkViewModel.ets
import { App } from '../models/App';
import { TBSDKConfigure, TBType } from '@tobid/adsdk';
import { ModeType } from '../tools/from/SelectorList';

export class PreInitSdkViewModel {
  app: App;
  /** 当前编辑中的列表，增删改立即 save 到 Preferences */
  items: TBSDKConfigure[] = [];

  constructor() {
    this.app = App.load();
    this.items = this.loadItems();
  }

  private loadItems(): TBSDKConfigure[] {
    if (!this.app.other.preInitSdkDatas) return [];
    try {
      return JSON.parse(this.app.other.preInitSdkDatas) as TBSDKConfigure[];
    } catch {
      return [];
    }
  }

  /** 将当前 items 序列化写回 app.other 并立即落盘 */
  flush(): void {
    this.app.other.preInitSdkDatas = JSON.stringify(this.items);
    this.app.save();
  }

  addItem(item: TBSDKConfigure): void {
    this.items.push(item);
    this.flush();
  }

  removeItem(index: number): void {
    this.items.splice(index, 1);
    this.flush();
  }

  updateItem(index: number, item: TBSDKConfigure): void {
    this.items[index] = item;
    this.flush();
  }

  /** 返回渠道选择器可用选项 */
  adnOptions(): ModeType[] {
    return [
      { id: TBType.Adn.sigmob,  name: 'Sigmob (9)' },
      { id: TBType.Adn.csj,     name: '穿山甲 CSJ (13)' },
      { id: TBType.Adn.gdt,     name: '腾讯优量汇 GDT (16)' },
      { id: TBType.Adn.kuaishou,name: '快手 KS (19)' },
      { id: TBType.Adn.gromore, name: 'GroMore (22)' },
      { id: TBType.Adn.huawei,  name: '华为 (25)' },
    ];
  }

  /** 根据 adnId 找到选项索引 */
  adnOptionIndex(adnId: number): number {
    return this.adnOptions().findIndex(o => o.id === adnId);
  }
}
