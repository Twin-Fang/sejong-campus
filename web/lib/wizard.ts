// 시간표 마법사의 조건을 칩 하나씩으로 나눈다. 칩을 누르면 그 조건만 뺀다.
import type { WizardCondition } from "./api";

export const DAYS = ["월", "화", "수", "목", "금"];
export const START: WizardCondition = { freeDays: [], startAfter: null, endBefore: null, blocks: [], minCredits: 12, maxCredits: 18, excludeOnline: false, avoidBackToBack: false, excludeInstructors: [] };
export type ConditionChip = { label: string; without: WizardCondition };

const LUNCH = { day: null, start: "12:00", end: "13:00" };
export const isLunch = (block: WizardCondition["blocks"][number]) => block.day === null && block.start === LUNCH.start && block.end === LUNCH.end;
export const withLunch = (now: WizardCondition): WizardCondition => ({ ...now, blocks: [...now.blocks, LUNCH] });

function blockLabel(block: WizardCondition["blocks"][number]): string {
  if (isLunch(block)) return "점심시간 비우기";
  const day = block.day ? `${block.day}요일` : "매일";
  return block.end === "24:00" ? `${day} ${block.start} 전에 끝` : `${day} ${block.start}~${block.end} 비우기`;
}

export function toChips(now: WizardCondition): ConditionChip[] {
  return [
    ...now.freeDays.map((day) => ({ label: `${day}요일 비우기`, without: { ...now, freeDays: now.freeDays.filter((it) => it !== day) } })),
    ...(now.startAfter ? [{ label: `${now.startAfter} 이후 시작`, without: { ...now, startAfter: null } }] : []),
    ...(now.endBefore ? [{ label: `${now.endBefore} 전에 끝`, without: { ...now, endBefore: null } }] : []),
    ...now.blocks.map((block, i) => ({ label: blockLabel(block), without: { ...now, blocks: now.blocks.filter((_, at) => at !== i) } })),
    ...(now.avoidBackToBack ? [{ label: "연강 줄이기", without: { ...now, avoidBackToBack: false } }] : []),
    ...(now.excludeOnline ? [{ label: "온라인 강의 빼기", without: { ...now, excludeOnline: false } }] : []),
    ...now.excludeInstructors.map((name) => ({ label: `${name} 교수님 빼기`, without: { ...now, excludeInstructors: now.excludeInstructors.filter((it) => it !== name) } })),
  ];
}
