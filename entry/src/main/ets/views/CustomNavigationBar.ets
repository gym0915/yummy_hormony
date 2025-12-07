import { NavigationBarButtonConfiguration } from '../common/NavigationTypes';
import { BlurView } from './BlurView';
import { ButtonContentView } from './ButtonContentView';

@Component
export struct CustomNavigationBar {
  @Prop title: string = '';
  @Prop titleIcon: ResourceStr | undefined = undefined;
  
  // 按钮配置
  @Prop leadingButton: NavigationBarButtonConfiguration | undefined = undefined;
  @Prop trailingButtonLeft: NavigationBarButtonConfiguration | undefined = undefined;
  @Prop trailingButtonRight: NavigationBarButtonConfiguration | undefined = undefined;
  
  @Prop isTransparent: boolean = false;
  @Prop enableTopSafeArea: boolean = true;
  @StorageProp('statusBarHeight') statusBarHeight: number = 0; // px unit

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // 背景层
      if (!this.isTransparent) {
        BlurView()
          .width('100%')
          .height('100%')
      }

      // 内容层
      Row() {
        // 左侧主要内容区 (Leading + Icon + Title)
        Row({ space: 4 }) {
          if (this.leadingButton) {
            ButtonContentView({ buttonConfig: this.leadingButton })
          }

          if (this.titleIcon) {
            Image(this.titleIcon)
              .width(36)
              .height(36)
              .objectFit(ImageFit.Contain)
          }

          if (this.title) {
            Text(this.title)
              .fontSize(24)
              .fontWeight(600)
              .fontColor($r('app.color.text_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Start)
        .alignItems(VerticalAlign.Center)

        // 右侧按钮区
        Row() {
          if (this.trailingButtonLeft) {
            ButtonContentView({ buttonConfig: this.trailingButtonLeft })
          }
          if (this.trailingButtonRight) {
            ButtonContentView({ buttonConfig: this.trailingButtonRight })
          }
        }
        .justifyContent(FlexAlign.End)
      }
      .height(50) // 增加高度以避免按钮贴底 (原为 44)
      .width('100%')
      .padding({ left: 16, right: 16 })
      .margin({ top: this.enableTopSafeArea ? px2vp(this.statusBarHeight) : 0 })
    }
    // 整体高度策略：
    // 如果是透明，通常由父容器布局决定位置，这里给 50vp 高度 + 顶部安全区占位 (通过 padding)
    // 如果不透明，需要包含状态栏高度。
    // 简单起见，这里我们固定高度，实际使用时通常配合 .expandSafeArea()
    .height(50 + (this.enableTopSafeArea ? px2vp(this.statusBarHeight) : 0))
    .width('100%')
  }
}
