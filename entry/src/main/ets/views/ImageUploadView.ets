import { AppTextEnum, AppTextModifier } from '../common/AppText';

@Component
export struct ImageUploadView {
  onTap: () => void = () => {};

  build() {
    Column({ space: 16 }) {
      Image($r('app.media.icon_photo'))
        .width(96)
        .height(96)
        .objectFit(ImageFit.Contain)
      
      Text("点击这里，添加美食照片")
        .attributeModifier(new AppTextModifier(AppTextEnum.Body))
    }
    .width('100%')
    .aspectRatio(3/4)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor($r('app.color.background_default'))
    .borderRadius(16)
    .border({
      width: 1,
      color: $r('app.color.line_default'),
      style: BorderStyle.Dashed,
      radius: 16
    })
    .onClick(() => {
      this.onTap();
    })
  }
}

@Preview
@Component
struct ImageUploadViewPreview {
  build() {
    ImageUploadView({
      onTap: () => {
        console.info('Upload tapped');
      }
    })
    .padding(16)
  }
}
