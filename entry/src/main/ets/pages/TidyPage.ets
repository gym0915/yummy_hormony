import { promptAction } from '@kit.ArkUI';
import { CustomNavigationBar } from '../views/CustomNavigationBar';
import { ToastManager } from '../utils/ToastManager';
import { ToastStyle } from '../common/ToastTypes';
import { ToastView } from '../views/ToastView';
import { FormulaGenerationService } from '../services/FormulaGenerationService';

@Component
export struct TidyPage {
  @Link showTidyViewSheet: boolean;
  @State text: string = "";
  @State isButtonEnabled: boolean = false;

  build() {
    Stack() {
      Column() {
        CustomNavigationBar({
          title: "整理",
          titleIcon: $r('app.media.icon_write2'),
          isTransparent: true,
          enableTopSafeArea: false,
          trailingButtonRight: {
            icon: $r('app.media.check'),
            isEnabled: this.isButtonEnabled,
            action: () => {
              console.info('TidyPage: Check button clicked with text: ' + this.text);
              import('../utils/AppLogger').then((mod) => {
                  mod.AppLogger.getInstance().log(mod.LogLevel.Info, mod.LogCategory.Formula, `TidyPage check button clicked. Input length: ${this.text.length}, Content: ${this.text.substring(0, 100)}...`);
              });
              if (this.text.trim().length === 0) {
                ToastManager.getInstance().show("请输入内容", ToastStyle.Warning);
              } else {
                // 触发菜谱生成
                FormulaGenerationService.getInstance().generateAndSave(this.text);
                this.showTidyViewSheet = false;
              }
            }
          }
        })
        .padding({ top: 16 }) // 增加顶部间距，避免紧贴顶部

        // 3. Text Editor Section (文本编辑区)
        Column() {
          TextArea({
            text: this.text,
            placeholder: "把美食文案粘贴进来吧，即刻拥有条理清晰的美食笔记，告别杂乱！"
          })
            .width('100%')
            .height('100%')
            .backgroundColor(Color.White)
            .borderRadius(16)
            .fontColor($r('app.color.text_primary'))
            .placeholderColor($r('app.color.text_light_gray'))
            .padding(16)
            .onChange((value: string) => {
              this.text = value;
              this.isButtonEnabled = value.trim().length > 0;
            })
        }
        .layoutWeight(1) // Fill remaining space
        .padding(16)
        // 模拟 iOS 的阴影与边框效果
        .shadow({ radius: 4, color: '#1A000000', offsetX: 0, offsetY: 2 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F2F2F7') // iOS System Gray 6

      // Toast Layer
      ToastView()
    }
    .width('100%')
    .height('100%')
  }
}
