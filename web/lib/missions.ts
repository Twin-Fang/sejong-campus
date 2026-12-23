"use client";

import { useSyncExternalStore } from "react";
import { getMissions, type MissionBoard } from "./api";

// 머리줄, 홈, 크레딧 탭이 같은 미션 현황을 본다
let board: MissionBoard | null = null;
const listeners = new Set<() => void>();

export function setMissionBoard(next: MissionBoard | null): void {
  board = next;
  listeners.forEach((listener) => listener());
}
export const loadMissions = () => getMissions().then(setMissionBoard);
const subscribe = (listener: () => void) => { listeners.add(listener); return () => void listeners.delete(listener); };
export const useMissionBoard = () => useSyncExternalStore(subscribe, () => board, () => null);
