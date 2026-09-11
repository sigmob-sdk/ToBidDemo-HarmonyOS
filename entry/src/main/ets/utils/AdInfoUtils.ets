import { TBAdInfo } from '@tobid/adsdk';

/**
 * AdInfo 日志字段结构
 * 与 iOS AdInfo 字段对齐，字段统一用 Object | undefined 避免 TBType 枚举类型转换问题。
 */
interface AdInfoLogFields {
  placementId: Object | undefined;
  networkId: Object | undefined;
  networkName: Object | undefined;
  networkPlacementId: Object | undefined;
  networkAdtype: Object | undefined;
  adType: Object | undefined;
  eCPM: Object | undefined;
  pecm: Object | undefined;
  currency: Object | undefined;
  bidType: Object | undefined;
  isHeaderBidding: Object | undefined;
  loadId: Object | undefined;
  loadPriority: Object | undefined;
  playPriority: Object | undefined;
  groupId: Object | undefined;
  ruleId: Object | undefined;
  abFlag: Object | undefined;
  rewardTiming: Object | undefined;
  adsourceIndex: Object | undefined;
  isNativeAdsource: Object | undefined;
  aggrWaterfallId: Object | undefined;
  scene: Object | undefined;
  userId: Object | undefined;
  options: Object | undefined;
  networkOptions: Object | undefined;
}

/**
 * 将 TBAdInfo 格式化为 JSON 字符串
 *
 * 输出字段与 iOS AdInfo 对齐，便于 Demo 日志统一查看与对比。
 *
 * @param adInfo 广告信息对象
 * @returns JSON 字符串
 */
export function formatAdInfo(adInfo: TBAdInfo): string {
  const info: AdInfoLogFields = {
    placementId: adInfo.placementId,
    networkId: adInfo.networkId,
    networkName: adInfo.networkName,
    networkPlacementId: adInfo.networkPlacementId,
    networkAdtype: adInfo.networkAdtype,
    adType: adInfo.adType,
    eCPM: adInfo.eCPM,
    pecm: adInfo.pecm,
    currency: adInfo.currency,
    bidType: adInfo.bidType,
    isHeaderBidding: adInfo.isHeaderBidding,
    loadId: adInfo.loadId,
    loadPriority: adInfo.loadPriority,
    playPriority: adInfo.playPriority,
    groupId: adInfo.groupId,
    ruleId: adInfo.ruleId,
    abFlag: adInfo.abFlag,
    rewardTiming: adInfo.rewardTiming,
    adsourceIndex: adInfo.adsourceIndex,
    isNativeAdsource: adInfo.isNativeAdsource,
    aggrWaterfallId: adInfo.aggrWaterfallId,
    scene: adInfo.scene,
    userId: adInfo.userId,
    options: adInfo.options,
    networkOptions: adInfo.networkOptions
  };
  return JSON.stringify(info);
}
