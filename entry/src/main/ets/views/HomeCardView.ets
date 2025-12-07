import { Formula, FormulaState, Ingredients } from '../models/Formula';
import { TagView } from './TagView';
import { LocalImageView } from './LocalImageView';
import { HomeViewModel } from '../viewmodel/HomeViewModel';
import { ButtonContentView } from './ButtonContentView';
import { HapticsManager, ImpactStyle } from '../utils/HapticsManager';
import { NavigationBarButtonConfiguration } from '../common/NavigationTypes';
import { AppTextEnum, AppTextModifier } from '../common/AppText';

@Component
export struct HomeCardView {
  @ObjectLink formula: Formula;
  @ObjectLink homeViewModel: HomeViewModel;

  @State progress: number = 0;
  private timerId: number = -1;

  // Constants
  private readonly cardAspectRatio: number = 3 / 4;
  private readonly textHeight: number = 46;

  aboutToAppear() {
    // 移除手动 startProgress，由 LoadingContent 的 onAppear 接管
  }

  aboutToDisappear() {
    this.stopProgress();
  }

  startProgress() {
    if (this.timerId !== -1) {
      return;
    }
    // 立即执行一次更新
    this.updateProgress();
    
    this.timerId = setInterval(() => {
      this.updateProgress();
    }, 100);
  }

  updateProgress() {
    if (this.formula.state !== FormulaState.loading) {
      return;
    }

    // 参考 iOS HomeViewModel.virtualProgress 的分段进度逻辑
    // segments: [(target, duration)]
    const segments: number[][] = [
      [0.30, 2.0],
      [0.60, 4.0],
      [0.85, 6.0],
      [0.93, 8.0],
      [0.98, 20.0]
    ];

    const now = new Date().getTime();
    // 确保 formula.date 是有效的 Date 对象，否则使用当前时间作为降级
    const startDate = (this.formula.date instanceof Date) ? this.formula.date.getTime() : now;
    
    // 计算流逝时间 (秒)
    let elapsed = Math.max(0, (now - startDate) / 1000);
    
    let current = 0;
    let remaining = elapsed;

    for (let i = 0; i < segments.length; i++) {
      const target = segments[i][0];
      const duration = segments[i][1];

      if (remaining <= 0) {
        break;
      }

      const delta = target - current;
      if (remaining >= duration) {
        current = target;
        remaining -= duration;
      } else {
        const ratio = remaining / duration;
        current += delta * ratio;
        remaining = 0;
      }
    }

    // 限制最大进度为 98% (0.98)
    const finalProgress = Math.min(Math.max(0, current), 0.98) * 100;
    
    // 只有当计算出的进度大于当前进度时才更新，避免回退 (虽然基于时间不应该回退)
    if (finalProgress > this.progress) {
      this.progress = finalProgress;
    }
  }

  stopProgress() {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // Main Content
      if (this.formula.state === FormulaState.loading) {
        this.LoadingContent()
      } else if (this.formula.state === FormulaState.error) {
        this.ErrorContent()
      } else {
        // Upload or Finish State - Apply the nested padding design
        // 白色外层容器
        Column() {
          // 内容容器，有 4px padding
          Column() {
             if (this.formula.state === FormulaState.upload) {
               this.UploadContentBody()
             } else {
               this.FinishContentBody()
             }
          }
          .padding(4)
        }
        .width('100%')
        .aspectRatio(this.cardAspectRatio) // Keep aspect ratio for Grid consistency if needed, or remove to match iOS flexible height
        .backgroundColor($r('app.color.background_white'))
        .borderRadius(8)
        .shadow({ radius: 2, color: $r('app.color.line_default'), offsetX: 1, offsetY: 1 })
        .clip(true)
      }

      // Delete Overlay
      if (this.homeViewModel.deleteOverlayTargetId === this.formula.id) {
        this.DeleteOverlay()
      }
    }
    .width('100%')
    .gesture(
      LongPressGesture()
        .onAction(() => {
           if (this.formula.state === FormulaState.upload || this.formula.state === FormulaState.finish) {
             HapticsManager.getInstance().impact(ImpactStyle.Medium);
             this.homeViewModel.requestDeleteConfirmation(this.formula.id);
           }
        })
    )
  }

  @Builder
  LoadingContent() {
    Column({ space: 12 }) {
      Image($r('app.media.icon_write'))
        .width(96)
        .height(96)
      
      Column({ space: 8 }) {
        Row() {
          Text("正在整理...")
            .attributeModifier(new AppTextModifier(AppTextEnum.CardTitle))
          Text(`${this.progress.toFixed(0)}%`)
            .attributeModifier(new AppTextModifier(AppTextEnum.CardTitle))
        }
        
        Progress({ value: this.progress, total: 100, type: ProgressType.Linear })
          .color($r('app.color.accent'))
          .width(80)
          .style({ strokeWidth: 4 })
      }
    }
    .width('100%')
    .aspectRatio(this.cardAspectRatio)
    .backgroundColor($r('app.color.background_white'))
    .borderRadius(8)
    .shadow({ radius: 2, color: $r('app.color.line_default'), offsetX: 1, offsetY: 1 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .onAppear(() => {
      this.startProgress();
    })
    .onDisAppear(() => {
      this.stopProgress();
    })
  }

  @Builder
  ErrorContent() {
    Column({ space: 6 }) {
      Image($r('app.media.icon_fail'))
        .width(96)
        .height(96)
      Text("整理失败")
        .attributeModifier(new AppTextModifier(AppTextEnum.CardTitle))
      Text("点击重试")
        .attributeModifier(new AppTextModifier(AppTextEnum.CardTitle))
    }
    .width('100%')
    .aspectRatio(this.cardAspectRatio)
    .backgroundColor($r('app.color.background_white'))
    .borderRadius(8)
    .shadow({ radius: 2, color: $r('app.color.line_default'), offsetX: 1, offsetY: 1 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .onClick(() => {
      this.homeViewModel.retry(this.formula);
    })
  }

  @Builder
  UploadContentBody() {
    Column() {
      // Image Area
      Stack({ alignContent: Alignment.TopStart }) {
        // Centered Content
        Column() {
          Image($r('app.media.icon_photo'))
            .width(96)
            .height(96)
            .draggable(false)
          Text("选张美食图片吧")
            .attributeModifier(new AppTextModifier(AppTextEnum.CardTitle))
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor($r('app.color.background_default'))
        .borderRadius(8) // iOS clipShape(RoundedRectangle(cornerRadius: 8)) inside padding

        // Top Left Tag
        if (this.formula.tags && this.formula.tags.length > 0) {
          Row() {
            TagView({ text: this.formula.tags[0] })
          }
          .padding(8)
        }
      }
      .layoutWeight(1) // Fill remaining space
      .width('100%')

      // Text Area
      Column() {
        Text(this.formula.name)
          .attributeModifier(new AppTextModifier(AppTextEnum.CardTitle))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .padding({ left: 5, right: 5, top: 10, bottom: 10 }) // iOS .padding(.horizontal, 5) .padding(.vertical, 10)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  FinishContentBody() {
    Column() {
      // Image Area
      Stack({ alignContent: Alignment.TopStart }) {
        // Image
        LocalImageView({
          imagePath: this.formula.imgpath || '',
          placeholder: '暂无图片'
        })
        .width('100%')
        .height('100%')
        .borderRadius(8) // iOS clipShape(RoundedRectangle(cornerRadius: 8)) inside padding
        .clip(true)

        // Top Left Tag
        if (this.formula.tags && this.formula.tags.length > 0) {
          Row() {
            TagView({ text: this.formula.tags[0] })
          }
          .padding(8)
        }
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor($r('app.color.background_default'))
      .borderRadius(8)

      // Text Area
      Column() {
        Text(this.formula.name)
          .attributeModifier(new AppTextModifier(AppTextEnum.CardTitle))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .padding({ left: 5, right: 5, top: 10, bottom: 10 }) // iOS .padding(.horizontal, 5) .padding(.vertical, 10)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  DeleteOverlay() {
    Stack() {
       // Background
       Rect()
         .width('100%')
         .height('100%')
         .fill($r('app.color.background_default'))
         .opacity(0.85)
       
       // Trash Button
       Column() {
         ButtonContentView({
           buttonConfig: {
             icon: $r('app.media.trash_2'),
             action: () => {
               this.showDeleteDialog();
             }
           }
         })
       }
       .width(48)
       .height(48)
       .backgroundColor($r('app.color.background_white'))
       .borderRadius(24)
       .justifyContent(FlexAlign.Center)
       .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .aspectRatio(this.cardAspectRatio)
    .borderRadius(8)
    .clip(true)
    .onClick(() => {
       this.showDeleteDialog()
    })
  }

  showDeleteDialog() {
    AlertDialog.show({
      title: '删除菜谱',
      message: '确定要删除这个菜谱吗？此操作无法撤销。',
      primaryButton: {
        value: '取消',
        action: () => {
          this.homeViewModel.cancelDeleteConfirmation();
        }
      },
      secondaryButton: {
        value: '删除',
        fontColor: Color.Red,
        action: () => {
          this.homeViewModel.deleteFormula(this.formula);
        }
      }
    })
  }
}

@Preview
@Component
struct HomeCardViewPreview {
  @State homeViewModel: HomeViewModel = new HomeViewModel();

  // Loading State
  @State loadingFormula: Formula = new Formula(
    "正在整理...",
    new Ingredients(), [], [], [], [], [],
    new Date(),
    FormulaState.loading,
    "测试 Prompt"
  );

  // Error State
  @State errorFormula: Formula = new Formula(
    "整理失败",
    new Ingredients(), [], [], [], [], [],
    new Date(),
    FormulaState.error,
    "测试 Prompt"
  );

  // Upload State (Wait for image)
  @State uploadFormula: Formula = new Formula(
    "宫保鸡丁",
    new Ingredients(), [], [], [], [], ["川菜", "辣"],
    new Date(),
    FormulaState.upload,
    "测试 Prompt"
  );

  // Finish State
  @State finishFormula: Formula = new Formula(
    "红烧肉",
    new Ingredients(), [], [], [], [], ["家常菜", "慢炖"],
    new Date(),
    FormulaState.finish,
    "测试 Prompt",
    "/common/images/sample.jpg", // Mock path
    false
  );

  build() {
    Scroll() {
      Column({ space: 20 }) {
        Text("Loading State")
          .fontSize(14)
          .fontColor(Color.Gray)
          .width('100%')
          .textAlign(TextAlign.Start)
        
        HomeCardView({ formula: this.loadingFormula, homeViewModel: this.homeViewModel })
          .width('48%') // Simulate Grid Item width roughly

        Text("Error State")
          .fontSize(14)
          .fontColor(Color.Gray)
          .width('100%')
          .textAlign(TextAlign.Start)

        HomeCardView({ formula: this.errorFormula, homeViewModel: this.homeViewModel })
          .width('48%')

        Text("Upload State")
          .fontSize(14)
          .fontColor(Color.Gray)
          .width('100%')
          .textAlign(TextAlign.Start)

        HomeCardView({ formula: this.uploadFormula, homeViewModel: this.homeViewModel })
          .width('48%')

        Text("Finish State")
          .fontSize(14)
          .fontColor(Color.Gray)
          .width('100%')
          .textAlign(TextAlign.Start)

        HomeCardView({ formula: this.finishFormula, homeViewModel: this.homeViewModel })
          .width('48%')
      }
      .padding(20)
      .width('100%')
      .backgroundColor($r('app.color.background_default'))
    }
  }
}
