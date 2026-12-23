// 저장한 공지를 화면의 세 구역으로 나눈다. 서버는 저장한 시각이 늦은 순으로만 준다.
import type { SaveCard } from "./api";
import { INTERESTS } from "./interests";
import { leftLabel } from "./notice";

export type SaveGroups = { soon: SaveCard[]; categories: { code: string; rows: SaveCard[] }[]; past: SaveCard[] };
const SOON_DAYS = 3;
const days = (from: string, to: string) => Math.round((Date.parse(to) - Date.parse(from)) / 86_400_000);

/** 오늘 날짜를 기기 시간대의 YYYY-MM-DD로. */
export function localDate(now = new Date()): string {
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, "0")}-${String(now.getDate()).padStart(2, "0")}`;
}

/** today와 applyEnd는 YYYY-MM-DD. */
export function groupSaves(rows: readonly SaveCard[], today: string): SaveGroups {
  const isPast = (r: SaveCard) => r.status !== "CURRENT" || (r.applyEnd !== null && r.applyEnd < today);
  const isSoon = (r: SaveCard) => r.applyEnd !== null && days(today, r.applyEnd) <= SOON_DAYS;
  const live = rows.filter((r) => !isPast(r));
  const rest = live.filter((r) => !isSoon(r));
  // 분류 순서는 interests.ts의 순서, 모르는 분류는 그 뒤에 나온 순서대로
  const codes = [...new Set([...INTERESTS.map((i) => i.code as string), ...rest.map((r) => r.category)])];
  return {
    soon: live.filter(isSoon),
    categories: codes.map((code) => ({ code, rows: rest.filter((r) => r.category === code) })).filter((c) => c.rows.length > 0),
    past: rows.filter(isPast),
  };
}

export function dueLabel(applyEnd: string | null, today: string): string {
  if (applyEnd === null) return leftLabel(applyEnd, today);
  const left = days(today, applyEnd);
  if (left === 0) return "오늘까지";
  if (left === 1) return "내일까지";
  const [, m, d] = applyEnd.split("-").map(Number);
  return `${m}월 ${d}일까지`;
}

export const STATUS_LABEL: Record<Exclude<SaveCard["status"], "CURRENT">, string> = {
  EXPIRED: "마감됐어요", GONE: "원문이 사라졌어요", UNCONFIRMED: "확인이 필요해요",
};
