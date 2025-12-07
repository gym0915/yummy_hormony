@Component
export struct CardContainerView {
  @BuilderParam content: () => void;

  build() {
    Column() {
      if (this.content) {
        this.content()
      }
    }
    .width('100%')
    .padding(8)
    .backgroundColor($r('app.color.background_white'))
    .borderRadius(8)
    .shadow({ radius: 2, color: $r('app.color.line_default'), offsetX: 1, offsetY: 1 })
    .alignItems(HorizontalAlign.Start)
  }
}
