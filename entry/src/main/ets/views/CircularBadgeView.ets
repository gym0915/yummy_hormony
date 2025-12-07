/*
 * CircularBadgeView.ets
 *
 * 对应 iOS: CircularBadgeView.swift
 * 圆形徽章视图组件
 * 用于显示数字或小标识的圆形背景视图
 */

@Component
export struct CircularBadgeView {
  @Prop badgeColor: ResourceColor = $r('app.color.brand_secondary');
  @Prop badgeSize: number = 24;
  @BuilderParam content: () => void;

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Circle()
        .fill(this.badgeColor)
        .width(this.badgeSize)
        .height(this.badgeSize)

      if (this.content) {
        this.content()
      }
    }
    .width(this.badgeSize)
    .height(this.badgeSize)
  }
}
