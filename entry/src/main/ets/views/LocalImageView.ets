import { AppLogger, LogCategory, LogLevel } from '../utils/AppLogger';

@Component
export struct LocalImageView {
  @Prop imagePath: string;
  @Prop placeholder: string;
  @Prop enableZoomEffect: boolean = false;
  @Prop scrollY: number = 0;

  @State absolutePath: string = '';
  @State baseHeight: number = 0;

  aboutToAppear() {
    this.updatePath();
  }
  
  private updatePath() {
    AppLogger.getInstance().log(LogLevel.Debug, LogCategory.Image, `LocalImageView updatePath input: ${this.imagePath}`);
    if (this.imagePath && this.imagePath.length > 0) {
      // 简单处理：假设 imagePath 是文件名或相对路径
      // 鸿蒙 Image 组件支持 file:// 协议访问沙箱文件
      const context = getContext(this);
      
      // 打印 filesDir 以便调试
      AppLogger.getInstance().log(LogLevel.Debug, LogCategory.Image, `Context filesDir: ${context.filesDir}`);

      // 如果路径不包含 filesDir，则拼接
      // 注意：实际逻辑取决于存储时返回的路径格式
      // 假设存储为 relative path
      this.absolutePath = 'file://' + context.filesDir + '/' + this.imagePath;
      
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Image, `Resolved absolutePath: ${this.absolutePath}`);
    } else {
      AppLogger.getInstance().log(LogLevel.Warning, LogCategory.Image, `LocalImageView received empty imagePath`);
    }
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      if (this.absolutePath) {
        Image(this.absolutePath)
          .objectFit(ImageFit.Cover)
          .width('100%')
          .height(this.enableZoomEffect && this.scrollY < 0 && this.baseHeight > 0 
            ? this.baseHeight + Math.abs(this.scrollY) 
            : '100%')
          .draggable(false)
          .onComplete((event) => {
             AppLogger.getInstance().log(LogLevel.Info, LogCategory.Image, `Image loaded successfully: ${this.absolutePath}. Size: ${event?.width}x${event?.height}`);
          })
          .onError((e) => {
             AppLogger.getInstance().log(LogLevel.Error, LogCategory.Image, `Failed to load image: ${this.absolutePath}. Error: ${JSON.stringify(e)}`);
          })
          .geometryTransition('image') // Optional: simpler animation
      } else {
        Column({ space: 8 }) {
          Image($r('app.media.icon_photo')) // 确保 icon_photo 存在
            .width(40)
            .height(40)
            .fillColor($r('app.color.text_light_gray'))
            .draggable(false)
          Text(this.placeholder)
            .fontSize(12)
            .fontColor($r('app.color.text_light_gray'))
        }
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.background_default'))
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .clip(false) // 允许子视图溢出
    .onAreaChange((oldValue: Area, newValue: Area) => {
      if (newValue.height > 0) {
        this.baseHeight = newValue.height as number;
      }
    })
  }
}
