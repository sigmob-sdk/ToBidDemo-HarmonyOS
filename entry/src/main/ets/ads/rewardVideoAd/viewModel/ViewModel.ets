import { HashMap } from "@kit.ArkTS";
import { TBRewardVideoAd, TBType, WaterfallFilter } from "@tobid/adsdk";
import { Logger, toast } from "@sigmob/common";
import { App } from "../../../models/App";
import { Constants } from "../../../constants/Constants";
import { AdLoadListener, VideoListener } from "../../listeners/AdLoadListener";
import { IAdNetworkListener } from "../../listeners/AdNetworkListener";
import { InteractionListener } from "../listener/interactionListener";
import { DemoCustomTemplateListener } from "../../../component/adViews/DemoCustomTemplateListener";
import { getInstanceCustomGroup } from "../../../utils/CustomGroupUtils";

/**
 * 激励视频广告 ViewModel
 * 
 * 功能说明：
 * - 管理激励视频广告的生命周期（加载、展示、缓存）
 * - 支持多广告位实例管理（HashMap 缓存）
 * - 封装广告请求参数配置
 * 
 * 使用流程：
 * 1. 调用 onAdLoad(placementId) 加载广告
 * 2. 等待 onAdDidLoad 回调表示加载成功
 * 3. 调用 onAdPlay(placementId) 展示广告
 * 4. 监听 onRewardArrived 回调发放奖励
 * 
 * 注意事项：
 * - 激励视频广告展示后需要重新加载才能再次展示
 * - 务必在 onRewardArrived 回调中发放奖励，不要依赖 onAdClose
 * - 建议在游戏关卡奖励、道具获取等场景使用
 */
export class ViewModel {
  /**
   * 当前广告位 ID
   */
  private placementId: string = '';
  
  /**
   * 广告实例缓存映射表
   * key: placementId, value: TBRewardVideoAd 实例
   */
  private adMap: HashMap<string, TBRewardVideoAd> = new HashMap();
  
  /**
   * 广告加载监听器
   */
  private loadListener = new AdLoadListener();
  
  /**
   * 广告交互监听器
   */
  private interactionListener = new InteractionListener()
  
  /**
   * 广告网络监听器
   */
  private adNetworkListener = new IAdNetworkListener()

  /**
   * 视频播放监听器
   */
  private videoListener = new VideoListener()

  private currentFilters: WaterfallFilter[] = [];

  /**
   * 更新过滤器（由 InlineFilterView 调用）
   * @param placementId - 当前广告位
   * @param filters - 新的过滤器数组
   */
  updateFilters(placementId: string, filters: WaterfallFilter[]): void {
    this.currentFilters = filters
    if (placementId && this.adMap.hasKey(placementId)) {
      const instance = this.adMap.get(placementId)
      instance.removeFilter()
      this.currentFilters.forEach(filter => instance.addFilter(filter))
    }
  }

  updateCustomGroup(placementId: string, group: Record<string, string>): void {
    if (placementId && this.adMap.hasKey(placementId)) {
      this.adMap.get(placementId).setCustomGroup(group)
    }
  }

  /**
   * 获取当前过滤器
   */
  getFilters(): WaterfallFilter[] {
    return this.currentFilters;
  }

  /**
   * 加载激励视频广告
   * @param placementId - 广告位 ID
   */
  onAdLoad(placementId: string) {
    this.placementId = placementId
    let rewardVideoAd = this.getAdInstance(placementId)
    rewardVideoAd.loadAd()
  }

  /**
   * 展示激励视频广告
   * @param placementId - 广告位 ID
   * 
   * 展示选项说明：
   * - sceneId: 场景 ID，用于区分不同展示场景（如关卡结束、道具获取等）
   * - sceneDesc: 场景描述，便于数据分析
   */
  onAdPlay(placementId: string) {
    this.placementId = placementId
    let app = App.load()
    
    // 构建展示选项
    let options: TBType.AdDisplayOptions = {
      sceneId: app?.other?.sceneId,
      sceneDesc: app?.other?.sceneDesc
    }
    
    let rewardVideoAd = this.getAdInstance(placementId)
    // 对齐 iOS playAd 前 resetRequestOptions：写死重置自定义参数（QA 测试入口），
    // 播放中触发的自动加载（next）请求将携带此参数，验证播放中加载参数重置生效
    rewardVideoAd.request.options = { 'test_key': 'value_before_play' }
    Logger.info(Constants.TAG,
      `[entry] RewardVideoAd set requestOptions onPlay=${JSON.stringify(rewardVideoAd.request.options)}, placementId=${placementId}`)
    rewardVideoAd.showAd(options)
  }

  /**
   * 查看 isReady 状态
   * @param placementId - 广告位 ID
   */
  onCheckReady(placementId: string) {
    let rewardVideoAd = this.getAdInstance(placementId)
    const flag = rewardVideoAd.ready()
    Logger.debug(Constants.TAG, `[entry] RewardVideoAd isReady = ${flag}, placementId=${placementId}`)
    toast(`isReady = ${flag}`)
  }

  /**
   * 获取或创建广告实例
   * @param placementId - 广告位 ID
   * @returns TBRewardVideoAd 实例
   * 
   * 缓存策略：
   * - 如果已存在该 placementId 的实例，直接返回
   * - 如果不存在，创建新实例并缓存
   */
  private getAdInstance(placementId: string): TBRewardVideoAd {
    // 检查缓存中是否已存在
    if (this.adMap.hasKey(placementId)) {
      return this.adMap.get(placementId)
    }
    
    // 构建自定义参数（可选，用于透传额外信息到广告渠道）
    let options: Record<string, string> = {
      'name': 'codi',
      'id': 't6xu'
    };
    
    let app = App.load()
    
    // 构建广告请求参数
    let request: TBType.AdRequest = {
      placementId: placementId,           // 广告位 ID（必填）
      userId: app?.other.userId,          // 用户 ID（可选，用于用户行为追踪）
      options: options                     // 自定义参数（可选）
    }
    
    // 创建激励视频广告实例
    let instance = new TBRewardVideoAd(request)
    // 应用当前过滤器
    instance.removeFilter()
    this.currentFilters.forEach(filter => instance.addFilter(filter))
    instance.setCustomGroup(getInstanceCustomGroup(placementId))
    
    // 设置各类监听器
    instance.loadListener = this.loadListener           // 加载状态监听
    instance.interactionListener = this.interactionListener  // 交互事件监听
    instance.adNetworkListener = this.adNetworkListener // 广告网络事件监听
    instance.videoListener = this.videoListener         // 视频播放事件监听
    // 原转使用开发者自定义模板：仅开关开启时设置；未设置时 SDK 使用内部原转模板（聚合层 custom_template=0）
    if (app?.other.useCustomNativeTemplate ?? false) {
      instance.customTemplateListener = new DemoCustomTemplateListener()
    }
    
    // 缓存实例
    this.adMap.set(placementId, instance)
    return instance
  }

  /**
   * 销毁所有缓存的激励视频广告实例（对齐 iOS 离开页面释放广告对象）
   * 会上报 destroy 埋点并释放内部资源
   */
  destroy(): void {
    this.adMap.forEach((ad: TBRewardVideoAd) => {
      ad.destroy()
    })
    this.adMap.clear()
    this.placementId = ''
    this.currentFilters = []
  }
}
