import { LogLevelFilter } from '../../models/LogEntry';
import { DemoLogManager } from '../../utils/DemoLogManager';
import { SdkLogViewModel } from '../../viewModels/SdkLogViewModel';

@Builder
export function SdkLogPageBuilder() {
  SdkLogView()
}

@ComponentV2
export struct SdkLogView {
  @Local filteredLogs: string[] = [];
  @Local searchKeyword: string = '';
  @Local selectedLevel: number = LogLevelFilter.ALL;
  private viewModel = new SdkLogViewModel();
  private unregister: (() => void) | undefined = undefined;

  aboutToAppear(): void {
    this.refreshLogs();
    this.unregister = DemoLogManager.getInstance().subscribe(() => {
      this.refreshLogs();
    });
  }

  aboutToDisappear(): void {
    if (this.unregister) {
      this.unregister();
      this.unregister = undefined;
    }
  }

  private refreshLogs(): void {
    this.filteredLogs = this.viewModel.getFilteredLogs(this.searchKeyword, this.selectedLevel);
  }

  private selectLevel(level: number): void {
    this.selectedLevel = level;
    this.refreshLogs();
  }

  private buildMenuItems(): Array<NavigationMenuItem> {
    return [
      {
        value: '复制',
        action: (): void => {
          this.viewModel.copyLogs();
        },
      },
      {
        value: '清除',
        action: (): void => {
          this.viewModel.clearLogs();
          this.refreshLogs();
        },
      },
    ];
  }

  build() {
    NavDestination() {
      Column() {
        Row() {
          TextInput({ text: this.searchKeyword, placeholder: '请输入您要搜索的关键字' })
            .layoutWeight(1)
            .height(40)
            .backgroundColor(Color.White)
            .borderRadius(20)
            .padding({ left: 12, right: 12 })
            .onChange((value: string) => {
              this.searchKeyword = value;
              this.refreshLogs();
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 10, bottom: 8 })

        Scroll() {
          Row({ space: 8 }) {
            Text('全部')
              .fontSize(12)
              .fontColor(Color.White)
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(14)
              .backgroundColor(this.selectedLevel === LogLevelFilter.ALL ?
                $r('app.color.log_filter_selected') : $r('app.color.log_filter_normal'))
              .onClick(() => this.selectLevel(LogLevelFilter.ALL))
            Text('DEBUG')
              .fontSize(12)
              .fontColor(Color.White)
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(14)
              .backgroundColor(this.selectedLevel === LogLevelFilter.DEBUG ?
                $r('app.color.log_filter_selected') : $r('app.color.log_filter_normal'))
              .onClick(() => this.selectLevel(LogLevelFilter.DEBUG))
            Text('INFO')
              .fontSize(12)
              .fontColor(Color.White)
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(14)
              .backgroundColor(this.selectedLevel === LogLevelFilter.INFO ?
                $r('app.color.log_filter_selected') : $r('app.color.log_filter_normal'))
              .onClick(() => this.selectLevel(LogLevelFilter.INFO))
            Text('WARNING')
              .fontSize(12)
              .fontColor(Color.White)
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(14)
              .backgroundColor(this.selectedLevel === LogLevelFilter.WARNING ?
                $r('app.color.log_filter_selected') : $r('app.color.log_filter_normal'))
              .onClick(() => this.selectLevel(LogLevelFilter.WARNING))
            Text('ERROR')
              .fontSize(12)
              .fontColor(Color.White)
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(14)
              .backgroundColor(this.selectedLevel === LogLevelFilter.ERROR ?
                $r('app.color.log_filter_selected') : $r('app.color.log_filter_normal'))
              .onClick(() => this.selectLevel(LogLevelFilter.ERROR))
          }
          .padding({ left: 12, right: 12 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .padding({ bottom: 8 })

        if (this.filteredLogs.length === 0) {
          Column() {
            Text('暂无日志')
              .fontSize(14)
              .fontColor($r('app.color.font_gray_color'))
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          List({ space: 0 }) {
            ForEach(this.filteredLogs, (line: string, index: number) => {
              ListItem() {
                Text(line)
                  .fontSize(12)
                  .fontColor($r('app.color.font_main_color_dark'))
                  .width('100%')
                  .padding({ left: 12, right: 12, top: 8, bottom: 8 })
              }
              .border({
                width: { bottom: 1 },
                color: '#E5E5E5',
              })
            }, (_: string, index: number) => index.toString())
          }
          .width('100%')
          .layoutWeight(1)
          .backgroundColor(Color.White)
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.mainPage_backgroundColor'))
    }
    .title($r('app.string.sdk_log_title'))
    .menus(this.buildMenuItems())
    .backgroundColor($r('app.color.mainPage_backgroundColor'))
  }
}
