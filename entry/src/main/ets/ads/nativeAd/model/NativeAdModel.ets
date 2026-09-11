import { Logger } from '@sigmob/common';
import { TBAdInfo, TBNativeAd, TBNativeAdLoader, TBType, WaterfallFilter } from '@tobid/adsdk';
import { Constants } from '../../../constants/Constants';
import {
  AutoLoadAdStorage,
  NativeAdDislikeListener,
  NativeAdInteractListener,
  NativeAdLoaderListener,
  NativeAdVideoListener
} from '../listeners/NativeAdListeners';
import { buildNativeAdRequest } from './NativeAdRequest';
import { IAdNetworkListener } from '../../listeners/AdNetworkListener';
import { getInstanceCustomGroup } from '../../../utils/CustomGroupUtils';


/**
 * 列表数据项类型
 */
export interface ListItemData {
  id: string;
  type: 'content' | 'ad';
  title?: string;
  desc?: string;
  imageUrl?: string;
  author?: string;
  time?: string;
  nativeAd?: TBNativeAd;
}


/**
 * 原生广告数据模型
 * 使用缓存机制管理 TBNativeAdLoader 实例
 * 支持播放中自动加载的广告数据优先使用
 */
export class NativeAdModel {
  // 静态缓存映射表，用于缓存 TBNativeAdLoader 实例
  private static adLoaderCache: Map<string, TBNativeAdLoader> = new Map();
  // 当前过滤器（由页面 InlineFilterView 更新）
  private static currentFilters: WaterfallFilter[] = [];
  private adLoader: TBNativeAdLoader | null = null;
  private readonly AD_INTERVAL: number = 5; // 每5条内容插入1条广告
  private adNetworkListener = new IAdNetworkListener()

  /**
   * 更新过滤器（由页面 InlineFilterView 调用）
   */
  static updateFilters(filters: WaterfallFilter[]): void {
    NativeAdModel.currentFilters = filters;
    NativeAdModel.adLoaderCache.forEach((loader) => {
      loader.removeFilter();
      NativeAdModel.currentFilters.forEach(filter => loader.addFilter(filter));
    });
  }

  static updateCustomGroup(group: Record<string, string>): void {
    NativeAdModel.adLoaderCache.forEach((loader) => {
      loader.setCustomGroup(group);
    });
  }

  static getFilters(): WaterfallFilter[] {
    return NativeAdModel.currentFilters;
  }

  /**
   * 从缓存获取 TBNativeAdLoader 实例
   * @param adUnitId 广告位ID
   * @returns 缓存的 TBNativeAdLoader 实例，如果不存在则返回 null
   */
  private static loaderCacheKey(adUnitId: string, width?: number, height?: number): string {
    if (width !== undefined && height !== undefined && width > 0 && height > 0) {
      return `${adUnitId}|${width}x${height}`;
    }
    return `${adUnitId}|default`;
  }

  private static getCachedAdLoader(adUnitId: string, width?: number, height?: number): TBNativeAdLoader | null {
    const key = NativeAdModel.loaderCacheKey(adUnitId, width, height);
    return NativeAdModel.adLoaderCache.get(key) || null;
  }

  /**
   * 缓存 TBNativeAdLoader 实例
   * @param adUnitId 广告位ID
   * @param adLoader TBNativeAdLoader 实例
   */
  private static cacheAdLoader(
    adUnitId: string,
    adLoader: TBNativeAdLoader,
    width?: number,
    height?: number
  ): void {
    const key = NativeAdModel.loaderCacheKey(adUnitId, width, height);
    NativeAdModel.adLoaderCache.set(key, adLoader);
  }

  /**
   * 创建新的 TBNativeAdLoader 实例
   * @param adUnitId 广告位ID
   * @returns 新创建的 TBNativeAdLoader 实例
   */
  private static createAdLoader(adUnitId: string, width?: number, height?: number): TBNativeAdLoader {
    const request: TBType.AdRequest = buildNativeAdRequest(adUnitId, width, height);
    const loader = new TBNativeAdLoader(request);
    loader.removeFilter();
    NativeAdModel.currentFilters.forEach(filter => loader.addFilter(filter));
    loader.setCustomGroup(getInstanceCustomGroup(adUnitId));
    return loader;
  }

  /**
   * 加载单个原生广告
   * 优先使用自动加载的广告数据，如果没有则调用 load 接口加载
   * @param adUnitId 广告位ID
   * @param onSuccess 成功回调
   * @param onError 失败回调
   */
  loadNativeAd(
    adUnitId: string,
    onSuccess: (ad: TBNativeAd) => void,
    onError: (error: string) => void,
    width?: number,
    height?: number
  ): void {
    // 优先检查是否有自动加载的广告数据
    const hasCustomSize = width !== undefined && height !== undefined && width > 0 && height > 0;
    const autoLoadedAd = hasCustomSize ? undefined : AutoLoadAdStorage.poll(adUnitId);
    if (autoLoadedAd) {
      // 有自动加载的广告，直接返回
      onSuccess(autoLoadedAd);
      return;
    }

    // 没有自动加载的广告，从缓存获取或创建 TBNativeAdLoader
    let cachedLoader = NativeAdModel.getCachedAdLoader(adUnitId, width, height);

    if (!cachedLoader) {
      // 没有缓存，创建新实例
      cachedLoader = NativeAdModel.createAdLoader(adUnitId, width, height);
      // 存入缓存
      NativeAdModel.cacheAdLoader(adUnitId, cachedLoader, width, height);
    }

    this.adLoader = cachedLoader;

    // 使用实现类创建监听器，传入adUnitId用于存储自动加载的广告
    const listener = new NativeAdLoaderListener(adUnitId, onSuccess, onError);

    // 设置监听器并加载广告
    this.adLoader.loadListener = listener;
    this.adLoader.adNetworkListener = this.adNetworkListener;
    this.adLoader.loadAd();
  }

  /**
   * 为原生广告设置交互、视频和Dislike监听器
   * @param nativeAd 原生广告对象
   * @param onClose 渠道回调关闭时的处理，模板渲染下这是唯一的关闭入口
   */
  setAdListeners(nativeAd: TBNativeAd, onClose?: () => void): void {
    // 设置交互监听器
    nativeAd.interactListener = new NativeAdInteractListener(onClose);

    // 设置视频监听器
    nativeAd.videoListener = new NativeAdVideoListener();

    // 设置Dislike监听器
    nativeAd.dislikeListener = new NativeAdDislikeListener();
  }

  /**
   * 清除指定广告位的缓存
   * @param adUnitId 广告位ID
   */
  static clearCache(adUnitId: string): void {
    const keyPrefix = `${adUnitId}|`;
    NativeAdModel.adLoaderCache.forEach((loader, key) => {
      if (key.startsWith(keyPrefix)) {
        loader.destroy();
        NativeAdModel.adLoaderCache.delete(key);
      }
    });
    AutoLoadAdStorage.clear(adUnitId);
    Logger.debug(Constants.TAG, `清除 TBNativeAdLoader 缓存，adUnitId: ${adUnitId}`);
  }

  static getCacheAdInfoList(adUnitId: string): TBAdInfo[] {
    const result: TBAdInfo[] = [];
    const keyPrefix = `${adUnitId}|`;
    NativeAdModel.adLoaderCache.forEach((loader, key) => {
      if (key.startsWith(keyPrefix)) {
        result.push(...loader.getCacheAdInfoList());
      }
    });
    return result;
  }

  static ready(adUnitId: string): boolean {
    const keyPrefix = `${adUnitId}|`;
    let result = false;
    let checked = false;
    NativeAdModel.adLoaderCache.forEach((loader, key) => {
      if (!checked && key.startsWith(keyPrefix)) {
        checked = true;
        result = loader.ready();
      }
    });
    return result;
  }

  /**
   * 清除所有缓存
   */
  static clearAllCache(): void {
    NativeAdModel.adLoaderCache.forEach((loader, adUnitId) => {
      loader.destroy();
      Logger.debug(Constants.TAG, `清除 TBNativeAdLoader 缓存，adUnitId: ${adUnitId}`);
    });
    NativeAdModel.adLoaderCache.clear();
    AutoLoadAdStorage.clearAll();
    Logger.debug(Constants.TAG, '清除所有 TBNativeAdLoader 缓存');
  }

  /**
   * 生成Mock内容数据
   */
  generateMockData(page: number, pageSize: number): ListItemData[] {
    const data: ListItemData[] = [];
    const startIndex = (page - 1) * pageSize;

    for (let i = 0; i < pageSize; i++) {
      const index = startIndex + i;

      // 每 AD_INTERVAL 条内容后插入广告位
      if (i > 0 && i % this.AD_INTERVAL === 0) {
        data.push({
          id: `ad_${page}_${i}`,
          type: 'ad'
        });
      }

      // 内容数据
      data.push({
        id: `content_${index}`,
        type: 'content',
        title: this.getMockTitle(index),
        desc: this.getMockDesc(index),
        imageUrl: `https://picsum.photos/300/200?random=${index + 1}`,
        author: this.getMockAuthor(index),
        time: this.getMockTime(index)
      });
    }

    return data;
  }

  /**
   * 获取Mock标题
   */
  private getMockTitle(index: number): string {
    const titles: string[] = [
      '探索未知的宇宙奥秘',
      '美食探店：城市角落的隐藏美味',
      '科技前沿：AI如何改变我们的生活',
      '旅行日记：漫步在欧洲古老街道',
      '健康生活：每天十分钟的健身秘诀',
      '投资理财：新手入门指南',
      '宠物日常：猫咪的搞笑瞬间',
      '摄影技巧：如何拍出大片感',
      '职场经验：高效工作方法论',
      '读书分享：本月推荐书单'
    ];
    return titles[index % titles.length];
  }

  /**
   * 获取Mock描述
   */
  private getMockDesc(index: number): string {
    const descs: string[] = [
      '在这个充满无限可能的宇宙中，我们不断探索着未知的边界...',
      '今天带大家探访一家藏在巷子里的老字号，味道绝对让你惊喜...',
      '人工智能技术正在以惊人的速度发展，让我们一起看看最新的突破...',
      '走在石板路上，感受历史的沉淀，每一砖每一瓦都在诉说着故事...',
      '不需要复杂的器械，只需要每天十分钟，就能拥有健康的身体...',
      '理财不是富人的专利，每个人都可以通过学习实现财富增长...',
      '看着它们慵懒的样子，所有的烦恼都烟消云散了...',
      '掌握这些技巧，你也能拍出让人惊艳的照片...',
      '时间管理是职场人的必修课，学会这些方法让效率翻倍...',
      '一本好书可以陪伴我们度过美好的时光，这些书值得一读...'
    ];
    return descs[index % descs.length];
  }

  /**
   * 获取Mock作者
   */
  private getMockAuthor(index: number): string {
    const authors: string[] = ['小明', '小红', '张三', '李四', '王五', '赵六', '陈七', '刘八'];
    return authors[index % authors.length];
  }

  /**
   * 获取Mock时间
   */
  private getMockTime(index: number): string {
    const hours = Math.floor(Math.random() * 24);
    const minutes = Math.floor(Math.random() * 60);
    return `${hours.toString().padStart(2, '0')}:${minutes.toString().padStart(2, '0')}`;
  }
}

export const nativeAdModel = new NativeAdModel();
