import { hilog } from '@kit.PerformanceAnalysisKit';

/**
 * 统一日志管理器
 * 对应 iOS: Utilities/AppLogger.swift
 */
export enum LogLevel {
  Debug = 0,
  Info = 1,
  Warning = 2,
  Error = 3,
  Critical = 4
}

export enum LogCategory {
  General = "General",
  Network = "Network",
  UI = "UI",
  Service = "Service",
  ViewModel = "ViewModel",
  Database = "Database", // CoreData -> Database
  Camera = "Camera",
  Image = "Image",
  Share = "Share",
  Notification = "Notification",
  Formula = "Formula",
  Cuisine = "Cuisine",
  App = "App",
  Business = "Business"
}

export class AppLogger {
  private static instance: AppLogger;
  private static readonly DOMAIN: number = 0x0100; // 自定义 Domain
  private static readonly MAX_LOG_SIZE: number = 2048;
  private static readonly TRUNCATE_INDICATOR_LENGTH: number = 100;
  
  private isLoggingEnabled: boolean = true;
  private minimumLogLevel: LogLevel = LogLevel.Debug; // 默认 Debug，可根据环境调整

  private constructor() {
    // 可以在这里根据构建模式设置默认级别
    // ArkTS 目前没有直接的 DEBUG 宏，通常通过 BuildProfile 或 config 传递
  }

  public static getInstance(): AppLogger {
    if (!AppLogger.instance) {
      AppLogger.instance = new AppLogger();
    }
    return AppLogger.instance;
  }

  // MARK: - Static Helpers
  // (Removed duplicate implementations to use Convenience Methods below)
  
  // MARK: - Configuration

  public setMinimumLogLevel(level: LogLevel): void {
    this.minimumLogLevel = level;
  }

  public setLoggingEnabled(enabled: boolean): void {
    this.isLoggingEnabled = enabled;
  }

  // MARK: - Core Logging

  public log(
    level: LogLevel,
    category: LogCategory = LogCategory.General,
    message: string
  ): void {
    if (!this.isLoggingEnabled || level < this.minimumLogLevel) {
      return;
    }

    const processedMessage = this.processMessage(message);
    const emoji = this.getLevelEmoji(level);
    const categoryEmoji = this.getCategoryEmoji(category);
    
    // 格式: 🔧 [📱 General] message
    // Tag 使用 Category 名称，方便在 DevEco Studio 中过滤
    const logContent = `${emoji} [${categoryEmoji} ${category}] ${processedMessage}`;
    const tag = category; 

    switch (level) {
      case LogLevel.Debug:
        hilog.debug(AppLogger.DOMAIN, tag, '%{public}s', logContent);
        break;
      case LogLevel.Info:
        hilog.info(AppLogger.DOMAIN, tag, '%{public}s', logContent);
        break;
      case LogLevel.Warning:
        hilog.warn(AppLogger.DOMAIN, tag, '%{public}s', logContent);
        break;
      case LogLevel.Error:
        hilog.error(AppLogger.DOMAIN, tag, '%{public}s', logContent);
        break;
      case LogLevel.Critical:
        hilog.fatal(AppLogger.DOMAIN, tag, '%{public}s', logContent);
        break;
    }
  }

  // MARK: - Convenience Methods

  public static debug(message: string, category: LogCategory = LogCategory.General): void {
    AppLogger.getInstance().log(LogLevel.Debug, category, message);
  }

  public static info(message: string, category: LogCategory = LogCategory.General): void {
    AppLogger.getInstance().log(LogLevel.Info, category, message);
  }

  public static warn(message: string, category: LogCategory = LogCategory.General): void {
    AppLogger.getInstance().log(LogLevel.Warning, category, message);
  }

  public static error(message: string, category: LogCategory = LogCategory.General): void {
    AppLogger.getInstance().log(LogLevel.Error, category, message);
  }

  public static critical(message: string, category: LogCategory = LogCategory.General): void {
    AppLogger.getInstance().log(LogLevel.Critical, category, message);
  }

  // MARK: - Data Processing

  private processMessage(message: string): string {
    // 简单长度检查，ArkTS string 是 UTF-16，这里简化处理字符数
    if (message.length <= AppLogger.MAX_LOG_SIZE) {
      return message;
    }

    const truncateAt = AppLogger.MAX_LOG_SIZE - AppLogger.TRUNCATE_INDICATOR_LENGTH;
    const truncated = message.substring(0, truncateAt);
    const remaining = message.length - truncateAt;
    
    return `${truncated}... (截断 ${remaining} 字符)`;
  }

  // MARK: - Special Purpose Methods

  public static logJSON(
    object: object, 
    description: string, 
    category: LogCategory = LogCategory.General
  ): void {
    try {
      const jsonStr = JSON.stringify(object);
      AppLogger.getInstance().log(LogLevel.Debug, category, `${description} (JSON): ${jsonStr}`);
    } catch (e) {
      AppLogger.getInstance().log(LogLevel.Error, category, `无法序列化 JSON: ${description}`);
    }
  }

  public static logTiming(
    description: string,
    duration: number, // seconds
    category: LogCategory = LogCategory.General
  ): void {
    const formatted = duration.toFixed(3);
    AppLogger.getInstance().log(LogLevel.Info, category, `⏱️ ${description}: ${formatted}s`);
  }

  // MARK: - Helpers

  private getLevelEmoji(level: LogLevel): string {
    switch (level) {
      case LogLevel.Debug: return "🔧";
      case LogLevel.Info: return "ℹ️";
      case LogLevel.Warning: return "⚠️";
      case LogLevel.Error: return "❌";
      case LogLevel.Critical: return "🔥";
    }
  }

  private getCategoryEmoji(category: LogCategory): string {
    switch (category) {
      case LogCategory.General: return "📱";
      case LogCategory.Network: return "🌐";
      case LogCategory.UI: return "🎨";
      case LogCategory.Service: return "⚙️";
      case LogCategory.ViewModel: return "🧠";
      case LogCategory.Database: return "💾";
      case LogCategory.Camera: return "📸";
      case LogCategory.Image: return "🖼️";
      case LogCategory.Share: return "📤";
      case LogCategory.Notification: return "📱";
      case LogCategory.Formula: return "🍳";
      case LogCategory.Cuisine: return "🥘";
      case LogCategory.App: return "🌅";
      case LogCategory.Business: return "💼";
      default: return "📝";
    }
  }
}
