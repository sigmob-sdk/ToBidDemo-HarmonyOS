import { AssetUtil, PreferencesUtil } from "@sigmob/common";
import util from '@ohos.util';
import { Constants } from "../constants/Constants";
import { GlobalContext } from "../utils/GlobalContext";

let curApp: App | undefined;

/** Demo 配置走 Preferences，避免 AssetStore 明文 1024 字节上限导致大配置写失败 */
const APP_PREFS_NAME = 'demo_app_model';
const APP_PREFS_KEY = 'app_model_str';

export enum AdSlotType {
  none = 0,
  rewardVideoAd = 1,
  splashAd = 2,
  nativeAd = 5,
  intersititialAd = 4,
  bannerAd = 7,
}

export enum BiddingType {
  normal = 0,
  bidding = 1,
}

export interface Other {
  playingLoad?: boolean;
  useNewInstance?: boolean;
  loadCount?: number;
  sceneId?: string;
  sceneDesc?: string;
  userAge?: number;
  userId?: string;
  adult?: number;
  personalized?: number;
  /** 是否允许推荐程序化广告，默认 true */
  programmaticRecommend?: boolean;

  isCanUseLocation?: boolean;
  customLatitude?: number;
  customLongitude?: number;
  isCanUseOaid?: boolean;
  isCanUseSensor?: boolean;
  customOaid?: string;
  enablePreInitSdk?: boolean;
  preInitSdkDatas?: string;
  enableFilter?: boolean;
  filterDatas?: string;
  /** Load 广告对象级过滤条件组。 */
  instanceFilterDatas?: string;
  /** 原转广告使用开发者自定义模板（Demo 自定义布局，区别于 SDK 内置模板） */
  useCustomNativeTemplate?: boolean;
}

export class SlotId {
  adSlotId: string = '';
  name: string = '';
  adType: number = 0;
  bidType: number = 0;

  static fromJSON(data: string): SlotId {
    let slotId = new SlotId();
    let item: Record<string, Object> = JSON.parse(data);
    slotId.adSlotId = String(item['adSlotId'] ?? '');
    slotId.name = String(item['name'] ?? '');
    if (item['adType'] !== undefined) {
      slotId.adType = Number(item['adType']);
    }
    if (item['bidType'] !== undefined) {
      slotId.bidType = Number(item['bidType']);
    }
    return slotId;
  }

  static fromJSONArray(data: string): SlotId[] {
    let items: Object[] = JSON.parse(data);
    let arr: SlotId[] = [];
    for (let i = 0; i < items.length; i++) {
      arr.push(SlotId.fromJSON(JSON.stringify(items[i])));
    }
    return arr;
  }

  static fromPlacementFile(data: string, adType: number): SlotId[] {
    let arr = SlotId.fromJSONArray(data);
    for (let i = 0; i < arr.length; i++) {
      arr[i].adType = adType;
    }
    return arr;
  }

  displayName(): string {
    if (this.name.length > 0) {
      return this.name;
    }
    return this.adSlotId;
  }
}

export class App {
  id: number = 0;
  appId: number = Number(Constants.DEMO_APP_ID);
  appKey: string = '';
  udid: string = '';
  slotIds: Array<SlotId> = [];
  other: Other = {};

  static fromJSON(data: string): App {
    let item: Record<string, Object> = JSON.parse(data);
    let app = new App();
    app.id = Number(item['id'] ?? 0);
    app.appId = Number(item['appId'] ?? Constants.DEMO_APP_ID);
    app.appKey = String(item['appKey'] ?? '');
    app.udid = String(item['udid'] ?? '');
    if (item['slotIds']) {
      app.slotIds = SlotId.fromJSONArray(JSON.stringify(item['slotIds']));
    }
    if (item['other']) {
      app.other = item['other'] as Other;
    }
    return app;
  }

  save() {
    let data = JSON.stringify(this);
    PreferencesUtil.putSync(APP_PREFS_KEY, data, APP_PREFS_NAME);
    curApp = this;
  }

  static load(): App {
    if (curApp) {
      return curApp;
    }
    let app = new App();
    app.appId = Number(Constants.DEMO_APP_ID);
    let content = App.readPersisted();
    if (content) {
      let stored = App.fromJSON(content);
      app.other = stored.other;
    }
    app.slotIds = App.loadBuiltinSlots();
    curApp = app;
    return app;
  }

  private static loadBuiltinSlots(): SlotId[] {
    const result: SlotId[] = [];
    App.appendSlots(result, Constants.POS_ID_SPLASH, AdSlotType.splashAd);
    App.appendSlots(result, Constants.POS_ID_REWARD, AdSlotType.rewardVideoAd);
    App.appendSlots(result, Constants.POS_ID_INTERSTITIAL, AdSlotType.intersititialAd);
    App.appendSlots(result, Constants.POS_ID_NATIVE, AdSlotType.nativeAd);
    App.appendSlots(result, Constants.POS_ID_BANNER, AdSlotType.bannerAd);
    return result;
  }

  private static appendSlots(out: SlotId[], fileName: string, adType: number): void {
    const loaded = App.readPlacementFile(fileName, adType);
    for (let i = 0; i < loaded.length; i++) {
      out.push(loaded[i]);
    }
  }

  private static readPlacementFile(fileName: string, adType: number): SlotId[] {
    try {
      const ctx = GlobalContext.getContext().context();
      const buffer = ctx.resourceManager.getRawFileContentSync(fileName);
      const decoder = util.TextDecoder.create('utf-8', { ignoreBOM: true });
      const text = decoder.decodeToString(buffer, { stream: true });
      return SlotId.fromPlacementFile(text, adType);
    } catch {
      return [];
    }
  }

  private static readPersisted(): string {
    let content = PreferencesUtil.getStringSync(APP_PREFS_KEY, '', APP_PREFS_NAME);
    if (content) {
      return content;
    }
    content = AssetUtil.getSync(APP_PREFS_KEY);
    if (content) {
      PreferencesUtil.putSync(APP_PREFS_KEY, content, APP_PREFS_NAME);
    }
    return content;
  }
}
