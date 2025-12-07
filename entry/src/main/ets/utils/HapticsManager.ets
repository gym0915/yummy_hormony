import vibrator from '@ohos.vibrator';
import { BusinessError } from '@ohos.base';
import { AppLogger, LogCategory, LogLevel } from './AppLogger';

/**
 * 震动强度枚举
 * 对应 iOS UIImpactFeedbackGenerator.FeedbackStyle
 */
export enum ImpactStyle {
  Light = 'light',
  Medium = 'medium',
  Heavy = 'heavy',
  Soft = 'soft', // iOS soft 对应鸿蒙 soft
  Rigid = 'rigid' // iOS rigid 对应鸿蒙 rigid
}

/**
 * 通知类型枚举
 * 对应 iOS UINotificationFeedbackGenerator.FeedbackType
 */
export enum NotificationType {
  Success = 'success',
  Warning = 'warning',
  Error = 'error'
}

/**
 * 全局震动反馈管理器
 * 对应 iOS Utilities/HapticsManager.swift
 */
export class HapticsManager {
  private static instance: HapticsManager;

  private constructor() {}

  public static getInstance(): HapticsManager {
    if (!HapticsManager.instance) {
      HapticsManager.instance = new HapticsManager();
    }
    return HapticsManager.instance;
  }

  /**
   * 冲击类型的震动反馈
   * @param style 震动强度
   */
  public impact(style: ImpactStyle): void {
    try {
      // 鸿蒙预置震动效果映射
      // haptic.effect.soft
      // haptic.effect.rigid
      // haptic.effect.sharp (对应 light)
      // haptic.effect.thud (对应 heavy)
      let effectId = 'haptic.effect.soft';
      switch (style) {
        case ImpactStyle.Light:
          effectId = 'haptic.effect.sharp';
          break;
        case ImpactStyle.Medium:
          effectId = 'haptic.effect.soft'; // 暂用 soft 模拟 medium
          break;
        case ImpactStyle.Heavy:
          effectId = 'haptic.effect.thud';
          break;
        case ImpactStyle.Soft:
          effectId = 'haptic.effect.soft';
          break;
        case ImpactStyle.Rigid:
          effectId = 'haptic.effect.rigid';
          break;
      }

      vibrator.startVibration({
        type: 'preset',
        effectId: effectId,
        count: 1
      }, {
        usage: 'touch'
      }).catch((error: BusinessError) => {
        AppLogger.getInstance().log(LogLevel.Error, LogCategory.UI, `Vibration failed: ${JSON.stringify(error)}`);
      });
    } catch (error) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.UI, `Vibration exception: ${JSON.stringify(error)}`);
    }
  }

  /**
   * 通知类型的震动反馈
   * @param type 通知类型
   */
  public notification(type: NotificationType): void {
    // 鸿蒙暂时没有专门的 notification preset，用连续震动模拟或使用不同强度的 preset
    try {
      let effectId = 'haptic.effect.soft';
      switch (type) {
        case NotificationType.Success:
           // 成功通常是短促轻快的，可以用 sharp
           effectId = 'haptic.effect.sharp';
           break;
        case NotificationType.Warning:
           // 警告通常稍重
           effectId = 'haptic.effect.soft';
           break;
        case NotificationType.Error:
           // 错误通常较重
           effectId = 'haptic.effect.thud';
           break;
      }

      // 对于 Notification，iOS 通常是双击或特定模式，这里简单模拟单次
      // 如果需要更复杂模式，可以使用 'time' 类型自定义时长序列
      vibrator.startVibration({
        type: 'preset',
        effectId: effectId,
        count: type === NotificationType.Success ? 1 : 2 // 成功震1下，其他震2下模拟引起注意
      }, {
        usage: 'touch'
      }).catch((error: BusinessError) => {
        AppLogger.getInstance().log(LogLevel.Error, LogCategory.UI, `Notification vibration failed: ${JSON.stringify(error)}`);
      });

    } catch (error) {
       AppLogger.getInstance().log(LogLevel.Error, LogCategory.UI, `Notification vibration exception: ${JSON.stringify(error)}`);
    }
  }

  /**
   * 选择反馈：轻微震动
   * 用于选择操作的反馈 (Picker, Toggle 等)
   */
  public selection(): void {
    // 对应 iOS UISelectionFeedbackGenerator
    this.impact(ImpactStyle.Light);
  }

  /**
   * 成功反馈：震动 + 音效
   * (鸿蒙侧暂只实现震动，音效需 AVPlayer)
   */
  public successWithSound(): void {
    this.notification(NotificationType.Success);
    // TODO: Play system sound if needed
  }
}
