import { HomeViewModel } from '../viewmodel/HomeViewModel';
import { HomeCardView } from '../views/HomeCardView';
import { CustomNavigationBar } from '../views/CustomNavigationBar';
import { Formula, FormulaState } from '../models/Formula';
import { AppLogger, LogCategory, LogLevel } from '../utils/AppLogger';
import router from '@ohos.router';
import curves from '@ohos.curves';
import { AppConstants } from '../common/Constants';
import common from '@ohos.app.ability.common';
import Want from '@ohos.app.ability.Want';

@Component
@Preview
export struct HomePage {
  @State homeViewModel: HomeViewModel = new HomeViewModel();
  @State formulaCount: number = 0;

  aboutToAppear() {
    AppLogger.getInstance().log(LogLevel.Info, LogCategory.UI, 'HomePage aboutToAppear');
    // 绑定数据更新回调，确保 UI 刷新
    this.homeViewModel.onDataUpdate = (count: number) => {
      this.formulaCount = count;
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.UI, `HomePage received data update. Count: ${count}`);
    };
    // 主动加载一次
    this.homeViewModel.loadFormulas();
  }

  build() {
    Column() {
      // 1. Custom Navigation Bar
      CustomNavigationBar({
        title: '食记',
        titleIcon: $r('app.media.icon_logo2'),
        isTransparent: true,
        enableTopSafeArea: true
      })

      // 2. Content Area
      if (this.formulaCount === 0) {
        this.EmptyView()
      } else {
        Grid() {
          LazyForEach(this.homeViewModel.dataSource, (item: Formula) => {
            GridItem() {
              HomeCardView({ formula: item, homeViewModel: this.homeViewModel })
                .onClick(() => {
                  if (item.state === FormulaState.loading) {
                    return;
                  }
                  router.pushUrl({
                    url: 'pages/DetailPage',
                    params: {
                      formula: item.toJson()
                    }
                  });
                })
            }
            .transition(TransitionEffect.OPACITY.combine(TransitionEffect.scale({ x: 0.8, y: 0.8 })))
          }, (item: Formula) => `${item.id}_${item.state}_${item.imgpath || ''}`)
        }
        .columnsTemplate('1fr 1fr')
        .columnsGap(10)
        .rowsGap(10)
        .padding({ left: 16, right: 16, top: 16, bottom: 100 }) // 增加底部内边距，防止被悬浮按钮遮挡
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .animation({ curve: curves.springMotion() }) // 列表布局的弹簧动画
      }
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 180,
      colors: [
        [$r('app.color.brand_secondary'), 0.0],
        [$r('app.color.background_white'), 1.0]
      ]
    })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }

  @Builder
  EmptyView() {
    Column() {
      Column({ space: 8 }) {
        Image($r('app.media.icon_flowers'))
          .width(145)
          .height(145)
          .objectFit(ImageFit.Contain)

        Text('终于等到你！\n点击下方按钮开始')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .textAlign(TextAlign.Center)

        Text('如何使用？')
          .fontSize(14)
          .fontColor($r('app.color.text_light_gray'))
          .decoration({ type: TextDecorationType.Underline })
          .margin({ top: 12 })
          .onClick(() => {
            let context = getContext(this) as common.UIAbilityContext;
            let want: Want = {
              action: 'ohos.want.action.viewData',
              entities: ['entity.system.browsable'],
              uri: AppConstants.HELP_URL
            };
            context.startAbility(want);
          })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}
