import inspector from '@ohos.arkui.inspector'
import { AppUtil, Logger } from '@sigmob/common'
import { TBCustomTemplateBridge, TBNativeAd } from '@tobid/adsdk'
import { Constants } from '../../constants/Constants'

/**
 * Demo 开发者自定义渲染模板（原转广告）
 *
 * 说明：以 SDK 内部原转模板为参考，仅使用 @tobid/adsdk 公开 API 重写，
 * 并调整布局便于与 SDK 内置模板区分：
 * - 开屏风格：CTA 置顶、icon 居中展示（SDK 内置模板 CTA 在信息行右侧/底部，icon 在左侧）
 * - 顶部增加「DEMO 开发者自定义模板」横幅标识
 * - 卡片使用浅绿色背景 + 加粗描边
 * - 额外提供「跳过」按钮
 *
 * 交互：关闭/跳过走 bridge 回调；CTA 通过 registerViewForInteraction 注册渠道点击热区，
 * 快手等 clickAd 渠道由 CTA 手动触发 clickAd。
 */
@ComponentV2
export struct DemoCustomTemplate {
  @Require @Param nativeAd: TBNativeAd
  @Require @Param bridge: TBCustomTemplateBridge
  private layoutListener?: inspector.ComponentObserver

  aboutToAppear(): void {
    Logger.info(Constants.TAG,
      `DemoCustomTemplate aboutToAppear: adnId=${this.nativeAd.adnId}, renderType=${this.nativeAd.getRenderType()}, hasData=${this.nativeAd.data() !== undefined}, title=${this.nativeAd.data()?.getAdTitle()}`)
    this.registerClickArea()
  }

  aboutToDisappear(): void {
    this.layoutListener?.off('layout')
    this.layoutListener = undefined
  }

  /** 注册广告点击热区：CTA 为普通点击区域，布局完成后再次绑定以兼容异步渲染渠道（如优量汇） */
  private registerClickArea(): void {
    const ctx = this.getUIContext()
    this.nativeAd.registerViewForInteraction(this.rootId(), ctx, [this.ctaId()], [])
    this.layoutListener = ctx.getUIInspector().createComponentObserver(this.rootId())
    this.layoutListener.on('layout', () => {
      this.nativeAd.applyRegisterViewForInteraction(ctx, this.rootId())
    })
  }

  private rootId(): string {
    return `demo_template_root_${this.nativeAd.id}`
  }

  private ctaId(): string {
    return `demo_template_cta_${this.nativeAd.id}`
  }

  /** 关闭回调：结束广告展示 */
  private onClose(): void {
    this.bridge.onAdDidClosed(this.nativeAd)
  }

  /** 跳过回调：提前结束广告展示 */
  private onSkip(): void {
    this.bridge.onAdDidSkiped(this.nativeAd)
  }

  /** CTA 点击：快手等 clickAd 渠道手动触发跳转，其余渠道由热区注册处理 */
  private onCtaClick(event: ClickEvent): void {
    this.nativeAd.mediaNativeAd.clickAd(AppUtil.context, event)
  }

  build() {
    Stack({ alignContent: Alignment.TopEnd }) {
      Column({ space: 8 }) {
        // Demo 自定义模板横幅标识（区别于 SDK 内置模板）
        Row() {
          Text('DEMO 开发者自定义模板')
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor(Color.White)
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding({ top: 4, bottom: 4 })
        .backgroundColor('#8A2BE2')
        .borderRadius(4)
        .hitTestBehavior(HitTestMode.None)

        // CTA 按钮置顶（开屏风格，区别于 SDK 内置模板 CTA 在信息行右侧/底部）
        Stack() {
          Text(this.nativeAd.data()?.getActionDescription() ?? '查看详情')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(Color.White)
            .textAlign(TextAlign.Center)
        }
        .id(this.ctaId())
        .width('100%')
        .height(36)
        .borderRadius(18)
        .backgroundColor('#2E8B57')
        .margin({ top: 4 })
        .onClick((event: ClickEvent) => this.onCtaClick(event))

        // icon 居中展示（区别于 SDK 内置模板的左侧信息行布局）
        Image(this.nativeAd.data()?.getAppIconUrl())
          .borderRadius(12)
          .width(72)
          .aspectRatio(1.0)
          .margin({ top: 6, bottom: 2 })
          .hitTestBehavior(HitTestMode.None)

        Text(this.nativeAd.data()?.getAdTitle())
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.Black)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .hitTestBehavior(HitTestMode.None)
        Text(this.nativeAd.data()?.getAdDescription())
          .fontSize(13)
          .fontColor('#666666')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .hitTestBehavior(HitTestMode.None)

        // Demo 模板额外提供的跳过按钮
        Row({ space: 12 }) {
          Button('跳过')
            .fontSize(12)
            .fontColor(Color.White)
            .backgroundColor('#2E8B57')
            .borderRadius(4)
            .height(26)
            .onClick(() => this.onSkip())
          Text('ToBid Demo')
            .fontSize(10)
            .fontColor('#2E8B57')
            .hitTestBehavior(HitTestMode.None)
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
      }
      .alignItems(HorizontalAlign.Center)
      .id(this.rootId())
      .width('100%')
      .padding(12)
      .backgroundColor('#E8F5E9')
      .border({ width: 2, color: '#2E8B57' })
      .borderRadius(10)
      .hitTestBehavior(HitTestMode.Transparent)

      // 关闭按钮（放点击区域之外，避免被热区拦截）
      Button() {
        Text('✕')
          .fontSize(10)
          .fontColor(Color.White)
      }
      .type(ButtonType.Circle)
      .width(20)
      .height(20)
      .backgroundColor('rgba(0, 0, 0, 0.4)')
      .margin({ top: 8, right: 8 })
      .onClick(() => this.onClose())
    }
    .hitTestBehavior(HitTestMode.Transparent)
    .width('100%')
  }
}
