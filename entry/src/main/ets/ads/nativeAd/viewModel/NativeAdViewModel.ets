import { TBNativeAd } from '@tobid/adsdk';
import { nativeAdModel, ListItemData, NativeAdModel } from '../model/NativeAdModel';
import { Logger } from '@sigmob/common';
import { Constants } from '../../../constants/Constants';
import { formatAdInfo } from '../../../utils/AdInfoUtils';
import { IAdNetworkListener } from '../../listeners/AdNetworkListener';

/**
 * ViewModel 回调接口
 */
export interface NativeAdViewModelCallbacks {
  onListDataChanged?: (data: ListItemData[]) => void;
  onListLoadingStateChanged?: (isLoading: boolean) => void;
  onListAdError?: (error: string) => void;
  onLoadingMoreStateChanged?: (isLoadingMore: boolean) => void;
  onHasMoreDataChanged?: (hasMore: boolean) => void;
  onViewStateChanged?: (isInList: boolean) => void;
  onCurrentAdChanged?: (ad: TBNativeAd | undefined) => void;
  onSimpleAdLoadingStateChanged?: (isLoading: boolean) => void;
  onSimpleAdError?: (error: string) => void;
  onSimpleAdVisibleChanged?: (isVisible: boolean) => void;
}

/**
 * 原生广告 ViewModel
 */
export class NativeAdViewModel {
  // 广告位ID
  private adSlotId: string = '';

  // 列表广告相关
  private listData: ListItemData[] = [];
  private isListLoading: boolean = false;
  private listAdError: string = '';
  private isLoadingMore: boolean = false;
  private hasMoreData: boolean = true;
  private currentPage: number = 1;
  private readonly PAGE_SIZE: number = 10;

  // 当前是否在列表视图
  private isInListView: boolean = false;

  // 正在加载的广告ID集合，防止重复加载
  private loadingAdIds: Set<string> = new Set();

  // 回调函数
  private onListDataChanged?: (data: ListItemData[]) => void;
  private onListLoadingStateChanged?: (isLoading: boolean) => void;
  private onListAdError?: (error: string) => void;
  private onLoadingMoreStateChanged?: (isLoadingMore: boolean) => void;
  private onHasMoreDataChanged?: (hasMore: boolean) => void;
  private onViewStateChanged?: (isInList: boolean) => void;
  private onCurrentAdChanged?: (ad: TBNativeAd | undefined) => void;
  private onSimpleAdLoadingStateChanged?: (isLoading: boolean) => void;
  private onSimpleAdError?: (error: string) => void;
  private onSimpleAdVisibleChanged?: (isVisible: boolean) => void;
  private currentAd?: TBNativeAd;

  /**
   * 设置回调函数
   */
  setCallbacks(callbacks: NativeAdViewModelCallbacks): void {
    this.onListDataChanged = callbacks.onListDataChanged;
    this.onListLoadingStateChanged = callbacks.onListLoadingStateChanged;
    this.onListAdError = callbacks.onListAdError;
    this.onLoadingMoreStateChanged = callbacks.onLoadingMoreStateChanged;
    this.onHasMoreDataChanged = callbacks.onHasMoreDataChanged;
    this.onViewStateChanged = callbacks.onViewStateChanged;
    this.onCurrentAdChanged = callbacks.onCurrentAdChanged;
    this.onSimpleAdLoadingStateChanged = callbacks.onSimpleAdLoadingStateChanged;
    this.onSimpleAdError = callbacks.onSimpleAdError;
    this.onSimpleAdVisibleChanged = callbacks.onSimpleAdVisibleChanged;
  }

  /**
   * 显示列表视图
   */
  showListView(): void {
    this.isInListView = true;
    this.onViewStateChanged?.(true);
    this.loadListData();
  }

  /**
   * 返回选择页面
   */
  backToSelection(): void {
    this.isInListView = false;
    this.onViewStateChanged?.(false);
  }

  /**
   * 设置广告位ID
   */
  setAdSlotId(slotId: string): void {
    this.adSlotId = slotId;
  }

  /**
   * 获取广告位ID
   */
  getAdSlotId(): string {
    return this.adSlotId;
  }

  loadSimpleAd(width?: number, height?: number): void {
    if (!this.adSlotId) {
      this.onSimpleAdError?.('请先选择广告位');
      return;
    }
    this.destroyCurrentAd();
    this.onSimpleAdLoadingStateChanged?.(true);
    nativeAdModel.loadNativeAd(
      this.adSlotId,
      (ad: TBNativeAd) => {
        nativeAdModel.setAdListeners(ad, () => this.destroyCurrentAd());
        this.currentAd = ad;
        this.onCurrentAdChanged?.(ad);
        this.onSimpleAdLoadingStateChanged?.(false);
      },
      (error: string) => {
        this.onSimpleAdLoadingStateChanged?.(false);
        this.onSimpleAdError?.(error);
      },
      width,
      height
    );
  }

  showCurrentAd(): boolean {
    if (!this.currentAd) {
      this.onSimpleAdError?.('请先加载广告');
      return false;
    }
    if (!this.currentAd.ready()) {
      this.onSimpleAdError?.('广告无法展示，isReady = false');
      return false;
    }
    this.onSimpleAdVisibleChanged?.(true);
    return true;
  }

  destroyCurrentAd(): void {
    // 对齐 iOS：销毁当前展示视图并清空竞胜广告引用，Loader 缓存由页面退出时统一释放。
    this.onSimpleAdVisibleChanged?.(false);
    this.currentAd = undefined;
    this.onCurrentAdChanged?.(undefined);
  }

  getIsReadyState(): boolean {
    if (this.currentAd) {
      return this.currentAd.ready();
    }
    return NativeAdModel.ready(this.adSlotId);
  }

  getAdInfo(): string {
    if (!this.currentAd) {
      return '无法获取广告对象';
    }
    return formatAdInfo(this.currentAd.adInfo);
  }

  getCacheAdInfo(): string {
    const infos = NativeAdModel.getCacheAdInfoList(this.adSlotId);
    if (infos.length === 0) {
      return '暂无缓存广告信息';
    }
    return infos.map(info => formatAdInfo(info)).join(',');
  }

  // ==================== 列表广告相关 ====================

  /**
   * 获取列表数据
   */
  getListData(): ListItemData[] {
    return this.listData;
  }

  /**
   * 是否正在加载列表
   */
  getListLoadingState(): boolean {
    return this.isListLoading;
  }

  /**
   * 是否正在加载更多
   */
  isLoadingMoreData(): boolean {
    return this.isLoadingMore;
  }

  /**
   * 是否有更多数据
   */
  hasMoreListData(): boolean {
    return this.hasMoreData;
  }

  /**
   * 加载列表数据
   */
  loadListData(): void {
    this.isListLoading = true;
    this.onListLoadingStateChanged?.(true);
    this.currentPage = 1;
    this.listData = [];
    this.hasMoreData = true;

    // 模拟加载数据
    const newData = nativeAdModel.generateMockData(this.currentPage, this.PAGE_SIZE);
    this.listData = newData;
    this.isListLoading = false;
    this.onListLoadingStateChanged?.(false);
    this.onListDataChanged?.(this.listData);
    // 加载广告填充广告位
    this.loadAdsForData(newData);
  }

  /**
   * 加载更多数据
   */
  loadMoreListData(): void {
    if (this.isLoadingMore || !this.hasMoreData) {
      return;
    }

    this.isLoadingMore = true;
    this.onLoadingMoreStateChanged?.(true);
    this.currentPage++;
    const newData = nativeAdModel.generateMockData(this.currentPage, this.PAGE_SIZE);

    if (newData.length === 0) {
      this.hasMoreData = false;
      this.onHasMoreDataChanged?.(false);
    } else {
      this.listData = this.listData.concat(newData);
      this.onListDataChanged?.(this.listData);
      // 为新数据加载广告
      this.loadAdsForData(newData);
    }

    this.isLoadingMore = false;
    this.onLoadingMoreStateChanged?.(false);
  }

  /**
   * 获取列表广告错误信息
   */
  getListAdError(): string {
    return this.listAdError;
  }

  /**
   * 清除列表广告错误
   */
  clearListAdError(): void {
    this.listAdError = '';
  }

  /**
   * 重新加载列表广告
   */
  reloadListAds(): void {
    this.listAdError = '';
    this.loadAdsForData(this.listData);
  }

  /**
   * 为数据加载广告
   */
  private loadAdsForData(data: ListItemData[]): void {
    if (!this.adSlotId) {
      this.listAdError = '广告位ID未设置';
      Logger.error(Constants.TAG, this.listAdError);
      this.onListAdError?.(this.listAdError);
      return;
    }

    // 过滤出需要加载广告且不在加载中的项
    const adItems = data.filter(item =>
      item.type === 'ad' &&
      !item.nativeAd &&
      !this.loadingAdIds.has(item.id)
    );

    if (adItems.length === 0) {
      return;
    }

    let errorCount = 0;
    const totalAds = adItems.length;

    adItems.forEach((adItem) => {
      // 标记为正在加载
      this.loadingAdIds.add(adItem.id);

      nativeAdModel.loadNativeAd(
        this.adSlotId,
        (ad: TBNativeAd) => {
          // 移除加载中标记
          this.loadingAdIds.delete(adItem.id);

          // 为广告设置监听器；模板渲染时关闭按钮由渠道绘制，只能靠 onAdClose 摘掉卡片
          nativeAdModel.setAdListeners(ad, () => this.removeListAd(adItem.id));

          const index = this.listData.findIndex(item =>
            item.type === 'ad' &&
            item.id === adItem.id
          );

          if (index !== -1) {
            this.listData[index].nativeAd = ad;
            this.onListDataChanged?.([...this.listData]);
          }
        },
        (error: string) => {
          // 移除加载中标记
          this.loadingAdIds.delete(adItem.id);

          errorCount++;
          Logger.error(Constants.TAG, `列表广告加载失败: ${error}`);
          if (errorCount === totalAds) {
            this.listAdError = `广告加载失败: ${error}`;
            this.onListAdError?.(this.listAdError);
          }
        }
      );
    });
  }

  /**
   * 从列表中移除指定广告（关闭按钮）
   */
  removeListAd(adId: string): void {
    const index = this.listData.findIndex(item => item.id === adId);
    if (index === -1) {
      return;
    }
    const item = this.listData[index];
    try {
      item.nativeAd?.destroy();
    } catch (_) {
    }
    item.nativeAd = undefined;
    this.listData = this.listData.filter(data => data.id !== adId);
    this.onListDataChanged?.([...this.listData]);
  }

  /**
   * 释放所有列表广告资源
   */
  destroyListAds(): void {
    
    this.listData.forEach(item => {
      if (item.type === 'ad' && item.nativeAd) {
        item.nativeAd.destroy();
        item.nativeAd = undefined;
      }
    });
  }

  /**
   * 释放所有资源
   */
  destroy(): void {
    this.destroyCurrentAd();
    this.destroyListAds();
    // 销毁所有 TBNativeAdLoader 实例
    NativeAdModel.clearAllCache();
    Logger.debug(Constants.TAG, 'NativeAdViewModel 所有资源已释放');
  }
}

export const nativeAdViewModel = new NativeAdViewModel();
