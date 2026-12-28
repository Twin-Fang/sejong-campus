// 공지의 날짜와 판정을 화면 글로 바꾼다. 홈, 공지 상세, 분야 모아 보기, 내 정보가 같이 쓴다.
import type { NoticeDetail, Verdict } from "./api";

const DAY = 86_400_000;
/** 지난 공지의 게시일: 2025년 3월 25일 */
export const pastDateLabel = (date: string) => `${date.slice(0, 4)}년 ${md(date)}`;
/** "12월 28일" */
export const md = (date: string) => { const [, m, d] = date.slice(0, 10).split("-").map(Number); return `${m}월 ${d}일`; };
/** today와 date는 YYYY-MM-DD. */
export const daysLeft = (date: string, today: string) => Math.round((Date.parse(date.slice(0, 10)) - Date.parse(today)) / DAY);

export const STATUS_LABEL: Record<Exclude<NoticeDetail["status"], "CURRENT">, string> = {
  EXPIRED: "마감됐어요", GONE: "원문이 사라졌어요", UNCONFIRMED: "확인이 필요해요",
};
/** 마감까지 남은 날: "5일 남았어요", "오늘까지예요". null은 마감이 없는 것이 아니라 원문에서 읽지 못한 것이라 원문을 보라고 한다. 오늘 마감이어도 시각이 지났으면 서버가 status를 EXPIRED로 주므로, CURRENT가 아니면 그 상태를 적는다. */
export function leftLabel(applyEnd: string | null, today: string, status?: NoticeDetail["status"]): string {
  if (status && status !== "CURRENT") return STATUS_LABEL[status];
  if (applyEnd === null) return "마감일은 원문에 있어요";
  const left = daysLeft(applyEnd, today);
  return left < 0 ? "마감됐어요" : left === 0 ? "오늘까지예요" : `${left}일 남았어요`;
}
/** 신청 기간: "12월 20일 ~ 12월 28일 18:00", 한쪽만 있으면 "12월 20일부터", "12월 28일까지". */
export function periodLabel(start: string | null, end: string | null, endTime: string | null = null): string {
  const last = end ? md(end) + (endTime ? ` ${endTime}` : "") : "";
  return start && end ? `${md(start)} ~ ${last}` : start ? `${md(start)}부터` : end ? `${last}까지` : "";
}
/** 행사 때: "1월 12일 ~ 1월 16일", 하루면 "12월 27일 10:00 ~ 17:00"(끝 시각을 모르면 "12월 27일 10:00"). 시각을 모르면 날짜만 적는다. */
export function eventLabel(e: NonNullable<NoticeDetail["event"]>): string {
  const time = (iso: string) => (e.timeKnown && iso.length > 10 ? iso.slice(11, 16) : ""), at = (iso: string) => `${md(iso)} ${time(iso)}`.trim();
  if (!e.end || e.end === e.start) return at(e.start);
  const last = e.end.slice(0, 10) === e.start.slice(0, 10) ? time(e.end) : at(e.end);
  return last ? `${at(e.start)} ~ ${last}` : at(e.start);
}
/** 오늘 마감하는 공지가 몇 시간 뒤에 닫히는지. 이미 지났거나 시각을 모르면 빈 글이다(없는 긴박감을 만들지 않는다). */
export function closesInLabel(applyEndTime: string | null, now: Date): string {
  if (!applyEndTime) return "";
  const [h, m] = applyEndTime.split(":").map(Number);
  const left = Math.floor((new Date(now).setHours(h, m, 0, 0) - now.getTime()) / 3_600_000);
  return left < 0 ? "" : left === 0 ? "한 시간 안에 닫혀요" : `${left}시간 뒤에 닫혀요`;
}
/** 저장하거나 열어 본 때: "2시간 전에 저장했어요", "어제 열어 봤어요". */
export function agoLabel(at: string, kind: "SAVED" | "VIEWED", now: Date): string {
  const hours = Math.floor((now.getTime() - Date.parse(at)) / 3_600_000), days = Math.floor(hours / 24);
  const when = hours < 1 ? "방금" : hours < 24 ? `${hours}시간 전에` : days === 1 ? "어제" : days === 2 ? "이틀 전에" : days === 3 ? "사흘 전에" : `${days}일 전에`;
  return `${when} ${kind === "SAVED" ? "저장했어요" : "열어 봤어요"}`;
}

export const VERDICT_LABEL: Record<Verdict, string> = { ELIGIBLE: "지원할 수 있어요", CHECK: "확인이 필요해요", NOT_ELIGIBLE: "지원 대상이 아니에요" };
export const RESULT_LABEL = { MATCH: "맞아요", MISMATCH: "달라요", UNKNOWN: "확인 필요" } as const;
/** 내가 값을 넣거나 성적을 받으면 풀리는 조건이면 그 버튼의 글, 아니면 null. */
export const fillLabel = (c: { field: string; result: string | null; basis: string | null }) =>
  c.result !== "UNKNOWN" || c.basis ? null : c.field === "GPA" ? "성적 받기" : c.field === "LANGUAGE" ? "어학 점수 넣기" : null;

/** 공지 상세 맨 위 판정: 굵은 한 줄과 그 아래 설명. tone이 off면 흐리게 그린다. */
export function verdictLine(n: NoticeDetail, signedIn: boolean): { icon: "check" | "no" | "unknown" | "clock" | "person"; title: string; note: string; tone?: "off" } {
  if (n.status !== "CURRENT") return { icon: "clock", title: STATUS_LABEL[n.status], note: "", tone: "off" };
  if (n.applyState === "CLOSED") return { icon: "clock", title: "신청이 끝났어요", note: n.event ? `행사는 ${md(n.event.start)}에 열려요` : "", tone: "off" };
  if (n.analyzed === false) return { icon: "unknown", title: "지원 조건을 아직 확인하지 못했어요", note: "원문에서 확인해 주세요", tone: "off" };
  const all = n.eligibility.flatMap((g) => g.conditions);
  if (all.length === 0) return { icon: "unknown", title: "원문에 지원 조건이 따로 적혀 있지 않아요", note: "", tone: "off" };
  if (!signedIn) return { icon: "person", title: "로그인하면 내가 지원할 수 있는지 알려 드려요", note: "학과, 학년, 재학 상태로 확인해요" };
  if (n.verdict === null) return { icon: "unknown", title: "지금은 지원할 수 있는지 확인하지 못했어요", note: "아래 조건을 원문과 함께 확인해 주세요", tone: "off" };
  const later = n.applyState === "NOT_YET" && n.applyStart ? `${md(n.applyStart)}부터 신청할 수 있어요` : "";
  const join = (note: string) => [note, later].filter(Boolean).join(" · ");
  if (n.verdict === "NOT_ELIGIBLE") return { icon: "no", title: VERDICT_LABEL.NOT_ELIGIBLE, note: join("아래에서 다른 조건을 볼 수 있어요"), tone: "off" };
  if (n.verdict === "ELIGIBLE") {
    const ok = n.eligibility.filter((g) => g.verdict === "ELIGIBLE");
    const note = n.eligibility.length > 1 ? `프로그램 ${n.eligibility.length}개 가운데 ${ok.map((g) => g.program).join(", ")}에 지원할 수 있어요` : all.length === 1 ? "조건 1개가 맞아요" : `조건 ${all.length}개가 모두 맞아요`;
    return { icon: "check", title: VERDICT_LABEL.ELIGIBLE, note: join(note) };
  }
  // 확인이 필요해요: 내가 값을 넣으면 풀리는 조건뿐이면 그렇게 말하고, 아니면 원문에서 볼 조건의 수를 말한다
  const unknown = all.filter((c) => c.result === "UNKNOWN"), fills = unknown.map(fillLabel);
  const note = fills.length > 0 && fills.every((f) => f === fills[0] && f !== null) ? `${fills[0] === "성적 받기" ? "성적을 받으면" : "어학 점수를 넣으면"} 바로 확인해 드려요` : `아래 조건 ${unknown.length}개를 원문에서 확인해 주세요`;
  return { icon: "unknown", title: VERDICT_LABEL.CHECK, note: join(note) };
}
