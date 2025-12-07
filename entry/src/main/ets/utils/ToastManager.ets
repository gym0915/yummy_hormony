import { ToastItem, ToastPosition, ToastStyle } from '../common/ToastTypes';
import { util } from '@kit.ArkTS';
import vibrator from '@ohos.vibrator';

export class ToastManager {
  private static instance: ToastManager;
  private queue: ToastItem[] = [];
  private pendingDedupeKeys: Set<string> = new Set();
  private dismissTimer: number = -1;

  private constructor() {}

  public static getInstance(): ToastManager {
    if (!ToastManager.instance) {
      ToastManager.instance = new ToastManager();
    }
    return ToastManager.instance;
  }

  public show(message: string,
              style: ToastStyle = ToastStyle.Success,
              duration: number = 2000,
              position: ToastPosition = ToastPosition.Bottom): void {

    const dedupeKey = `${message}|${style}|${position}`;
    const item: ToastItem = {
      id: util.generateRandomUUID(true),
      message: message,
      style: style,
      duration: duration,
      position: position,
      dedupeKey: dedupeKey
    };

    // 1. Check if current toast is the same (refresh duration)
    const currentToast = AppStorage.get<ToastItem>('currentToast');
    if (currentToast && currentToast.dedupeKey === dedupeKey) {
      this.startDismissTimer(duration);
      return;
    }

    // 2. Check if already in queue (dedupe)
    if (this.pendingDedupeKeys.has(dedupeKey)) {
      return;
    }

    // 3. Show immediately or enqueue
    if (!currentToast) {
      this.present(item);
    } else {
      this.queue.push(item);
      this.pendingDedupeKeys.add(dedupeKey);
    }
  }

  public dismissImmediately(): void {
    clearTimeout(this.dismissTimer);
    AppStorage.setOrCreate('currentToast', undefined);
    this.queue = [];
    this.pendingDedupeKeys.clear();
  }

  private present(item: ToastItem): void {
    AppStorage.setOrCreate('currentToast', item);
    this.pendingDedupeKeys.delete(item.dedupeKey);

    // Haptics
    this.triggerHaptic(item.style);

    this.startDismissTimer(item.duration);
  }

  private startDismissTimer(duration: number): void {
    clearTimeout(this.dismissTimer);
    this.dismissTimer = setTimeout(() => {
      // Animate out (handled by UI transition usually, but we trigger removal)
      AppStorage.setOrCreate('currentToast', undefined);
      
      // Wait a bit for exit animation before showing next
      setTimeout(() => {
        this.showNextIfNeeded();
      }, 300); 
    }, duration);
  }

  private showNextIfNeeded(): void {
    const currentToast = AppStorage.get<ToastItem>('currentToast');
    if (!currentToast && this.queue.length > 0) {
      const next = this.queue.shift();
      if (next) {
        this.present(next);
      }
    }
  }

  private triggerHaptic(style: ToastStyle): void {
    try {
      let duration = 50;
      switch (style) {
        case ToastStyle.Success:
          duration = 50;
          break;
        case ToastStyle.Warning:
          duration = 100;
          break;
        case ToastStyle.Error:
          duration = 200;
          break;
        default:
          duration = 50;
      }
      
      vibrator.startVibration({
        type: 'time',
        duration: duration,
      }, {
        id: 0,
        usage: 'unknown'
      });
    } catch (err) {
      console.error('ToastManager: Failed to vibrate', err);
    }
  }
}
