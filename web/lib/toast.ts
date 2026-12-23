// 토스트(짧은 알림)와 스낵바(버튼이 딸린 알림). 한 번에 하나만 보이고 새 알림이 앞의 것을 밀어낸다.
export type ToastAction = { label: string; onClick: () => void };
export type ToastItem = { id: number; message: string; action?: ToastAction };

const TOAST_MS = 2500;
const SNACKBAR_MS = 5000; // 버튼을 누를 틈을 준다

let current: ToastItem | null = null;
let timer: ReturnType<typeof setTimeout> | undefined;
let nextId = 1;
const listeners = new Set<() => void>();

function set(item: ToastItem | null) {
  current = item;
  listeners.forEach((l) => l());
}

/** 알림을 띄운다. action을 주면 스낵바가 되어 더 오래 머문다. */
export function toast(message: string, action?: ToastAction): void {
  clearTimeout(timer);
  const item = { id: nextId++, message, action };
  set(item);
  timer = setTimeout(() => dismissToast(item.id), action ? SNACKBAR_MS : TOAST_MS);
}

export function dismissToast(id: number): void {
  if (current?.id !== id) return;
  clearTimeout(timer);
  set(null);
}

export function subscribeToast(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}
export const currentToast = () => current;
