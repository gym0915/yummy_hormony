
@Component
export struct BlurView {
  build() {
    Stack()
      .width('100%')
      .height('100%')
      .backgroundBlurStyle(BlurStyle.Thin, {
        colorMode: ThemeColorMode.SYSTEM,
        adaptiveColor: AdaptiveColor.DEFAULT,
        scale: 1.0
      })
  }
}
