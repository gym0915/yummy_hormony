
@Component
export struct CustomAddButton {
  @Link showTidyViewSheet: boolean;

  build() {
    Button({ type: ButtonType.Circle }) {
      Text('+')
        .fontSize(34)
        .fontColor(Color.White)
        .fontWeight(FontWeight.Lighter)
        .textAlign(TextAlign.Center)
        .baselineOffset(-2) // 视觉修正
    }
    .width(52)
    .height(52)
    .backgroundColor($r('app.color.accent'))
    .shadow({
      radius: 10,
      color: 'rgba(0,0,0,0.25)',
      offsetX: 3,
      offsetY: 3
    })
    .onClick(() => {
      this.showTidyViewSheet = true;
    })
  }
}
