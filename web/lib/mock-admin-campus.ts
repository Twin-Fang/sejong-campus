// 지도 행사 관리 API의 고정 응답. 새로 고치면 처음으로 돌아간다.
import type { AdminCampusEvent, CampusEventUpdate } from "./api";
import { fail, getAdminMe, wait } from "./mock-admin";

const Q = "https://www.sejong.ac.kr";
const row = (id: string, title: string, buildings: string[], start: string, end: string | null): AdminCampusEvent => ({
  notice: { id, title, url: Q, category: "GENERAL", organization: "세종대학교", status: "CURRENT", postedAt: "2026-12-22", applyEnd: null },
  buildings, start, end, timeKnown: start.length > 10, hidden: false, updatedAt: null, updatedBy: null,
});
let events = [
  row("e1", "[입학처] 2027학년도 편입학모집 필답고사일 교내 출입관련 협조요청", ["광개토관", "집현관", "군자관"], "2027-01-02T07:00", null),
  row("e2", "[글쓰기센터] 2026학년도 융합글쓰기교육 동계캠프 공고", ["군자관"], "2027-01-04T14:00", "2027-01-08T16:00"),
  row("e3", "교내 전시 안내", [], "2027-01-10", null),
];

export async function getAdminCampusEvents(): Promise<AdminCampusEvent[]> {
  await getAdminMe();
  return wait(events);
}
export async function putAdminCampusEvent(noticeId: string, body: CampusEventUpdate): Promise<AdminCampusEvent> {
  const { username } = await getAdminMe();
  const found = events.find((e) => e.notice.id === noticeId);
  if (!found) return fail(404, "RESOURCE_NOT_FOUND", "요청한 대상을 찾을 수 없습니다");
  const next = { ...found, ...body, updatedAt: new Date().toISOString(), updatedBy: username };
  events = events.map((e) => (e === found ? next : e));
  return wait(next);
}
