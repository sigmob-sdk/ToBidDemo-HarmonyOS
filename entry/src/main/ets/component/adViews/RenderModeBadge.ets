/**
 * Demo 广告渲染模式标识，用于区分开发者自渲染与 SDK 内部模板。
 * 不参与点击命中，避免挡住广告点击。
 */
@ComponentV2
export struct RenderModeBadge {
  @Param text: string = ''
  @Param bgColor: string = '#FF6B35'

  build() {
    Text(this.text)
      .fontSize(11)
      .fontWeight(FontWeight.Medium)
      .fontColor(Color.White)
      .width('100%')
      .padding({ left: 10, right: 10, top: 4, bottom: 4 })
      .backgroundColor(this.bgColor)
      .textAlign(TextAlign.Start)
      .hitTestBehavior(HitTestMode.None)
  }
}

export function developerSelfRenderBadgeText(): string {
  return '开发者自渲染'
}

export function sdkTemplateBadgeText(): string {
  return 'SDK内部模板'
}

export function channelTemplateBadgeText(): string {
  return '渠道模板'
}
