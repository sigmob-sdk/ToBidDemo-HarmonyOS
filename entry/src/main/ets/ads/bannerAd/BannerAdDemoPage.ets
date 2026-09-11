import {
  TBAdInfo,
  TBBannerAd,
  TBBannerAdLoader,
  TBBannerAdLoaderListener,
  TBBannerAdInteractListener,
  TBBannerAdComponent,
  TBType,
  ToBidAdSDK,
  WaterfallFilter
} from '@tobid/adsdk'
import { AdSlotType, App, SlotId } from '../../models/App'
import { RouterParam } from '../../constants/Types'
import { SlotSelector } from '../../component/adViews/SlotSelector'
import { InlineFilterView } from '../../component/InlineFilterView'
import { InlineLoadGroupView } from '../../component/InlineLoadGroupView'
import { BusinessError } from '@kit.BasicServicesKit'
import { Logger, toast } from '@sigmob/common'
import { Constants } from '../../constants/Constants'
import { formatAdInfo } from '../../utils/AdInfoUtils'
import { IAdNetworkListener } from '../listeners/AdNetworkListener'
import { getInstanceCustomGroup } from '../../utils/CustomGroupUtils'
import { DemoCustomTemplateListener } from '../../component/adViews/DemoCustomTemplateListener'
import {
  channelTemplateBadgeText,
  RenderModeBadge,
  sdkTemplateBadgeText
} from '../../component/adViews/RenderModeBadge'

/**
 * Banner 广告页面构建器
 * @param name - 页面名称
 * @param param - 路由参数，包含页面标题
 */
@Builder
export function PageBuilder(name: string, param: RouterParam) {
  BannerAdDemoPage({ title: param.title })
}

/**
 * Banner 广告加载监听器实现
 */
class BannerAdListenerImpl implements TBBannerAdLoaderListener {
  private page: BannerAdDemoPage;

  constructor(page: BannerAdDemoPage) {
    this.page = page;
  }

  onAdDidLoad(ads: TBBannerAd[]): void {
    Logger.debug(Constants.TAG, `onAdLoadSuccessed: ${ads.length} ads loaded`)
    this.page.isLoading = false
    if (ads.length > 0) {
      // 仅缓存广告，等待「展示广告」后再挂载组件（对齐 iOS load / play 分离）
      const page = this.page
      this.page.currentBannerAd = ads[0]
      this.page.currentBannerAd.interactListener =
        new BannerAdInteractListenerImpl(() => page.handleAdClosed())
      this.page.errorMessage = ''
      toast('广告加载成功，请点击展示广告')
    } else {
      this.page.errorMessage = '未获取到广告'
    }
  }

  onAdLoadError(error: BusinessError): void {
    Logger.error(Constants.TAG, `onAdLoadFailed: ${error.code} - ${error.message}`)
    this.page.isLoading = false
    this.page.errorMessage = `加载失败: code=${error.code}, message=${error.message}`
    this.page.destroyLoader()
  }

  onAdAutoRefreshSuccessed(ads: TBBannerAd[]): void {
    Logger.debug(Constants.TAG, `onAdAutoRefreshSuccessed: ${ads.length} ads refreshed`)
    if (ads.length > 0) {
      // 更新广告引用，已展示时 TBBannerAdComponent 会自动检测变化并执行刷新动画
      const page = this.page
      this.page.currentBannerAd = ads[0]
      this.page.currentBannerAd.interactListener =
        new BannerAdInteractListenerImpl(() => page.handleAdClosed())
    }
  }

  onAdAutoRefreshFailed(error: BusinessError): void {
    Logger.error(Constants.TAG, `onAdAutoRefreshFailed: ${error.code} - ${error.message}`)
    toast(`自动刷新失败: ${error.code}`)
    // 自动刷新失败不影响当前展示
  }
}

/**
 * Banner 广告交互监听器实现
 *
 * 注意（模板渲染下的关闭按钮）：
 * 模板渲染时整块广告 UI 由渠道绘制，用户点的是渠道模板自带的关闭按钮。
 * SDK 只会把它转成 onAdClose 通知，**不会主动移除广告视图**，
 * 宿主必须在这里把视图摘掉并销毁广告对象，否则表现为「点了关闭没反应」。
 */
class BannerAdInteractListenerImpl implements TBBannerAdInteractListener {
  /** 关闭回调，由页面注入，用于摘除视图并销毁广告对象 */
  private onClose?: () => void;

  constructor(onClose?: () => void) {
    this.onClose = onClose;
  }

  onRenderSuccess(adInfo: TBAdInfo, width: number, height: number): void {
    Logger.debug(Constants.TAG, `BannerAd onRenderSuccess: adInfo=${formatAdInfo(adInfo)}, size=${width}x${height}`)
  }

  onRenderFail(adInfo: TBAdInfo, error: BusinessError): void {
    Logger.error(Constants.TAG, `BannerAd onRenderFail: adInfo=${formatAdInfo(adInfo)}, error=${error.code} - ${error.message}`)
  }

  onAdShow(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `BannerAd onAdShow: adInfo=${formatAdInfo(adInfo)}`)
  }

  onAdClick(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `BannerAd onAdClick: adInfo=${formatAdInfo(adInfo)}`)
  }

  onAdClose(adInfo: TBAdInfo): void {
    Logger.debug(Constants.TAG, `BannerAd onAdClose: adInfo=${formatAdInfo(adInfo)}`)
    this.onClose?.()
  }
}

/**
 * Banner 广告演示页面
 *
 * 功能说明：
 * - 提供 Banner 广告位选择器
 * - 支持轮播动画、自定义尺寸
 * - 支持加载 / 展示分离
 * - 支持查看 isReady、AdInfo、缓存广告信息
 *
 * 使用流程：
 * 1. 从下拉列表选择广告位 ID
 * 2. 按需开启轮播动画、自定义尺寸
 * 3. 点击「加载广告」
 * 4. 点击「展示广告」将 Banner 挂载到页面
 */
@ComponentV2
export struct BannerAdDemoPage {
  /**
   * 页面标题（从路由参数传入）
   */
  @Param @Once title: string = ''
  /**
   * 当前选中的广告位 ID
   */
  @Local curSlotId: string = ''
  /**
   * Banner 广告位列表
   */
  @Local slotIds: SlotId[] = []
  /**
   * 当前加载的 Banner 广告（加载成功后即有值，展示前不挂载组件）
   */
  @Local currentBannerAd?: TBBannerAd
  /**
   * 是否已将广告挂载展示（对齐 iOS playAd）
   */
  @Local isAdVisible: boolean = false
  /**
   * 是否启用轮播动画（与 iOS demo 一致，默认关闭）
   */
  @Local enableAnimation: boolean = false
  /**
   * 是否启用自定义尺寸
   */
  @Local customSizeSwitch: boolean = false
  /**
   * 自定义宽度输入（单位 vp）
   */
  @Local customWidth: string = ''
  /**
   * 自定义高度输入（单位 vp）
   */
  @Local customHeight: string = ''
  /**
   * 加载状态
   */
  @Local isLoading: boolean = false
  /**
   * 错误信息
   */
  @Local errorMessage: string = ''
  /**
   * Banner 广告加载器
   */
  private bannerAdLoader?: TBBannerAdLoader
  /**
   * 广告网络监听器
   */
  private adNetworkListener = new IAdNetworkListener()

  /**
   * 当前广告位的 instance 级过滤器
   */
  @Local currentFilters: WaterfallFilter[] = []

  /**
   * 页面即将显示时调用
   * 加载应用中配置的 Banner 广告位列表
   */
  aboutToAppear(): void {
    // 对齐 iOS BaseFormViewController：进入广告页上报 scene_show(608)
    ToBidAdSDK.sceneExpose('BannerAdDemoPage', 'Demo进入场景[BannerAdDemoPage]')
    this.slotIds = App.load().slotIds.filter((data: SlotId) => data.adType == AdSlotType.bannerAd)
  }

  /**
   * 页面即将消失时调用
   * 销毁广告加载器，释放资源
   */
  aboutToDisappear(): void {
    this.destroyLoader()
  }

  build() {
    NavDestination() {
      Scroll() {
        Column() {
          // 广告位选择器
          Column() {
            SlotSelector({
              header: 'Banner 广告位',
              title: '选择广告位',
              slotIds: this.slotIds,
              value: this.curSlotId,
              $value: (v: string) => {
                this.curSlotId = v
              }
            })
          }.width('100%')

          // 控制项：轮播动画、自定义尺寸
          this.ControlOptions()

          // 操作按钮：加载 / 展示
          this.ActionButtons()

          // 回调信息查询（对齐 iOS addCallbackInfo）
          this.CallbackInfoButtons()

          // 错误信息
          if (this.errorMessage) {
            this.ErrorView()
          }

          // 加载状态
          if (this.isLoading) {
            this.LoadingView()
          }

          // 广告展示区域（仅「展示广告」后挂载）
          if (this.isAdVisible && this.currentBannerAd && this.bannerAdLoader) {
            this.AdDisplayArea()
          }

          // Instance 级过滤器配置
          if (this.curSlotId) {
            InlineFilterView({
              placementId: this.curSlotId,
              onFiltersChanged: (filters: WaterfallFilter[]): void => {
                this.currentFilters = filters;
                if (this.bannerAdLoader) {
                  this.bannerAdLoader.removeFilter();
                  this.currentFilters.forEach(filter => this.bannerAdLoader!.addFilter(filter));
                }
              }
            })
            InlineLoadGroupView({
              placementId: this.curSlotId,
              onCustomGroupChanged: (group: Record<string, string>): void => {
                this.bannerAdLoader?.setCustomGroup(group);
              }
            })
          }

          // 空白占位符
          if (!this.isAdVisible && !this.isLoading && !this.errorMessage) {
            this.EmptyView()
          }
        }
        .width('100%')
        .padding(16)
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#f5f5f5')
      .scrollBar(BarState.Off)
    }
    .title(this.title)
  }

  /**
   * 控制项：轮播动画、自定义尺寸
   */
  @Builder
  ControlOptions(): void {
    Column() {
      Row() {
        Text('轮播动画')
          .fontSize(14)
          .fontColor('#333')

        Toggle({ type: ToggleType.Switch, isOn: this.enableAnimation })
          .onChange((isOn: boolean) => {
            this.enableAnimation = isOn
          })
      }
      .width('100%')
      .padding({ top: 12, bottom: 12 })
      .justifyContent(FlexAlign.SpaceBetween)

      Row() {
        Text('自定义尺寸')
          .fontSize(14)
          .fontColor('#333')

        Toggle({ type: ToggleType.Switch, isOn: this.customSizeSwitch })
          .onChange((isOn: boolean) => {
            this.customSizeSwitch = isOn
          })
      }
      .width('100%')
      .padding({ top: 12, bottom: 12 })
      .justifyContent(FlexAlign.SpaceBetween)

      if (this.customSizeSwitch) {
        Row({ space: 12 }) {
          TextInput({ text: this.customWidth, placeholder: '自定义宽' })
            .layoutWeight(1)
            .height(40)
            .type(InputType.Number)
            .backgroundColor(Color.White)
            .onChange((value: string) => {
              this.customWidth = value
            })

          TextInput({ text: this.customHeight, placeholder: '自定义高' })
            .layoutWeight(1)
            .height(40)
            .type(InputType.Number)
            .backgroundColor(Color.White)
            .onChange((value: string) => {
              this.customHeight = value
            })
        }
        .width('100%')
        .padding({ bottom: 8 })
      }
    }
    .width('100%')
  }

  /**
   * 操作按钮区域：加载广告 / 展示广告
   */
  @Builder
  ActionButtons(): void {
    Row() {
      Button('加载广告')
        .width('45%')
        .height(44)
        .backgroundColor(this.canLoadAd() ? '#FF5722' : '#CCCCCC')
        .enabled(this.canLoadAd())
        .onClick(() => this.loadAd())

      Button('展示广告')
        .width('45%')
        .height(44)
        .backgroundColor(this.canPlayAd() ? '#4CAF50' : '#CCCCCC')
        .enabled(this.canPlayAd())
        .onClick(() => this.playAd())
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceBetween)
    .margin({ top: 16, bottom: 8 })
  }

  /**
   * 回调信息查询按钮（对齐 iOS addCallbackInfo）
   */
  @Builder
  CallbackInfoButtons(): void {
    Column({ space: 8 }) {
      Button('查看isReady状态')
        .width('100%')
        .height(40)
        .fontSize(14)
        .backgroundColor('#FFFFFF')
        .fontColor('#333333')
        .border({ width: 1, color: '#E0E0E0' })
        .onClick(() => this.showReadyState())

      Button('查看回调AdInfo信息')
        .width('100%')
        .height(40)
        .fontSize(14)
        .backgroundColor('#FFFFFF')
        .fontColor('#333333')
        .border({ width: 1, color: '#E0E0E0' })
        .onClick(() => this.showAdInfo())

      Button('查看缓存广告信息')
        .width('100%')
        .height(40)
        .fontSize(14)
        .backgroundColor('#FFFFFF')
        .fontColor('#333333')
        .border({ width: 1, color: '#E0E0E0' })
        .onClick(() => this.showCacheAdInfo())
    }
    .width('100%')
    .margin({ bottom: 16 })
  }

  /**
   * 广告展示区域
   */
  @Builder
  AdDisplayArea(): void {
    Column() {
      Text('广告展示区域')
        .fontSize(14)
        .fontColor('#999')
        .margin({ bottom: 8 })

      // Banner 广告组件
      if (this.currentBannerAd && this.bannerAdLoader) {
        Column() {
          if (this.bannerBadgeText().length > 0) {
            RenderModeBadge({
              text: this.bannerBadgeText(),
              bgColor: this.bannerBadgeColor()
            })
          }
          TBBannerAdComponent({
            bannerAd: this.currentBannerAd,
            enableAnimation: this.enableAnimation,
          })
            .backgroundColor(Color.White)
        }
        .width('100%')
        .clip(true)
        .borderRadius(8)
      }
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .backgroundColor(Color.White)
    .borderRadius(8)
  }

  /**
   * 错误信息视图
   */
  @Builder
  ErrorView(): void {
    Column() {
      Text('⚠️')
        .fontSize(32)
        .margin({ bottom: 8 })

      Text(this.errorMessage)
        .fontSize(14)
        .fontColor('#FF5722')
        .maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFF5F5')
    .borderRadius(8)
    .border({ width: 1, color: '#FFCDD2' })
    .margin({ bottom: 16 })
  }

  /**
   * 加载状态视图
   */
  @Builder
  LoadingView(): void {
    Row() {
      LoadingProgress()
        .width(32)
        .height(32)
        .color('#FF5722')

      Text('正在加载广告...')
        .fontSize(14)
        .fontColor('#666')
        .margin({ left: 12 })
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .padding(16)
  }

  /**
   * 空视图
   */
  @Builder
  EmptyView(): void {
    Column() {
      Text('📱')
        .fontSize(48)
        .margin({ top: 40 })

      Text(this.currentBannerAd ? '广告已加载，请点击展示广告' : '请选择广告位并加载广告')
        .fontSize(14)
        .fontColor('#999')
        .margin({ top: 16 })
    }
    .width('100%')
    .justifyContent(FlexAlign.Start)
  }

  // ============================================================================
  // 业务逻辑
  // ============================================================================

  private bannerBadgeText(): string {
    const ad = this.currentBannerAd
    if (!ad) {
      return ''
    }
    if (ad.strategy.element.render_type === 1) {
      if (ad.strategy.element.options.useCustomView === '1') {
        // 服务端下发开发者自渲染：实际模板由 customTemplateListener 决定（开关开启用 Demo 模板、关闭用 SDK 内部模板），此处不叠加角标
        return ''
      }
      return sdkTemplateBadgeText()
    }
    return channelTemplateBadgeText()
  }

  private bannerBadgeColor(): string {
    const ad = this.currentBannerAd
    if (ad && ad.strategy.element.render_type === 1 &&
      ad.strategy.element.options.useCustomView !== '1') {
      return '#1881FF'
    }
    if (ad && ad.strategy.element.options.useCustomView === '1') {
      return '#FF6B35'
    }
    return '#607D8B'
  }

  /**
   * 是否可以加载广告
   */
  private canLoadAd(): boolean {
    return this.curSlotId !== '' && !this.isLoading
  }

  /**
   * 是否可以展示广告
   */
  private canPlayAd(): boolean {
    return this.currentBannerAd !== undefined && !this.isLoading
  }

  /**
   * 加载广告
   */
  private loadAd(): void {
    if (!this.canLoadAd()) {
      return
    }

    this.isLoading = true
    this.errorMessage = ''
    this.currentBannerAd = undefined
    this.isAdVisible = false

    // 销毁旧 Loader，避免自定义尺寸变更后仍使用旧请求参数
    if (this.bannerAdLoader) {
      this.bannerAdLoader.destroy()
      this.bannerAdLoader = undefined
    }

    // 创建 Loader（开启自定义尺寸且宽高有效时传入 adWidth / adHeight）
    this.bannerAdLoader = new TBBannerAdLoader(this.buildAdRequest())
    this.bannerAdLoader.removeFilter()
    this.currentFilters.forEach(filter => this.bannerAdLoader!.addFilter(filter))
    this.bannerAdLoader.setCustomGroup(getInstanceCustomGroup(this.curSlotId))

    // 设置监听器
    const listener: TBBannerAdLoaderListener = new BannerAdListenerImpl(this)
    this.bannerAdLoader.loadListener = listener
    this.bannerAdLoader.adNetworkListener = this.adNetworkListener
    // 原转使用开发者自定义模板：仅开关开启时设置；未设置时 SDK 使用内部原转模板（聚合层 custom_template=0）
    if (App.load().other.useCustomNativeTemplate ?? false) {
      this.bannerAdLoader.customTemplateListener = new DemoCustomTemplateListener()
    }

    // 开始加载
    this.bannerAdLoader.loadAd()
  }

  /**
   * 展示广告（对齐 iOS playAd：将 Banner 挂载到页面）
   */
  private playAd(): void {
    if (!this.canPlayAd()) {
      toast('无法获取广告对象')
      Logger.error(Constants.TAG, 'playAd failed: banner ad not ready')
      return
    }
    this.isAdVisible = true
  }

  /**
   * 构建广告请求参数
   */
  private buildAdRequest(): TBType.AdRequest {
    const request: TBType.AdRequest = {
      placementId: this.curSlotId,
    }
    if (this.customSizeSwitch) {
      const width = Number(this.customWidth)
      const height = Number(this.customHeight)
      if (width > 0 && height > 0) {
        request.adWidth = width
        request.adHeight = height
      }
    }
    return request
  }

  /**
   * 查看 isReady 状态（对齐 iOS getIsReadyState → isAdValid / ready）
   */
  private showReadyState(): void {
    const flag = this.bannerAdLoader?.ready() ?? false
    Logger.debug(Constants.TAG, `isReady = ${flag}`)
    toast(`isReady = ${flag}`)
  }

  /**
   * 查看回调 AdInfo（对齐 iOS getAdInfo → banner.adInfo）
   */
  private showAdInfo(): void {
    if (!this.bannerAdLoader) {
      const message = '无法获取广告对象'
      Logger.debug(Constants.TAG, `adInfo = ${message}`)
      toast(`adInfo = ${message}`)
      return
    }
    const adInfo = this.bannerAdLoader.adInfo
    if (!adInfo) {
      const message = '无法获取AdInfo'
      Logger.debug(Constants.TAG, `adInfo = ${message}`)
      toast(`adInfo = ${message}`)
      return
    }
    const message = formatAdInfo(adInfo)
    Logger.debug(Constants.TAG, `adInfo = ${message}`)
    toast(`adInfo = ${message}`)
  }

  /**
   * 查看缓存广告信息（对齐 iOS getCacheAdInfo → getCacheAdInfoList）
   */
  private showCacheAdInfo(): void {
    if (!this.bannerAdLoader) {
      const message = '无法获取广告对象'
      Logger.debug(Constants.TAG, `adInfoList = ${message}`)
      toast(`adInfo = ${message}`)
      return
    }
    const adInfoList = this.bannerAdLoader.getCacheAdInfoList()
    Logger.debug(Constants.TAG, `adInfoListCount = ${adInfoList.length}`)
    const message = adInfoList.map((info: TBAdInfo) => formatAdInfo(info)).join(',')
    Logger.debug(Constants.TAG, `adInfoList = ${message}`)
    toast(`adInfo = ${message}`)
  }

  /**
   * 广告关闭处理（由 onAdClose 回调驱动）
   *
   * 模板渲染下关闭按钮由渠道绘制，SDK 仅回调通知、不会移除视图，因此宿主需自行：
   * 1. 摘除视图：清空 currentBannerAd 与 isAdVisible，卸载 TBBannerAdComponent
   * 2. 销毁广告对象：销毁 Loader 以停掉自动刷新定时器，否则关闭后仍会继续请求刷新
   *
   * 两事均由 destroyLoader() 完成（与 aboutToDisappear 走同一套清理路径）。
   * 在 onAdClose 内同步销毁是安全的：SDK 侧埋点与 adapter 销毁均已在回调前完成，
   * 且该回调是各层调用链的最后一步。
   */
  handleAdClosed(): void {
    Logger.info(Constants.TAG, 'BannerAd closed by user, remove view and destroy ad')
    this.destroyLoader()
    toast('Banner 广告已关闭')
  }

  /**
   * 销毁广告加载器
   */
  destroyLoader(): void {
    if (this.bannerAdLoader) {
      this.bannerAdLoader.destroy()
      this.bannerAdLoader = undefined
    }
    this.currentBannerAd = undefined
    this.isAdVisible = false
    this.isLoading = false
  }
}
