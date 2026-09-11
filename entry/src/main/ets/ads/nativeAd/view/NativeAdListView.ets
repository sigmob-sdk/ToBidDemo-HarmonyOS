import { TBAdLogoComponent, TBMaterialData, TBNativeAd, TBNativeAdComponent, TBNativeMediaComponent, TBType } from '@tobid/adsdk';
import { ListItemData } from '../model/NativeAdModel';
import {
  channelTemplateBadgeText,
  developerSelfRenderBadgeText,
  RenderModeBadge
} from '../../../component/adViews/RenderModeBadge';

/**
 * 原生广告列表视图
 */
@ComponentV2
export struct NativeAdListView {
  @Param listData: ListItemData[] = [];
  @Param isLoadingMore: boolean = false;
  @Param hasMoreData: boolean = true;
  @Param onLoadMore: () => void = () => {
  };
  @Param onAdClose: (adId: string) => void = (_adId: string) => {
  };

  build() {
    List({ space: 12 }) {
      ForEach(this.listData, (item: ListItemData, index: number) => {
        ListItem() {
          if (item.type === 'ad') {
            NativeAdCard({
              nativeAd: item.nativeAd,
              adId: item.id,
              onClose: () => this.onAdClose(item.id)
            })
          } else {
            ContentListItem({ item: item })
          }
        }
      }, (item: ListItemData) => item.id + (item.nativeAd ? '_loaded' : '_loading'))

      // 加载更多提示
      if (this.isLoadingMore) {
        ListItem() {
          Row() {
            LoadingProgress()
              .width(20)
              .height(20)
              .color('#999')
            Text('加载更多...')
              .fontSize(13)
              .fontColor('#999')
              .margin({ left: 8 })
          }
          .width('100%')
          .height(50)
          .justifyContent(FlexAlign.Center)
        }
      } else if (!this.hasMoreData && this.listData.length > 0) {
        ListItem() {
          Text('— 没有更多了 —')
            .fontSize(12)
            .fontColor('#CCCCCC')
            .width('100%')
            .height(50)
            .textAlign(TextAlign.Center)
        }
      }
    }
    .width('100%')
    .layoutWeight(1)
    .padding(12)
    .backgroundColor('#F5F6FA')
    .onReachEnd(() => {
      this.onLoadMore();
    })
  }
}

/**
 * 内容列表项组件
 */
@ComponentV2
struct ContentListItem {
  @Require @Param item: ListItemData;

  build() {
    Column() {
      Row() {
        // 左侧图片
        Image(this.item.imageUrl)
          .width(100)
          .height(75)
          .objectFit(ImageFit.Cover)
          .borderRadius(8)
          .alt('https://picsum.photos/100/75?random=100')

        // 右侧内容
        Column() {
          // 标题 - 限制1行
          Text(this.item.title)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#1A1A1A')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')

          // 描述 - 限制2行
          Text(this.item.desc)
            .fontSize(13)
            .fontColor('#666666')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .margin({ top: 4 })
            .lineHeight(18)

          // 底部信息行
          Row() {
            Text(this.item.author)
              .fontSize(11)
              .fontColor('#999999')

            Text(this.item.time)
              .fontSize(11)
              .fontColor('#999999')
          }
          .width('100%')
          .margin({ top: 4 })
          .justifyContent(FlexAlign.SpaceBetween)
        }
        .layoutWeight(1)
        .margin({ left: 12 })
        .alignItems(HorizontalAlign.Start)
        .justifyContent(FlexAlign.Center)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(14)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .shadow({
      radius: 4,
      color: 'rgba(0,0,0,0.06)',
      offsetX: 0,
      offsetY: 2
    })
  }
}

/**
 * 广告列表项组件
 *
 * 注意（穿山甲/GroMore 自渲染点击）：
 * - 可点击区域勿用 Button：Button 自带 Click 手势，与渠道 SDK
 *   registerViewForInteraction 注入的手势仲裁后会出现
 *   "Click gesture judge reject"，导致无法跳转落地页。
 * - 列表内每条广告的组件 id 必须唯一，否则渠道只能绑到其中一个节点。
 */
@ComponentV2
export struct NativeAdCard {
  @Param nativeAd: TBNativeAd | undefined = undefined;
  @Param adId: string = '';
  @Param onClose: () => void = () => {
  };
  @Local materialData: TBMaterialData | null = null;

  aboutToAppear(): void {
    this.updateMaterialData();
    this.registerInteractionViews();
  }

  aboutToUpdate(): void {
    this.updateMaterialData();
    this.registerInteractionViews();
  }

  private rootId(): string {
    return `native_root_${this.adId}`
  }

  private ctaId(): string {
    return `native_cta_${this.adId}`
  }

  private mediaId(): string {
    return `native_media_${this.adId}`
  }

  private onDislikeClick(_event: ClickEvent): void {
    // Demo：点击关闭直接移除广告，不弹负反馈。广告对象的释放统一由 removeListAd 负责
    this.onClose()
  }

  private getCtaText(): string {
    return this.materialData?.getActionDescription()?.trim() ?? ''
  }

  private registerInteractionViews(): void {
    if (!this.nativeAd) {
      return
    }
    const clickIds: string[] = []
    if (this.getCtaText().length > 0) {
      clickIds.push(this.ctaId())
    }
    const isVideo = this.materialData?.getMaterialType() == TBType.MaterialType.video
    const hasImage = ((this.materialData?.getImageList().length ?? 0) > 0)
      || (this.materialData?.getCoverUrl()?.imageUrl?.length ?? 0) > 0
    // 视频区域由播放器自行接管播放/暂停等手势交互，避免注册为广告转化热区导致手势冲突与暂停；纯图片则注册为点击热区
    if (!isVideo && hasImage) {
      clickIds.push(this.mediaId())
    }
    this.nativeAd.registerViewForInteraction(
      this.rootId(),
      this.getUIContext(),
      clickIds,
      []
    )
  }

  private applyInteractionWhenRootReady(): void {
    if (!this.nativeAd) {
      return
    }
    this.registerInteractionViews()
    this.nativeAd.applyRegisterViewForInteraction(this.getUIContext(), this.rootId())
  }

  private updateMaterialData(): void {
    if (this.nativeAd) {
      this.materialData = this.nativeAd.data() ?? null;
    }
  }

  private getMediaHeight(): number {
    if (this.nativeAd?.getNativeType() === TBType.NativeType.drawAd) {
      // Draw 竖版视频容器过矮/圆角裁剪易黑屏有声，给够高度
      return 720
    }
    let cover = this.materialData?.getCoverUrl()
    if (cover && cover.width > 0 && cover.height > 0 && cover.height > cover.width) {
      return 480
    }
    return 190
  }

  @LocalBuilder
  AdContentBuilder() {
    Column() {
      // 顶部行：应用图标 + 标题
      Row() {
        // 应用图标 - 使用 getAppIconUrl
        if (this.materialData?.getAppIconUrl()) {
          Image(this.materialData.getAppIconUrl())
            .width(40)
            .height(40)
            .objectFit(ImageFit.Cover)
            .borderRadius(8)
            .margin({ right: 10 })
        }

        // 广告标题
        Text(this.materialData?.getAdTitle() ?? '广告标题')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor('#1A1A1A')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .lineHeight(22)

        Text('✕')
          .fontSize(12)
          .fontColor('#CCCCCC')
          .width(24)
          .height(24)
          .textAlign(TextAlign.Center)
          .onClick((event: ClickEvent) => this.onDislikeClick(event))
      }
      .width('100%')
      .margin({ bottom: 10 })
      .alignItems(VerticalAlign.Top)

      if (this.materialData?.getMaterialType() == TBType.MaterialType.video) {
        Stack() {
          TBNativeMediaComponent({
            nativeAd: this.nativeAd!
          })
            .width('100%')
            .height('100%')
        }
        .id(this.mediaId())
        .width('100%')
        .height(this.getMediaHeight())
        // Draw/视频 XComponent 加 borderRadius/clip 在部分机型会黑屏有声
        .clip(this.nativeAd?.getNativeType() !== TBType.NativeType.drawAd)
        .borderRadius(this.nativeAd?.getNativeType() === TBType.NativeType.drawAd ? 0 : 10)
      } else if ((this.materialData?.getImageList().length ?? 0) > 0) {
        Stack() {
          Image(this.materialData!.getImageList()[0].imageUrl)
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Cover)
            .borderRadius(10)
            .alt('https://picsum.photos/400/190?random=200')
        }
        .id(this.mediaId())
        .width('100%')
        .height(this.getMediaHeight())
      }

      // 广告描述 + 渠道角标。优量汇自渲染没有 logo URL，只有 getAdLogoView()，
      // 必须走 TBAdLogoComponent（与原转开屏 builderLogo 同一套），不能只 Image(getAdLogo())。
      Row() {
        Text(this.materialData?.getAdDescription() ?? '广告描述文本')
          .fontSize(14)
          .fontColor('#666666')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .lineHeight(20)

        TBAdLogoComponent({ data: this.materialData ?? undefined })
      }
      .width('100%')
      .margin({ top: 12 })
      .alignItems(VerticalAlign.Bottom)

      // CTA：若无文案则隐藏；有文案时用 Row+Text 模拟按钮（避免 Button 自带 Click 与渠道手势冲突）
      if (this.getCtaText().length > 0) {
        Row() {
          Text(this.getCtaText())
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(Color.White)
        }
        .id(this.ctaId())
        .width('100%')
        .height(44)
        .margin({ top: 14 })
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#FF6B35')
        .borderRadius(22)
      }
    }
    .id(this.rootId())
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .shadow({
      radius: 4,
      color: 'rgba(0,0,0,0.06)',
      offsetX: 0,
      offsetY: 2
    })
    // Draw 视频 XComponent 被 clip 后常见黑屏有声
    .clip(this.nativeAd?.getNativeType() !== TBType.NativeType.drawAd)
    .onAppear(() => this.applyInteractionWhenRootReady())
  }

  private badgeText(): string {
    if (this.nativeAd?.getRenderType() === TBType.RenderType.template) {
      return channelTemplateBadgeText()
    }
    return developerSelfRenderBadgeText()
  }

  private badgeColor(): string {
    if (this.nativeAd?.getRenderType() === TBType.RenderType.template) {
      return '#1881FF'
    }
    return '#FF6B35'
  }

  build() {
    if (this.nativeAd) {
      Column() {
        RenderModeBadge({
          text: this.badgeText(),
          bgColor: this.badgeColor()
        })
        TBNativeAdComponent({
          nativeAd: this.nativeAd,
          builder: this.AdContentBuilder
        })
      }
      .width('100%')
      .clip(this.nativeAd?.getNativeType() !== TBType.NativeType.drawAd)
      .borderRadius(12)
    } else {
      // 广告加载中占位
      Column() {
        LoadingProgress()
          .width(28)
          .height(28)
          .color('#FF6B35')
        Text('广告加载中...')
          .fontSize(13)
          .fontColor('#999999')
          .margin({ top: 12 })
      }
      .width('100%')
      .height(160)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(Color.White)
      .borderRadius(12)
      .shadow({
        radius: 4,
        color: 'rgba(0,0,0,0.06)',
        offsetX: 0,
        offsetY: 2
      })
    }
  }
}
