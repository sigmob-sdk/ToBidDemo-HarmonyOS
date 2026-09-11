// entry/src/main/ets/ads/initialized/Index.ets
import { App } from "../../models/App";
import { common } from "@kit.AbilityKit";
import { Logger } from "@sigmob/common";
import { BusinessError } from "@kit.BasicServicesKit";
import { Constants } from "../../constants/Constants";
import { SDKConfigBuilder, TBSDKConfigure, TBType, ToBidAdSDK } from "@tobid/adsdk";
import { AdNetworkListener } from "./AdNetworkListener";
import { deserializeFilterGroups } from "../../models/FilterRule";
import { buildWaterfallFilters } from "../../utils/FilterUtils";
import { getAppCustomGroup, getSlotCustomGroupMap } from "../../utils/CustomGroupUtils";
import { DemoPrivacyController } from './DemoPrivacyController';

/**
 * SDK 初始化入口类（单例模式）
 */
export class SDK {
  private constructor() {}
  private static instance: SDK;

  public static getShared(): SDK {
    if (!SDK.instance) {
      SDK.instance = new SDK();
    }
    return SDK.instance;
  }

  start(ctx: common.UIAbilityContext) {
    let app = App.load();

    let sdkConfigures: TBSDKConfigure[] = [];
    if (app.other.enablePreInitSdk && app.other.preInitSdkDatas) {
      try {
        sdkConfigures = JSON.parse(app.other.preInitSdkDatas) as TBSDKConfigure[];
      } catch {
        Logger.error(Constants.TAG, 'preInitSdkDatas 解析失败');
      }
    }

    let sdkConfig = new SDKConfigBuilder()
      .appId(Constants.DEMO_APP_ID)
      .preInitConfigures(sdkConfigures)
      .adNetworkListener(new AdNetworkListener())
      .customController(new DemoPrivacyController())
      .build();

    if (app.other.userId) {
      ToBidAdSDK.setUserId(app.other.userId);
    }
    if (app.other.adult !== undefined) {
      ToBidAdSDK.setAdult(app.other.adult as TBType.Age);
    }
    if (app.other.personalized !== undefined) {
      ToBidAdSDK.setPersonalizedAdvertising(app.other.personalized as TBType.PersonalizedAdvertising);
    }
    ToBidAdSDK.setProgrammaticRecommend(app.other.programmaticRecommend ?? true);
    if (app.other.userAge !== undefined) {
      ToBidAdSDK.setUserAge(app.other.userAge);
    }

    this.syncFilters();
    this.appCustomGroup();
    this.slotCustomGroup();
    ToBidAdSDK.setPresetPlacementConfigPath('preGroup');

    ToBidAdSDK.init(ctx, sdkConfig).then(() => {
      Logger.debug(Constants.TAG, 'ToBidAdSDK 初始化成功');
    }).catch((err: BusinessError) => {
      Logger.debug(Constants.TAG, 'ToBidAdSDK 初始化失败: ' + JSON.stringify(err));
    });
  }

  /**
   * 根据当前 App 配置热更新全局过滤器。
   * 先清空再按规则重建，供启动与设置页共用。
   */
  syncFilters(): void {
    ToBidAdSDK.removeFilter();

    const app = App.load();
    if (!app.other.enableFilter || !app.other.filterDatas) {
      Logger.debug(Constants.TAG, 'syncFilters: 过滤未启用或无规则，已清空');
      return;
    }

    try {
      const filters = buildWaterfallFilters(deserializeFilterGroups(app.other.filterDatas));
      filters.forEach(filter => {
        ToBidAdSDK.addFilter(filter);
      });
      Logger.debug(Constants.TAG, 'syncFilters: 已应用 ' + filters.length.toString() + ' 个条件组');
    } catch {
      Logger.error(Constants.TAG, 'syncFilters: filterDatas 处理失败');
    }
  }

  appCustomGroup(): void {
    const group = getAppCustomGroup();
    ToBidAdSDK.initCustomGroup(group);
    Logger.debug(Constants.TAG, 'appCustomGroup keys=' + Object.keys(group).length.toString());
  }

  slotCustomGroup(): void {
    const map = getSlotCustomGroupMap();
    const keys = Object.keys(map);
    keys.forEach((placementId: string) => {
      ToBidAdSDK.initCustomGroupWithPlacementId(map[placementId], placementId);
    });
    Logger.debug(Constants.TAG, 'slotCustomGroup: ' + keys.length.toString() + ' 个广告位');
  }
}
