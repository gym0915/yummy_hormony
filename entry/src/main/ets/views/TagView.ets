import { AppTextEnum, AppTextModifier } from '../common/AppText';

@Component
export struct TagView {
  @Prop text: string;

  build() {
    Text(this.text)
      .attributeModifier(new AppTextModifier(AppTextEnum.Tag))
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .padding({ left: 8, right: 8, top: 8, bottom: 8 })
      .backgroundColor($r('app.color.background_tag'))
      .borderRadius(50) // Capsule shape (approximate with large radius)
      .constraintSize({ minWidth: 50 })
      .textAlign(TextAlign.Center)
  }
}
