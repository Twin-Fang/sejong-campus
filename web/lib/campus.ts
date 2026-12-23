// 행사 글자: 홈의 줄과 지도의 이름표가 같이 쓴다.
import type { CampusEvent } from "./api";

const clock = (iso: string) => iso.slice(11, 16); // 2026-12-22T14:00 → 14:00
const hasTime = (iso: string | null): iso is string => iso !== null && iso.length > 10;

/** 줄 앞에 적는 때: "16:00까지", 시각을 모르면 "시간 미정". */
export function eventWhen(e: CampusEvent): string {
  return e.timeKnown && hasTime(e.end) ? `${clock(e.end)}까지` : "시간 미정";
}
/** 지도 이름표에 적는 때: "16시까지", "16시 30분까지". */
function pinWhen(e: CampusEvent): string {
  if (!e.timeKnown || !hasTime(e.end)) return "시간 미정";
  const [h, m] = clock(e.end).split(":").map(Number);
  return m ? `${h}시 ${m}분까지` : `${h}시까지`;
}
/** 다가오는 행사의 때: "12월 24일 15:00", 시각을 모르면 "시간 미정". */
export function eventStart(e: CampusEvent): string {
  if (!e.timeKnown || !hasTime(e.start)) return "시간 미정";
  const [, m, d] = e.start.slice(0, 10).split("-").map(Number);
  return `${m}월 ${d}일 ${clock(e.start)}`;
}
/** 홈의 줄 앞에 적는 때: 큰 글자(시작 시각)와 그 아래 작은 글자(끝나는 때). 시각을 모르면 ["시간 미정", ""]. today는 YYYY-MM-DD. */
export function eventClock(e: CampusEvent, today: string): [big: string, small: string] {
  if (!e.timeKnown || !hasTime(e.start)) return ["시간 미정", ""];
  if (!hasTime(e.end)) return [clock(e.start), ""];
  const days = Math.round((Date.parse(e.end.slice(0, 10)) - Date.parse(today)) / 86_400_000);
  const [, m, d] = e.end.slice(0, 10).split("-").map(Number);
  return [clock(e.start), `${days <= 0 ? "" : days === 1 ? "내일 " : `${m}월 ${d}일 `}${clock(e.end)}까지`];
}
export function postedLabel(postedAt: string): string {
  const [, m, d] = postedAt.split("-").map(Number);
  return `${m}월 ${d}일 게시`;
}
/** 행사가 열리는 건물 이름들. 두 건물이면 둘 다. */
export const eventBuildings = (e: CampusEvent) => [e.building.name, ...e.alsoAt.map((b) => b.name)];

export type LiveMap = Record<string, [title: string, when: string]>;
/** 지도에 크림슨으로 칠할 건물과 이름표. 함께 열리는 건물에는 "여기서도 열림"을 적는다. */
export function liveMap(events: readonly CampusEvent[]): LiveMap {
  const live: LiveMap = {};
  for (const e of events) {
    live[e.building.name] ??= [e.title, pinWhen(e)];
    for (const b of e.alsoAt) live[b.name] ??= [e.title, "여기서도 열림"];
  }
  return live;
}
