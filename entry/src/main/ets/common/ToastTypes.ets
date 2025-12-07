export enum ToastStyle {
  Success = 'success',
  Warning = 'warning',
  Error = 'error'
}

export enum ToastPosition {
  Top = 'top',
  Bottom = 'bottom'
}

export interface ToastItem {
  id: string;
  message: string;
  style: ToastStyle;
  duration: number;
  position: ToastPosition;
  dedupeKey: string;
}
