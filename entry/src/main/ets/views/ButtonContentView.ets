import { NavigationBarButtonConfiguration } from '../common/NavigationTypes';

@Component
export struct ButtonContentView {
  @Prop buttonConfig: NavigationBarButtonConfiguration;

  build() {
    if (this.buttonConfig && this.buttonConfig.icon) {
      Button() {
        Stack({ alignContent: Alignment.TopEnd }) {
          // 图标居中显示
          Column() {
            Image(this.buttonConfig.icon)
              .width(24)
              .height(24)
              .fillColor(this.getIconColor())
              .objectFit(ImageFit.Contain)
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)

          // 徽标显示
          if (this.buttonConfig.badgeCount && this.buttonConfig.badgeCount > 0) {
            Text(this.buttonConfig.badgeCount > 99 ? '99+' : `${this.buttonConfig.badgeCount}`)
              .fontSize(10)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_white'))
              .height(16)
              .constraintSize({ minWidth: 16 })
              .backgroundColor(Color.Red)
              .borderRadius(8)
              .textAlign(TextAlign.Center)
              .padding({ left: 4, right: 4 })
              // 微调位置，使其稍微超出图标区域一点，类似 iOS 的 overlay alignment
              // 但由于父容器是 44x44，TopEnd 就在边缘
              // 如果想要完全贴边，不需要 offset。
          }
        }
        .width('100%')
        .height('100%')
      }
      .type(ButtonType.Circle) // 圆形按钮
      .width(44)
      .height(44)
      .backgroundColor(Color.Transparent) // 背景透明，由 backgroundBlurStyle 提供效果
      .backgroundBlurStyle(BlurStyle.Regular) // 模拟 glass effect
      .onClick(() => {
        if (this.buttonConfig.isEnabled !== false && this.buttonConfig.action) {
          this.buttonConfig.action();
        }
      })
      .enabled(this.buttonConfig.isEnabled !== false)
      .opacity(this.buttonConfig.isEnabled !== false ? 1.0 : 0.5) // 禁用时的视觉反馈
    } else {
      // 空视图占位
      Row() {}.width(0).height(0)
    }
  }

  private getIconColor(): ResourceColor {
    if (this.buttonConfig.isEnabled === false) {
      return $r('app.color.icon_disable');
    }
    return $r('app.color.icon_default');
  }
}

@Preview
@Component
struct ButtonContentViewPreview {
  build() {
    Row({ space: 20 }) {
      // 普通按钮
      ButtonContentView({
        buttonConfig: {
          icon: $r('app.media.check'),
          action: () => { console.info('Home tapped') }
        }
      })
      
      // 带徽标的按钮
      ButtonContentView({
        buttonConfig: {
          icon: $r('app.media.check'),
          action: () => { console.info('Bell tapped') },
          badgeCount: 5
        }
      })
      
      // 禁用状态的按钮
      ButtonContentView({
        buttonConfig: {
          icon: $r('app.media.check'),
          action: () => { console.info('Settings tapped') },
          isEnabled: false
        }
      })
      
      // 带徽标的禁用按钮
      ButtonContentView({
        buttonConfig: {
          icon: $r('app.media.check'),
          action: () => { console.info('Message tapped') },
          isEnabled: false,
          badgeCount: 12
        }
      })
    }
    .padding(20)
    .backgroundColor(Color.Gray) // 灰色背景以观察毛玻璃效果
  }
}
