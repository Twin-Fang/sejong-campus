// 개발용 고정 응답: 공지 상세, 나에게 맞는 공지, 내 지식, 내 활동.
// 판정(judge)은 서버가 할 일을 흉내 낸 것이다(설계 2의 5.3절). 조건 문장은 지어낸 예시다.
import type { Activity, BuildingRef, HomeData, KnowledgeGroup, Me, NoticeCondition, NoticeDetail, Recommended, Verdict } from "./api";
import { interestLabel } from "./interests";

type Need = { field: "GRADE"; min: number } | { field: "ENROLLMENT"; is: string } | { field: "DEPARTMENT"; any: string[] }
  | { field: "GPA"; min: number } | { field: "LANGUAGE"; test: string; min: number } | { field: "OTHER" };
type Cond = Need & { text: string; evidence: string };
type Row = {
  id: string; title: string; short: string; category: string; organization: string; posted: number;
  /** 오늘부터 며칠 뒤인지. 없으면 null */
  start: number | null; end: number | null; endTime?: string;
  event?: { start: number; end: number; time?: [string, string] }; place?: { text: string; buildings: string[] };
  groups: { program: string | null; conds: Cond[] }[]; submissions: string[]; why?: string;
};
export type Ctx = { day: (offset: number) => string; isSaved: (id: string, fallback: boolean) => boolean; ref: (name: string) => BuildingRef };

const id = (n: number) => `00000000-0000-4000-8000-00000004${String(n).padStart(4, "0")}`;
/** 저장 화면의 1번(국가장학금)과 3번(근로장학생)은 같은 문서다 */
const savedId = (n: number) => `00000000-0000-4000-8000-0000000001${String(n).padStart(2, "0")}`;
const grade = (min: number, evidence: string): Cond => ({ field: "GRADE", min, text: `${min}학년 이상`, evidence });
const enrolled = (evidence: string): Cond => ({ field: "ENROLLMENT", is: "재학", text: "재학생", evidence });
const E = "3학년 이상 재학생으로서 직전 학기 평점 3.0 이상인 자", T = "본교 재학생으로서 TOPCIT 정기평가에 처음 응시하는 자", W = "3학년 이상 재학생", K = "대한민국 국적의 재학생", ONLY = "본교 재학생";
const X = "직전 학기까지 평점 평균 3.0 이상인 재학생", D = "심화반: 건축공학과 3학년 이상 재학생";

const ROWS: Row[] = [
  { id: id(1), title: "2027학년도 1학기 교내 성적우수 장학금 신청 안내", short: "성적우수 장학금", category: "SCHOLARSHIP", organization: "학생지원처", posted: 6, start: -1, end: 5,
    groups: [{ program: null, conds: [grade(3, E), enrolled(E), { field: "GPA", min: 3.0, text: "직전 학기 평점 3.0 이상", evidence: E }] }], submissions: ["장학금 신청서", "직전 학기 성적증명서"] },
  { id: id(2), title: "2027 겨울 SW 캠프(입문반·심화반) 참가자 모집", short: "겨울 SW 캠프", category: "CONTEST", organization: "SW중심대학사업단", posted: 3, start: -1, end: 12,
    event: { start: 20, end: 24 }, place: { text: "광개토관 지하 1층 컨벤션홀, 대양AI센터 3층 실습실", buildings: ["광개토관", "대양AI센터"] },
    groups: [{ program: "입문반", conds: [enrolled("입문반: 본교 재학생")] },
      { program: "심화반", conds: [enrolled(D), { field: "DEPARTMENT", any: ["건축공학과"], text: "건축공학과", evidence: D }, grade(3, D)] }], submissions: ["참가 신청서"] },
  { id: id(3), title: "동계 TOPCIT 응시료 지원 신청", short: "TOPCIT 응시료 지원", category: "EDUCATION", organization: "SW중심대학사업단", posted: 5, start: -5, end: 3,
    groups: [{ program: null, conds: [enrolled(T), { field: "OTHER", text: "TOPCIT 정기평가 첫 응시", evidence: T }] }], submissions: ["응시료 지원 신청서"] },
  { id: id(4), title: "2027학년도 2학기 교환학생 선발 안내", short: "교환학생 선발", category: "EXCHANGE", organization: "국제교류처", posted: 2, start: -6, end: 17, why: "새로 올라왔어요",
    groups: [{ program: null, conds: [
      { field: "LANGUAGE", test: "토익", min: 800, text: "토익 800점 이상", evidence: "공인 어학 성적: 토익 800점 이상 또는 이에 준하는 성적" },
      { field: "GPA", min: 3.0, text: "직전 학기까지 평점 3.0 이상", evidence: X }, enrolled(X),
      { field: "OTHER", text: "면접 심사", evidence: "서류 심사 통과자에 한해 면접 심사를 실시한다" }] }], submissions: ["지원서", "성적증명서", "어학 성적표"] },
  { id: id(5), title: "동계 현장실습 2차 참여 학생 모집", short: "현장실습 2차", category: "INTERNSHIP", organization: "취업지원처", posted: 1, start: -1, end: null, why: "3학년 이상 대상",
    groups: [{ program: null, conds: [grade(3, W), enrolled(W)] }], submissions: ["현장실습 신청서", "이력서"] },
  { id: savedId(1), title: "2027-1학기 국가장학금 2차 신청 안내", short: "국가장학금 2차", category: "SCHOLARSHIP", organization: "학생지원처", posted: 20, start: -20, end: 0, endTime: "18:00",
    groups: [{ program: null, conds: [enrolled(K), { field: "OTHER", text: "대한민국 국적", evidence: K }] }], submissions: ["한국장학재단 누리집에서 신청"] },
  { id: id(7), title: "동계 현장실습 참여 학생 모집", short: "동계 현장실습", category: "INTERNSHIP", organization: "취업지원처", posted: 13, start: -13, end: 0,
    groups: [{ program: null, conds: [grade(3, W), enrolled(W)] }], submissions: ["현장실습 신청서", "이력서"] },
  { id: savedId(3), title: "교내 근로장학생 모집", short: "근로장학생 모집", category: "SCHOLARSHIP", organization: "학생지원처", posted: 9, start: -9, end: 16,
    groups: [{ program: null, conds: [enrolled(ONLY)] }], submissions: ["근로장학 신청서", "시간표"] },
  { id: id(9), title: "캡스톤디자인 경진대회 참가팀 모집", short: "캡스톤 경진대회", category: "CONTEST", organization: "공학교육혁신센터", posted: 7, start: -7, end: null,
    groups: [{ program: null, conds: [enrolled(ONLY)] }], submissions: ["참가 신청서", "작품 요약서"] },
  { id: id(10), title: "동계 토익 집중 특강 수강생 모집", short: "토익 특강", category: "EDUCATION", organization: "국제교육원", posted: 11, start: -11, end: 2,
    groups: [{ program: null, conds: [enrolled(ONLY)] }], submissions: ["수강 신청서"] },
  { id: id(11), title: "2026 세종 SW·AI 해커톤 참가자 모집", short: "SW·AI 해커톤", category: "CONTEST", organization: "SW중심대학사업단", posted: 20, start: -20, end: -2,
    event: { start: 6, end: 7, time: ["10:00", "16:00"] }, place: { text: "대양AI센터 지하 1층 다목적홀", buildings: ["대양AI센터"] },
    groups: [{ program: null, conds: [enrolled("본교 재학생이면 누구나 참가할 수 있다")] }], submissions: ["참가 신청서"] },
  // 지원 조건이 적혀 있지 않은 공지
  { id: id(12), title: "학생식당 겨울방학 운영 안내", short: "학생식당 운영", category: "GENERAL", organization: "총무처", posted: 4, start: null, end: null, groups: [], submissions: [] },
];
export const CLOSING_TODAY = [savedId(1), id(7)];
const RECOMMENDED = [id(1), id(2), id(3), id(4), id(5)];
/** 내 지식: [공지, 저장인지, 몇 시간 전] */
const KNOWLEDGE: [code: string, notices: [id: string, saved: boolean, hoursAgo: number][]][] = [
  ["SCHOLARSHIP", [[savedId(1), true, 2], [id(1), false, 5], [savedId(3), true, 30]]],
  ["CONTEST", [[id(11), false, 5], [id(9), true, 50]]],
  ["EDUCATION", [[id(10), false, 26], [id(3), false, 50]]],
  ["INTERNSHIP", [[id(7), false, 72]]],
];
const SAVED_AT_START = new Set(KNOWLEDGE.flatMap(([, list]) => list.filter((x) => x[1]).map((x) => x[0])));

/** 조건 하나를 학생 값과 견준다. 학생 값이 비었으면 모름이다. */
export function judge(c: Need, me: Me): Pick<NoticeCondition, "result" | "basis"> {
  const hit = (ok: boolean, basis: string | null = null) => ({ result: ok ? "MATCH" as const : "MISMATCH" as const, basis });
  switch (c.field) {
    case "GRADE": return hit(Number(me.grade) >= c.min);
    case "ENROLLMENT": return hit(me.enrollmentStatus === c.is);
    case "DEPARTMENT": {
      const second = me.secondMajor, kind = second?.kind === "MINOR" ? "부전공" : "복수전공";
      if (c.any.includes(me.major)) return hit(true);
      if (second && c.any.includes(second.department)) return hit(true, `${kind} ${second.department} 기준`);
      return hit(false, second ? `주전공 ${me.major}, ${kind} ${second.department} 기준` : `주전공 ${me.major} 기준`);
    }
    case "GPA": return me.gpa === null ? { result: "UNKNOWN", basis: null } : hit(me.gpa >= c.min, `내가 적은 평점 ${me.gpa} 기준`);
    case "LANGUAGE": return me.language?.test !== c.test ? { result: "UNKNOWN", basis: null } : hit(me.language.score >= c.min, `내가 적은 ${c.test} ${me.language.score} 기준`);
    default: return { result: "UNKNOWN", basis: null };
  }
}
/** 어긋난 것이 하나라도 있으면 대상이 아니고, 모르는 것이 있으면 확인이 필요하고, 모두 맞아야 지원할 수 있다. */
export function verdictOf(results: (NoticeCondition["result"])[]): Verdict | null {
  if (results.length === 0 || results.includes(null)) return null;
  return results.includes("MISMATCH") ? "NOT_ELIGIBLE" : results.includes("UNKNOWN") ? "CHECK" : "ELIGIBLE";
}
const RANK: Verdict[] = ["NOT_ELIGIBLE", "CHECK", "ELIGIBLE"];

function detail(row: Row, me: Me | null, ctx: Ctx): NoticeDetail {
  const today = ctx.day(0), closed = row.end !== null && row.end < 0;
  const eligibility = row.groups.map((g) => {
    const conditions = g.conds.map((c): NoticeCondition => ({ field: c.field, text: c.text, evidence: c.evidence, ...(me && !closed ? judge(c, me) : { result: null, basis: null }) }));
    return { program: g.program, verdict: verdictOf(conditions.map((c) => c.result)), conditions };
  });
  // 프로그램이 여럿이면 가장 좋은 결과가 공지의 판정이다
  const verdicts = eligibility.map((g) => g.verdict).filter((v): v is Verdict => v !== null);
  return {
    id: row.id, title: row.title, url: `https://example.com/notice/${row.id.slice(-4)}`, category: row.category, organization: row.organization, status: "CURRENT",
    postedAt: ctx.day(-row.posted), applyStart: row.start === null ? null : ctx.day(row.start), applyEnd: row.end === null ? null : ctx.day(row.end), applyEndTime: row.endTime ?? null,
    applyState: closed ? "CLOSED" : row.start !== null && ctx.day(row.start) > today ? "NOT_YET" : "OPEN",
    saved: me ? ctx.isSaved(row.id, SAVED_AT_START.has(row.id)) : false,
    verdict: verdicts.length ? verdicts.reduce((a, b) => (RANK.indexOf(b) > RANK.indexOf(a) ? b : a)) : null,
    event: row.event ? { start: ctx.day(row.event.start) + (row.event.time ? `T${row.event.time[0]}` : ""), end: ctx.day(row.event.end) + (row.event.time ? `T${row.event.time[1]}` : ""), timeKnown: !!row.event.time } : null,
    place: row.place ? { text: row.place.text, buildings: row.place.buildings.map(ctx.ref) } : null,
    eligibility, submissions: row.submissions, pastPosts: [],
  };
}
const card = (n: NoticeDetail) => ({ id: n.id, title: n.title, url: n.url, category: n.category, organization: n.organization, status: n.status, postedAt: n.postedAt, applyEnd: n.applyEnd });

export function noticeDetail(noticeId: string, me: Me | null, ctx: Ctx): NoticeDetail | null {
  const row = ROWS.find((r) => r.id === noticeId);
  return row ? detail(row, me, ctx) : null;
}
export function closingToday(me: Me | null, ctx: Ctx): HomeData["closingToday"] {
  const mine = new Set(me?.interests.map((i) => i.code));
  return CLOSING_TODAY.map((x) => detail(ROWS.find((r) => r.id === x)!, me, ctx)).map((n) => ({ ...card(n), saved: n.saved, mine: me !== null && (mine.has(n.category) || n.category === "INTERNSHIP"), applyEndTime: n.applyEndTime }));
}
export function recommended(me: Me, ctx: Ctx): Recommended[] {
  const mine = new Set(me.interests.map((i) => i.code));
  return RECOMMENDED.map((x) => ROWS.find((r) => r.id === x)!).flatMap((row) => {
    const n = detail(row, me, ctx);
    if (n.verdict === null || n.verdict === "NOT_ELIGIBLE") return []; // 지원 대상이 아닌 공지는 추천에 올리지 않는다
    const best = n.eligibility.find((g) => g.verdict === n.verdict)!;
    return [{ ...card(n), saved: n.saved, verdict: n.verdict, why: mine.has(row.category) ? `내 관심: ${interestLabel(row.category)}` : row.why ?? "새로 올라왔어요", preview: best.conditions.slice(0, 3).map((c) => ({ text: c.text, result: c.result })) }];
  });
}
export function knowledge(me: Me, ctx: Ctx, fresh: boolean): KnowledgeGroup[] {
  const chosen = new Set(me.interests.map((i) => i.code));
  // 방금 가입한 학생은 고른 분야만 있고 붙은 공지가 없다
  if (fresh) return me.interests.map((i) => ({ code: i.code, label: i.label, chosen: true, notices: [] }));
  return KNOWLEDGE.map(([code, list]) => ({
    code, label: interestLabel(code), chosen: chosen.has(code),
    notices: list.map(([x, saved, hoursAgo]) => { const row = ROWS.find((r) => r.id === x)!; return { id: x, title: row.title, short: row.short, kind: ctx.isSaved(x, saved) ? "SAVED" as const : "VIEWED" as const, at: new Date(Date.now() - hoursAgo * 3_600_000).toISOString(), applyEnd: row.end === null ? null : ctx.day(row.end), status: "CURRENT" as const }; }),
  }));
}
/** 그 값을 넣으면 판정이 더 나오는 공지의 수: 그 값을 묻는 조건이 있는 공지를 센다 */
export function unlocks(): HomeData["unlocks"] {
  const has = (field: Need["field"]) => ROWS.filter((r) => r.groups.some((g) => g.conds.some((c) => c.field === field))).length;
  return { gpa: has("GPA"), language: has("LANGUAGE"), secondMajor: has("DEPARTMENT") };
}
export function activity(me: Me, ctx: Ctx, fresh: boolean): Activity {
  const groups = knowledge(me, ctx, fresh), all = groups.flatMap((g) => g.notices);
  return {
    eligibleNow: recommended(me, ctx).filter((r) => r.verdict === "ELIGIBLE").length,
    saved: all.filter((n) => n.kind === "SAVED").length,
    unlocks: unlocks(),
    closingThisWeek: all.filter((n) => n.kind === "SAVED" && n.applyEnd !== null && n.applyEnd >= ctx.day(0) && n.applyEnd <= ctx.day(6)).length,
    byCategory: groups.map((g) => ({ ...g, saved: g.notices.filter((n) => n.kind === "SAVED").length, viewed: g.notices.filter((n) => n.kind === "VIEWED").length })),
  };
}
