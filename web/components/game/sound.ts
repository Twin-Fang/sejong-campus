import { useSyncExternalStore } from "react";

// 소리는 화면을 새로 열 때마다 꺼진 채로 시작한다
let on = false, context: AudioContext | undefined;
const watchers = new Set<() => void>();
const watch = (watcher: () => void) => { watchers.add(watcher); return () => void watchers.delete(watcher); };
export const useSound = () => useSyncExternalStore(watch, () => on, () => false);
export function setSound(next: boolean) {
  on = next;
  if (on) context ??= new AudioContext();
  watchers.forEach((watcher) => watcher());
}
/** 짧은 소리 하나. 소리를 껐으면 아무것도 하지 않는다 */
export function beep(frequency: number, seconds: number) {
  if (!on || !context) return;
  const tone = context.createOscillator(), volume = context.createGain(), at = context.currentTime;
  tone.frequency.value = frequency;
  volume.gain.setValueAtTime(0.05, at);
  volume.gain.exponentialRampToValueAtTime(0.0001, at + seconds);
  tone.connect(volume).connect(context.destination);
  tone.start();
  tone.stop(at + seconds);
}
