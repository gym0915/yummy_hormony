import { AppTextEnum, AppTextModifier } from '../common/AppText';
import { ButtonContentView } from './ButtonContentView';
import { NavigationBarButtonConfiguration } from '../common/NavigationTypes';

export interface BottomActionItem {
  id: string | number;
  icon: ResourceStr;
  title: string;
  isEnabled?: boolean;
}

@Component
export struct BottomActionAreaView {
  @Prop items: BottomActionItem[] = [];
  onActionTap: (id: string | number) => void = () => {};

  build() {
    Column() {
      // 顶部指示条
      // Row()
      //   .width(50)
      //   .height(4)
      //   .backgroundColor($r('app.color.line_default'))
      //   .borderRadius(2)
      //   .margin({ top: 6, bottom: 32 })

      // 按钮区域
      Flex({ direction: FlexDirection.Row, justifyContent: FlexAlign.Center }) {
        ForEach(this.items.slice(0, 4), (item: BottomActionItem, index: number) => {
          Row() {
            this.ActionButtonItem(item)
          }
          .margin({ 
            // 给中间的元素添加间距，模拟 HStack(spacing: 46)
            // 这里简单处理，除了最后一个，都加右边距
            right: index < Math.min(this.items.length, 4) - 1 ? 46 : 0 
          })
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ top: 32, bottom: 32, left: 16, right: 16 })
    .backgroundBlurStyle(BlurStyle.Thin, {
      colorMode: ThemeColorMode.SYSTEM,
      adaptiveColor: AdaptiveColor.DEFAULT,
      scale: 1.0
    })
    .borderRadius({ topLeft: 16, topRight: 16 })
  }

  @Builder
  ActionButtonItem(item: BottomActionItem) {
    Column({ space: 12 }) {
      // 使用 ButtonContentView 替代原有的 Stack + Circle + Image
      ButtonContentView({
        buttonConfig: {
          icon: item.icon,
          isEnabled: item.isEnabled,
          action: () => {
            this.onActionTap(item.id);
          }
        }
      })
      
      Text(item.title)
        .attributeModifier(new AppTextModifier(AppTextEnum.Body))
        .onClick(() => {
          if (item.isEnabled !== false) {
            this.onActionTap(item.id);
          }
        })
    }
    .opacity(item.isEnabled === false ? 0.5 : 1.0)
  }
}

@Preview
@Component
struct BottomActionAreaViewPreview {
  build() {
    BottomActionAreaView({
      items: [
        { id: 'share', icon: $r('app.media.check'), title: '分享' },
        { id: 'save', icon: $r('app.media.check'), title: '保存' },
        { id: 'like', icon: $r('app.media.check'), title: '喜欢' }
      ],
      onActionTap: (id) => {
        console.info(`Tapped: ${id}`);
      }
    })
  }
}
