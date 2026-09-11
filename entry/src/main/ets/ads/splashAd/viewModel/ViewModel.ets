import { HashMap } from "@kit.ArkTS";
import { TBSplashAd, TBType, WaterfallFilter } from "@tobid/adsdk";
import { Logger, toast } from "@sigmob/common";
import { App } from "../../../models/App";
import { Constants } from "../../../constants/Constants";
import { AdLoadListener, VideoListener } from "../../listeners/AdLoadListener";
import { IAdNetworkListener } from "../../listeners/AdNetworkListener";
import { InteractionListener } from "../listener/InteractionListener";
import { DemoCustomTemplateListener } from "../../../component/adViews/DemoCustomTemplateListener";
import { getInstanceCustomGroup } from "../../../utils/CustomGroupUtils";

/**
 * 开屏广告 ViewModel
 *
 * 功能说明：
 * - 管理开屏广告的生命周期（加载、展示、缓存）
 * - 支持多广告位实例管理（HashMap 缓存）
 * - 封装广告请求参数配置
 *
 * 使用流程：
 * 1. 调用 onAdLoad(placementId) 加载广告
 * 2. 等待 onAdDidLoad 回调表示加载成功
 * 3. 调用 onAdPlay(placementId) 展示广告
 *
 * 注意事项：
 * - 开屏广告每次展示后需要重新加载
 * - 建议在应用启动时展示
 */
export class ViewModel {
  /**
   * 当前广告位 ID
   */
  private placementId: string = '';
  /**
   * 广告实例缓存映射表
   * key: placementId, value: TBSplashAd 实例
   */
  private adMap: HashMap<string, TBSplashAd> = new HashMap();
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

  getFilters(): WaterfallFilter[] {
    return this.currentFilters;
  }

  set enableBottomBrand(value: boolean) {
    this.interactionListener.enableBottomBrand = value
  }

  /**
   * 加载开屏广告
   * @param placementId - 广告位 ID
   */
  onAdLoad(placementId: string) {
    this.placementId = placementId
    let splashAd = this.getAdInstance(placementId)
    splashAd.loadAd()
  }

  /**
   * 预拉取瀑布流策略（对齐 iOS SplashAdViewModel.loadWaterfall）
   */
  onLoadWaterfall(placementId: string) {
    this.placementId = placementId
    let splashAd = this.getAdInstance(placementId)
    splashAd.loadWaterfall()
  }

  /**
   * 加载开屏广告，并在加载成功后自动展示。
   */
  onAdLoadAndShow(placementId: string) {
    this.placementId = placementId
    let splashAd = this.getAdInstance(placementId)
    splashAd.loadAdAndShow(this.getDisplayOptions())
  }

  /**
   * 展示开屏广告
   * @param placementId - 广告位 ID
   *
   * 展示选项说明：
   * - sceneId: 场景 ID，用于区分不同展示场景
   * - sceneDesc: 场景描述，便于数据分析
   */
  onAdPlay(placementId: string) {
    this.placementId = placementId
    let splashAd = this.getAdInstance(placementId)
    splashAd.showAd(this.getDisplayOptions())
  }

  private getDisplayOptions(): TBType.AdDisplayOptions {
    let app = App.load()
    return {
      sceneId: app?.other?.sceneId,
      sceneDesc: app?.other?.sceneDesc
    }
  }

  /**
   * 查看 isReady 状态
   * @param placementId - 广告位 ID
   */
  onCheckReady(placementId: string) {
    let splashAd = this.getAdInstance(placementId)
    const flag = splashAd.ready()
    Logger.debug(Constants.TAG, `[entry] SplashAd isReady = ${flag}, placementId=${placementId}`)
    toast(`isReady = ${flag}`)
  }

  /**
   * 获取或创建广告实例
   * @param placementId - 广告位 ID
   * @returns TBSplashAd 实例
   *
   * 缓存策略：
   * - 如果已存在该 placementId 的实例，直接返回
   * - 如果不存在，创建新实例并缓存
   */
  getAdInstance(placementId: string): TBSplashAd {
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
      placementId: placementId, // 广告位 ID（必填）
      userId: app?.other.userId, // 用户 ID（可选，用于用户行为追踪）
      options: options                     // 自定义参数（可选）
    }

    // 创建开屏广告实例
    let instance = new TBSplashAd(request)
    instance.removeFilter()
    this.currentFilters.forEach(filter => instance.addFilter(filter))
    instance.setCustomGroup(getInstanceCustomGroup(placementId))

    // 设置各类监听器
    instance.loadListener = this.loadListener // 加载状态监听
    instance.interactionListener = this.interactionListener // 交互事件监听
    instance.adNetworkListener = this.adNetworkListener // 广告网络事件监听
    instance.videoListener = this.videoListener // 视频播放事件监听
    // 原转使用开发者自定义模板：仅开关开启时设置；未设置时 SDK 使用内部原转模板（聚合层 custom_template=0）
    if (app?.other.useCustomNativeTemplate ?? false) {
      instance.customTemplateListener = new DemoCustomTemplateListener()
    }

    // 缓存实例
    this.adMap.set(placementId, instance)
    return instance
  }

  /**
   * 销毁所有缓存的开屏广告实例（对齐 iOS 离开页面释放广告对象）
   * 会上报 destroy 埋点并释放内部资源
   */
  destroy(): void {
    this.adMap.forEach((ad: TBSplashAd) => {
      ad.destroy()
    })
    this.adMap.clear()
    this.placementId = ''
    this.currentFilters = []
  }
}
