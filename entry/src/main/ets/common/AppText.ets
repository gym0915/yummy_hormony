
/**
 * App 文本样式枚举
 * 对应 iOS: AppText enum in Text.swift
 */
export enum AppTextEnum {
  NavigationTitle,
  Tag,
  CardTitle,
  CardGray,
  DataText,
  Body,
  Title,
  Subtitle
}

/**
 * 文本样式修饰器
 * 对应 iOS: extension Text { func appStyle(...) }
 * 使用方法: Text('...').attributeModifier(new AppTextModifier(AppTextEnum.Body))
 */
export class AppTextModifier implements AttributeModifier<TextAttribute> {
  private style: AppTextEnum;

  constructor(style: AppTextEnum) {
    this.style = style;
  }

  applyNormalAttribute(instance: TextAttribute): void {
    switch (this.style) {
      case AppTextEnum.NavigationTitle:
        instance.fontSize(28); // .title
        instance.fontColor($r('app.color.text_primary'));
        instance.fontWeight(FontWeight.Bold);
        // instance.fontFamily('HarmonyOS Sans Rounded'); // 暂不支持直接映射 rounded design
        break;

      case AppTextEnum.Title:
        instance.fontSize(20); // .title3
        instance.fontColor($r('app.color.text_primary'));
        instance.fontWeight(FontWeight.Bold);
        break;

      case AppTextEnum.Subtitle:
        instance.fontSize(17); // .headline
        instance.fontColor($r('app.color.text_light_gray'));
        instance.fontWeight(FontWeight.Medium); // .semibold -> Medium
        break;

      case AppTextEnum.Body:
        instance.fontSize(17); // .body
        instance.fontColor($r('app.color.text_primary'));
        instance.fontWeight(FontWeight.Regular);
        break;

      case AppTextEnum.Tag:
        instance.fontSize(12); // .caption
        instance.fontColor($r('app.color.accent'));
        instance.fontWeight(FontWeight.Lighter); // .light
        break;

      case AppTextEnum.DataText:
        instance.fontSize(12); // .caption
        instance.fontColor($r('app.color.text_light_gray'));
        instance.fontWeight(FontWeight.Lighter); // .light
        break;

      case AppTextEnum.CardTitle:
        instance.fontSize(16); // .callout
        instance.fontColor($r('app.color.text_primary'));
        instance.fontWeight(FontWeight.Regular);
        break;

      case AppTextEnum.CardGray:
        instance.fontSize(16); // .callout
        instance.fontColor($r('app.color.text_light_gray'));
        instance.fontWeight(FontWeight.Regular);
        break;
    }
  }
}

/**
 * 封装的 AppText 组件，方便直接使用
 * 使用方法: AppText({ text: 'Hello', style: AppTextEnum.Body })
 */
@Component
export struct AppText {
  @Prop text: string = '';
  @Prop style: AppTextEnum = AppTextEnum.Body;

  build() {
    Text(this.text)
      .attributeModifier(new AppTextModifier(this.style))
  }
}
