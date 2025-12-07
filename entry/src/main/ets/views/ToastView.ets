import { ToastItem, ToastPosition, ToastStyle } from '../common/ToastTypes';

@Component
export struct ToastView {
  @StorageProp('currentToast') currentToast: ToastItem | undefined = undefined;

  // Helper to get color based on style
  private getBackgroundColor(style: ToastStyle): ResourceColor {
    switch (style) {
      case ToastStyle.Success:
        return '#EB4DB6AC'; // Greenish opacity 0.92 approx
      case ToastStyle.Warning:
        return '#EBFFB74D'; // Orangeish
      case ToastStyle.Error:
        return '#EBE57373'; // Redish
      default:
        return '#EB4DB6AC';
    }
  }

  // Helper to get icon based on style
  private getIcon(style: ToastStyle): ResourceStr {
    switch (style) {
      case ToastStyle.Success:
        return $r('app.media.check');
      case ToastStyle.Warning:
        return $r('app.media.ic_toast_warning');
      case ToastStyle.Error:
        return $r('app.media.ic_toast_error');
      default:
        return $r('app.media.check');
    }
  }

  build() {
    // Use a transparent container that fills the screen to position the toast
    // However, since this is likely placed in a Stack, we just position the inner content
    if (this.currentToast) {
      Column() {
        if (this.currentToast.position === ToastPosition.Top) {
          Column() {
            this.ToastContent(this.currentToast)
          }
          .margin({ top: 60 }) // Safe area adjustment
        } else {
          Blank() // Push to bottom
          Column() {
            this.ToastContent(this.currentToast)
          }
          .margin({ bottom: 100 }) // Bottom margin
        }
      }
      .width('100%')
      .height('100%')
      .hitTestBehavior(HitTestMode.Transparent) // Allow clicks to pass through empty space
      .zIndex(9999) // Ensure on top
      .transition(TransitionEffect.OPACITY.animation({ duration: 250 }))
    }
  }

  @Builder
  ToastContent(item: ToastItem) {
    Row({ space: 8 }) {
      Image(this.getIcon(item.style))
        .width(20)
        .height(20)
        .fillColor(Color.White)
        .objectFit(ImageFit.Contain)

      Text(item.message)
        .fontSize(14)
        .fontColor(Color.White)
        .fontWeight(FontWeight.Medium)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(this.getBackgroundColor(item.style))
    .borderRadius(24)
    .shadow({ radius: 10, color: '#40000000', offsetY: 4 })
    .constraintSize({ maxWidth: '80%' })
  }
}
