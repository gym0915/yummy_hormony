export interface NavigationBarButtonConfiguration {
  icon?: ResourceStr; // 图标资源 ($r('app.media.xxx') 或 路径字符串)
  text?: string | Resource; // 文本
  action?: () => void; // 点击回调
  isEnabled?: boolean; // 是否可用 (默认 true)
  badgeCount?: number; // 徽标数
}
