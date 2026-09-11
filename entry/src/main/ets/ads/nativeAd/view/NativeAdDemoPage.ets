import { nativeAdViewModel, NativeAdViewModelCallbacks } from '../viewModel/NativeAdViewModel';
import { ListItemData, NativeAdModel } from '../model/NativeAdModel';
import { NativeAdCard, NativeAdListView } from './NativeAdListView';
import { RouterParam } from '../../../constants/Types';
import { SlotSelector } from '../../../component/adViews/SlotSelector';
import { InlineFilterView } from '../../../component/InlineFilterView';
import { InlineLoadGroupView } from '../../../component/InlineLoadGroupView';
import { App, AdSlotType, SlotId } from '../../../models/App';
import { TBNativeAd, ToBidAdSDK, WaterfallFilter } from '@tobid/adsdk';
import { toast } from '@sigmob/common';

@Builder
export function PageBuilder(name: string, param: RouterParam) {
  NativeAdDemoPage({ title: param.title })
}

@ComponentV2
export struct NativeAdDemoPage {
  @Param @Once title: string = ''
  @Consumer('pageStack') pageStack: NavPathStack = new NavPathStack();

  // 页面状态
  @Local isInListView: boolean = false;
  @Local selectedSlotId: string = '';
  @Local nativeAdSlotIds: SlotId[] = [];
  @Local currentAd?: TBNativeAd;
  @Local isSimpleAdVisible: boolean = false;
  @Local isSimpleAdLoading: boolean = false;
  @Local simpleAdError: string = '';
  @Local customSizeSwitch: boolean = false;
  @Local customWidth: string = '';
  @Local customHeight: string = '';

  // 列表广告状态
  @Local listData: ListItemData[] = [];
  @Local isListLoading: boolean = false;
  @Local listAdError: string = '';
  @Local isLoadingMore: boolean = false;
  @Local hasMoreData: boolean = true;

  aboutToAppear(): void {
    // 对齐 iOS BaseFormViewController：进入广告页上报 scene_show(608)
    ToBidAdSDK.sceneExpose('NativeAdDemoPage', 'Demo进入场景[NativeAdDemoPage]');
    this.loadNativeAdSlotIds();
    this.setupViewModelCallbacks();
  }

  aboutToDisappear(): void {
    nativeAdViewModel.destroy();
  }

  // 监听页面返回事件
  onBackPress(): boolean {
    if (this.isInListView) {
      // 如果在列表视图，返回选择页面
      this.backToSelection();
      return true; // 阻止默认返回行为
    }
    // 在选择页面，执行销毁并允许默认返回
    nativeAdViewModel.destroy();
    return false; // 允许默认返回行为
  }

  private loadNativeAdSlotIds(): void {
    this.nativeAdSlotIds = App.load().slotIds.filter((item: SlotId) =>
      item.adType === AdSlotType.nativeAd
    );
  }

  private setupViewModelCallbacks(): void {
    nativeAdViewModel.setCallbacks({
      onViewStateChanged: (isInList) => {
        this.isInListView = isInList;
      },
      onListDataChanged: (data) => {
        this.listData = data;
        if (data.length > 0) {
          this.listAdError = '';
        }
      },
      onListLoadingStateChanged: (loading) => this.isListLoading = loading,
      onListAdError: (error) => this.listAdError = error,
      onLoadingMoreStateChanged: (loading) => this.isLoadingMore = loading,
      onHasMoreDataChanged: (hasMore) => this.hasMoreData = hasMore,
      onCurrentAdChanged: (ad) => this.currentAd = ad,
      onSimpleAdLoadingStateChanged: (loading) => this.isSimpleAdLoading = loading,
      onSimpleAdError: (error) => {
        this.simpleAdError = error;
        toast(error);
      },
      onSimpleAdVisibleChanged: (visible) => this.isSimpleAdVisible = visible
    });
  }

  private showListView(): void {
    if (!this.selectedSlotId) return;
    this.listAdError = '';
    nativeAdViewModel.clearListAdError();
    nativeAdViewModel.setAdSlotId(this.selectedSlotId);
    nativeAdViewModel.showListView();
  }

  private loadSimpleAd(): void {
    if (!this.selectedSlotId) {
      toast('请先选择广告位');
      return;
    }
    let width: number | undefined = undefined;
    let height: number | undefined = undefined;
    if (this.customSizeSwitch) {
      width = Number(this.customWidth);
      height = Number(this.customHeight);
      if (width <= 0 || height <= 0) {
        toast('请输入有效的自定义宽高');
        return;
      }
    }
    this.simpleAdError = '';
    nativeAdViewModel.setAdSlotId(this.selectedSlotId);
    nativeAdViewModel.loadSimpleAd(width, height);
  }

  private showSimpleAd(): void {
    if (nativeAdViewModel.showCurrentAd()) {
      this.simpleAdError = '';
      toast('开始展示广告');
    }
  }

  private destroyCurrentAd(): void {
    nativeAdViewModel.destroyCurrentAd();
    this.simpleAdError = '';
    toast('已销毁当前广告');
  }

  private showReadyState(): void {
    toast(`isReady = ${nativeAdViewModel.getIsReadyState()}`);
  }

  private showAdInfo(): void {
    toast(nativeAdViewModel.getAdInfo());
  }

  private showCacheAdInfo(): void {
    toast(nativeAdViewModel.getCacheAdInfo());
  }

  private backToSelection(): void {
    nativeAdViewModel.backToSelection();
    this.listAdError = '';
  }

  build() {
    NavDestination() {
      Column() {
        if (!this.isInListView) {
          this.SelectionView()
        } else {
          this.ListAdView()
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#f5f5f5')
    }
    .title('原生广告示例')
    .hideBackButton(false)
  }

  @Builder
  SelectionView() {
    Scroll() {
      Column({ space: 16 }) {
        SlotSelector({
          header: '原生广告位',
          title: '选择广告位',
          slotIds: this.nativeAdSlotIds,
          value: this.selectedSlotId,
          $value: (v) => {
            this.selectedSlotId = v;
            nativeAdViewModel.setAdSlotId(v);
          }
        }).width('100%')

        this.ControlOptions()

        // Instance 级过滤器配置
        if (this.selectedSlotId) {
          InlineFilterView({
            placementId: this.selectedSlotId,
            onFiltersChanged: (filters: WaterfallFilter[]): void => {
              NativeAdModel.updateFilters(filters);
            }
          })
          InlineLoadGroupView({
            placementId: this.selectedSlotId,
            onCustomGroupChanged: (group: Record<string, string>): void => {
              NativeAdModel.updateCustomGroup(group);
            }
          })
        }

        this.ActionButtons()
        this.CallbackInfoButtons()

        this.OptionCard('进入广告列表', '在内容列表中查看原生广告',
          'https://picsum.photos/60/60?random=1',
          () => this.showListView())

        if (this.isSimpleAdLoading) {
          Column({ space: 10 }) {
            LoadingProgress().width(36).height(36).color('#FF5722')
            Text('广告加载中...').fontSize(14).fontColor('#999')
          }
          .width('90%')
          .height(120)
          .justifyContent(FlexAlign.Center)
        }

        if (this.simpleAdError) {
          Text(this.simpleAdError)
            .width('90%')
            .padding(12)
            .fontSize(13)
            .fontColor('#D32F2F')
            .backgroundColor('#FFF5F5')
            .borderRadius(8)
        }

        if (this.isSimpleAdVisible && this.currentAd) {
          Column() {
            NativeAdCard({
              nativeAd: this.currentAd,
              adId: 'simple_native_ad',
              onClose: () => {
                nativeAdViewModel.destroyCurrentAd();
                this.simpleAdError = '';
              }
            })
          }
          .width('90%')
        }
      }
      .width('100%')
      .padding({ bottom: 30 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  ControlOptions() {
    Column({ space: 12 }) {
      Text('控制项')
        .width('100%')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)

      Row() {
        Text('自定义尺寸').fontSize(14).fontColor('#333')
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: this.customSizeSwitch })
          .onChange((isOn: boolean) => this.customSizeSwitch = isOn)
      }
      .width('100%')

      if (this.customSizeSwitch) {
        Row({ space: 12 }) {
          TextInput({ text: this.customWidth, placeholder: '输入宽...' })
            .layoutWeight(1)
            .type(InputType.Number)
            .onChange((value: string) => this.customWidth = value)
          TextInput({ text: this.customHeight, placeholder: '输入高...' })
            .layoutWeight(1)
            .type(InputType.Number)
            .onChange((value: string) => this.customHeight = value)
        }
        .width('100%')
      }
    }
    .width('90%')
    .padding(16)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(Color.White)
    .borderRadius(12)
  }

  @Builder
  ActionButtons() {
    Column({ space: 10 }) {
      Text('广告加载与播放')
        .width('100%')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
      Button('加载广告')
        .width('100%')
        .enabled(!this.isSimpleAdLoading && this.selectedSlotId !== '')
        .onClick(() => this.loadSimpleAd())
      Button('展示广告')
        .width('100%')
        .enabled(this.currentAd !== undefined)
        .onClick(() => this.showSimpleAd())
      Button('销毁当前广告')
        .width('100%')
        .backgroundColor('#757575')
        .enabled(this.currentAd !== undefined)
        .onClick(() => this.destroyCurrentAd())
    }
    .width('90%')
    .padding(16)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(Color.White)
    .borderRadius(12)
  }

  @Builder
  CallbackInfoButtons() {
    Column({ space: 10 }) {
      Text('回调信息')
        .width('100%')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
      Button('查看 isReady 状态')
        .width('100%')
        .onClick(() => this.showReadyState())
      Button('查看回调 AdInfo 信息')
        .width('100%')
        .onClick(() => this.showAdInfo())
      Button('查看缓存广告信息')
        .width('100%')
        .onClick(() => this.showCacheAdInfo())
    }
    .width('90%')
    .padding(16)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(Color.White)
    .borderRadius(12)
  }

  @Builder
  OptionCard(title: string, desc: string, icon: string, onClick: () => void) {
    Row() {
      Image(icon).width(60).height(60).borderRadius(8)
      Column() {
        Text(title).fontSize(18).fontWeight(FontWeight.Medium)
        Text(desc).fontSize(13).fontColor('#666').margin({ top: 5 })
      }
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 15 })
      .layoutWeight(1)
      Text('>').fontSize(20).fontColor('#999')
    }
    .width('90%')
    .padding(20)
    .backgroundColor(this.selectedSlotId ? Color.White : '#f0f0f0')
    .borderRadius(12)
    .enabled(this.selectedSlotId !== '')
    .onClick(onClick)
  }

  @Builder
  ListAdView() {
    Column() {
      Row() {
        Text('< 返回').fontSize(16).fontColor('#FF5722')
          .onClick(() => this.backToSelection())
        Blank()
        Column() {
          Text('原生广告列表').fontSize(18).fontWeight(FontWeight.Medium)
          Text(`广告位: ${this.selectedSlotId || '未选择'}`)
            .fontSize(12).fontColor('#999')
        }
        Blank()
        Text(`共${this.listData.length}条`)
          .fontSize(14).fontColor('#666').width(70)
      }
      .width('100%').height(50)
      .padding({ left: 15, right: 15 })
      .backgroundColor(Color.White)

      if (this.listAdError) {
        this.ErrorView(this.listAdError, () => {
          this.listAdError = '';
          nativeAdViewModel.reloadListAds();
        })
      } else {
        NativeAdListView({
          listData: this.listData,
          isLoadingMore: this.isLoadingMore,
          hasMoreData: this.hasMoreData,
          onLoadMore: () => nativeAdViewModel.loadMoreListData(),
          onAdClose: (adId: string) => nativeAdViewModel.removeListAd(adId)
        })
      }

      if (this.isListLoading) {
        Column() {
          LoadingProgress().width(40).height(40).color('#FF5722')
          Text('加载中...').fontSize(14).fontColor('#999').margin({ top: 10 })
        }
        .width('100%').height('100%')
        .position({ x: 0, y: 50 })
        .backgroundColor('#f5f5f5')
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  ErrorView(errorMsg: string, onRetry: () => void) {
    Column() {
      Text('⚠️')
        .fontSize(48)
        .margin({ top: 30 })

      Text('广告加载失败')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FF5722')
        .margin({ top: 15 })

      Column() {
        Text('错误信息：')
          .fontSize(14)
          .fontColor('#666')
          .width('100%')
          .margin({ bottom: 8 })

        Text(errorMsg)
          .fontSize(13)
          .fontColor('#999')
          .width('100%')
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('80%')
      .padding(15)
      .backgroundColor('#FFF5F5')
      .borderRadius(8)
      .border({ width: 1, color: '#FFCDD2' })
      .margin({ top: 20 })

      Button('重新加载')
        .width('80%')
        .height(44)
        .margin({ top: 25 })
        .backgroundColor('#FF5722')
        .onClick(onRetry)

      Button('返回选择')
        .width('80%')
        .height(44)
        .margin({ top: 10 })
        .backgroundColor('#999')
        .onClick(() => this.backToSelection())
    }
    .width('100%')
    .layoutWeight(1)
  }
}
