import type { IconName } from "@/components/Icon";

// 토스트(짧은 알림)와 스낵바(버튼이 딸린 알림). 한 번에 하나만 보이고 새 알림이 앞의 것을 밀어낸다.
export type ToastAction = { label: string; onClick: () => void };
/** 완료, 저장 풀기처럼 되돌린 일, 실패. 바탕색과 아이콘이 달라진다. */
export type ToastKind = "done" | "undone" | "error";
export type ToastItem = { id: number; message: string; kind: ToastKind; action?: ToastAction; move?: ToastMove };
/** 서비스를 드나들 때의 작은 알약. 아이콘이 없으면 본체의 로고다. 들어갈 때는 머리줄에, 돌아올 때는 하단 메뉴 위에 뜬다 */
export type ToastMove = { name: string; icon?: IconName; isReturn: boolean };

const TOAST_MS = 2500;
const LONG_TOAST_MS = 4000; // 까닭과 할 일을 함께 적은 두 문장짜리를 읽을 틈을 준다
const LONG_MESSAGE = 30;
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
export function toast(message: string, kind: ToastKind = "done", action?: ToastAction, move?: ToastMove): void {
  clearTimeout(timer);
  const item = { id: nextId++, message, kind, action, move };
  set(item);
  timer = setTimeout(() => dismissToast(item.id), action ? SNACKBAR_MS : message.length > LONG_MESSAGE ? LONG_TOAST_MS : TOAST_MS);
}

/** 하려던 일이 되지 않았을 때의 알림. */
export const toastError = (message: string) => toast(message, "error");

/** 서비스를 드나들 때의 알림. message는 이름으로 시작한다. */
export const toastMove = (message: string, move: ToastMove) => toast(message, "done", undefined, move);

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
