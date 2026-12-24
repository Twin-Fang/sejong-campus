// 홈의 학사일정: 서버가 학교에서 받은 일정을 달별로 고른다. 받지 못하면 수집기가 쓴 public/calendar.json을 읽는다.
import { getCampusSchedules, type SaveCard } from "./api";

/** from·to는 YYYY-MM-DD. saved가 있으면 저장한 공지의 마감이다. */
export type ScheduleRow = { title: string; from: string; to: string; saved?: SaveCard };

const DATE = /^\d{4}-\d{2}-\d{2}$/;

const valid = (rows: unknown): ScheduleRow[] =>
  Array.isArray(rows) ? rows.filter((x) => typeof x?.title === "string" && DATE.test(x.from) && DATE.test(x.to)) : [];

/** 서버도 파일도 쓸 수 없으면 빈 목록이다. */
async function getEvents(): Promise<ScheduleRow[]> {
  const events = await getCampusSchedules().then(valid, (e) => { console.error("학사일정을 받지 못해 파일을 읽음", e); return []; });
  if (events.length) return events;
  try {
    const r = await fetch("/calendar.json", { cache: "no-cache" });
    if (!r.ok) return [];
    return valid((await r.json()).rows);
  } catch (e) {
    console.error("학사일정을 읽지 못함", e);
    return [];
  }
}

/** 학사일정에, 로그인했으면 저장한 공지의 마감을 더한다. 일정을 받지 못하면 비어 있다(저장한 마감만 보이지 않는다). */
export async function getSchedule(saved: Promise<SaveCard[]>): Promise<ScheduleRow[]> {
  const [events, saves] = await Promise.all([getEvents(), saved.catch(() => [] as SaveCard[])]);
  const mine = saves.flatMap((c) => (c.status === "CURRENT" && c.applyEnd ? [{ title: c.title, from: c.applyEnd, to: c.applyEnd, saved: c }] : []));
  return events.length ? [...events, ...mine] : [];
}

/** 첫 일정의 달부터 마지막 일정이 끝나는 달까지, 빈 달도 넣어 YYYY-MM으로. */
export function monthsOf(rows: readonly ScheduleRow[]): string[] {
  if (!rows.length) return [];
  const first = rows.map((r) => r.from).sort()[0].slice(0, 7), last = rows.map((r) => r.to).sort().at(-1)!.slice(0, 7);
  const out: string[] = [];
  for (let [y, m] = first.split("-").map(Number); out.at(-1) !== last; m === 12 ? (y++, (m = 1)) : m++) {
    out.push(`${y}-${String(m).padStart(2, "0")}`);
  }
  return out;
}

/** 그 달에 하루라도 걸친 일정을 시작이 이른 순서로. */
export const monthRows = (rows: readonly ScheduleRow[], month: string) =>
  rows.filter((r) => r.from.slice(0, 7) <= month && r.to.slice(0, 7) >= month).sort((a, b) => a.from.localeCompare(b.from));
