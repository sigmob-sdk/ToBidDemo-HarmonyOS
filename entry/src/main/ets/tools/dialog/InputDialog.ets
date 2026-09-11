// entry/src/main/ets/tools/dialog/InputDialog.ets

@CustomDialog
export struct InputDialog {
  controller: CustomDialogController;
  title: string = '';
  placeholder: string = '';
  confirmText: string = '确认';
  cancelText: string = '取消';
  onConfirm?: (value: string) => void;
  @State inputValue: string = '';

  build() {
    Column() {
      Text(this.title)
        .fontSize($r('app.float.normal_text_size'))
        .fontColor($r('app.color.font_main_color_dark'))
        .fontWeight(FontWeight.Medium)
        .maxLines(2)
        .textAlign(TextAlign.Center)
        .margin({ top: 20, bottom: 16 })

      TextInput({ placeholder: this.placeholder, text: this.inputValue })
        .width('100%')
        .height(44)
        .backgroundColor($r('app.color.mainPage_backgroundColor'))
        .placeholderColor($r('app.color.font_gray_color'))
        .fontSize($r('app.float.normal_text_size'))
        .padding({ left: 12, right: 12 })
        .onChange((value: string) => {
          this.inputValue = value;
        })

      Row() {
        Button(this.cancelText, { type: ButtonType.Capsule })
          .fontSize($r('app.float.normal_text_size'))
          .fontColor($r('app.color.font_main_color_dark'))
          .backgroundColor($r('app.color.mainPage_backgroundColor'))
          .layoutWeight(1)
          .onClick(() => {
            this.controller.close();
          })

        Blank().width(12)

        Button(this.confirmText, { type: ButtonType.Capsule })
          .fontSize($r('app.float.normal_text_size'))
          .fontColor(Color.White)
          .backgroundColor($r('app.color.main_color'))
          .layoutWeight(1)
          .onClick(() => {
            this.controller.close();
            if (this.onConfirm) {
              this.onConfirm(this.inputValue.trim());
            }
          })
      }
      .width('100%')
      .margin({ top: 20, bottom: 16 })
    }
    .width('80%')
    .padding({ left: 20, right: 20 })
    .backgroundColor(Color.White)
    .borderRadius(12)
  }
}
