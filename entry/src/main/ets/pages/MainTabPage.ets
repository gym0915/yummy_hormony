import { HomePage } from './HomePage';
import { TidyPage } from './TidyPage';
import { BlurView } from '../views/BlurView';
import { CustomAddButton } from '../views/CustomAddButton';
import { ToastView } from '../views/ToastView';

@Entry
@Preview
@Component
struct MainTabPage {
  @Provide('pageStack') pageStack: NavPathStack = new NavPathStack();
  @State showTidyViewSheet: boolean = false;

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      // 1. 主导航内容区
      Navigation(this.pageStack) {
        HomePage()
      }
      .mode(NavigationMode.Stack)
      .hideTitleBar(true)
      .hideToolBar(true)
      .height('100%')
      .width('100%')

      // 2. 底部浮动导航栏 (模仿 iOS MainTabView)
      // 仅在根页面显示
      if (this.pageStack.size() === 0) {
        Stack({ alignContent: Alignment.Bottom }) {
          // 毛玻璃背景
          BlurView()
            .height(100)
            .width('100%')
            .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
            // .hitTestBehavior(HitTestMode.None) // 视需求决定是否穿透

          // 居中添加按钮
          Column() {
            CustomAddButton({ showTidyViewSheet: $showTidyViewSheet })
          }
          .padding({ bottom: 32 }) // 增加底部内边距，使按钮上移 (适配底部导航条，需>28vp)
          .justifyContent(FlexAlign.End)
          .height('100%')
        }
        .height(120) // 增加整体高度，为按钮和 HomeIndicator 留出空间
        .width('100%')
        .hitTestBehavior(HitTestMode.Transparent) // 允许空白处点击穿透到列表? 需测试
      }

      // 3. 全局 Toast 层
      ToastView()
    }
    .height('100%')
    .width('100%')
    // 半模态表单 (TidyView)
    .bindSheet($$this.showTidyViewSheet, this.TidySheetBuilder(), {
      height: SheetSize.LARGE,
      dragBar: true,
      backgroundColor: Color.White,
      showClose: false,
      onDisappear: () => {
        this.showTidyViewSheet = false;
      }
    })
  }

  @Builder
  TidySheetBuilder() {
    TidyPage({ showTidyViewSheet: $showTidyViewSheet })
  }
}
