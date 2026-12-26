import { changeClubSave, getNotificationSettings, type ClubApplicationStatus, type ClubApplyType, type ClubDivision, type ClubEvent, type ClubGrade, type ClubKind, type ClubMemberAdded, type ClubPoll, type ClubRecruit, type ClubSummary, type ClubTask, type RecruitDecision, type RecruitQuestionKind } from "./api";
import { dayText } from "./meet";
import { leftLabel, md } from "./notice";
import { clock, seoulDate, seoulTime } from "./when";

export const DIVISIONS: { value: ClubDivision; label: string }[] = [
  { value: "PERFORMANCE", label: "공연" }, { value: "CULTURE", label: "문화" }, { value: "VOLUNTEER", label: "봉사" },
  { value: "RELIGION", label: "종교" }, { value: "SPORTS", label: "체육" }, { value: "ACADEMIC", label: "학술" },
];
export const KINDS: { value: ClubKind; label: string }[] = [
  { value: "CENTRAL", label: "중앙동아리" }, { value: "CERTIFIED", label: "정인준" }, { value: "PROVISIONAL", label: "가인준" }, { value: "SMALL_GROUP", label: "소모임" },
];
export const divisionLabel = (division: ClubDivision) => DIVISIONS.find((it) => it.value === division)!.label;
export const kindLabel = (kind: ClubKind) => KINDS.find((it) => it.value === kind)!.label;
export const APPLICATION_LABELS: Record<ClubApplicationStatus, string> = { PENDING: "확인하고 있어요", APPROVED: "승인했어요", REJECTED: "돌려보냈어요" };

export const GRADE_LABELS: Record<ClubGrade, string> = { PRESIDENT: "회장", VICE_PRESIDENT: "부회장", STAFF: "운영진" };
export const APPLY_TYPES: { value: ClubApplyType; label: string; about: string }[] = [
  { value: "IN_APP", label: "세종캠퍼스로 받기", about: "질문을 만들고 지원서와 결과를 여기에서 관리해요" }, { value: "LINK", label: "바깥 링크로 받기", about: "구글 폼 같은 주소로 보내요" }, { value: "TEXT", label: "글에 적은 방법으로 받기", about: "찾아올 곳이나 연락할 채널을 적어요" },
];
export const QUESTION_KINDS: { value: RecruitQuestionKind; label: string }[] = [
  { value: "SHORT_TEXT", label: "짧은 글" }, { value: "LONG_TEXT", label: "긴 글" }, { value: "SINGLE_CHOICE", label: "하나 고르기" }, { value: "MULTIPLE_CHOICE", label: "여러 개 고르기" },
];
export const isChoice = (kind: RecruitQuestionKind) => kind === "SINGLE_CHOICE" || kind === "MULTIPLE_CHOICE";
export const DECISION_LABELS: Record<RecruitDecision, string> = { ACCEPTED: "합격", REJECTED: "불합격" };
/** 지원한 학생에게 보이는 결과 */
export const resultLabel = (result: RecruitDecision | null) => (result ? { ACCEPTED: "합격했어요", REJECTED: "아쉽지만 함께하지 못해요" }[result] : "확인하고 있어요");

const dayClock = (iso: string) => `${dayText(seoulDate(iso))} ${clock(iso)}`;
/** "1월 4일 (월) 18:30 ~ 20:00" */
export const eventTime = ({ startsAt, endsAt }: Pick<ClubEvent, "startsAt" | "endsAt">) =>
  `${dayClock(startsAt)}${endsAt ? ` ~ ${seoulDate(endsAt) === seoulDate(startsAt) ? clock(endsAt) : dayClock(endsAt)}` : ""}`;
/** 목록에서 행사의 지금 상태. todo면 내가 답할 일이 남았다 */
export function eventState(event: ClubEvent): { label: string; todo?: boolean } {
  if (event.canceled) return { label: "취소한 행사예요" };
  if (event.status === "PENDING") return { label: "함께할지 알려 주세요", todo: true };
  if (event.answerOpen && event.myAttending === null) return { label: "참석하는지 알려 주세요", todo: true };
  return { label: event.myAttending === null ? "" : event.myAttending ? "참석해요" : "참석하지 않아요" };
}
export const pollEnd = ({ closed, closesAt }: Pick<ClubPoll, "closed" | "closesAt">) => (closed ? "마감됐어요" : closesAt ? `${dayClock(closesAt)}까지` : "마감이 따로 없어요");
export const pollWaits = (poll: ClubPoll) => !poll.closed && !poll.options.some((it) => it.mine);
/** 할 일 한 줄의 글과 주소 */
export function taskRow(clubId: string, { type, id, title }: ClubTask): { title: string; about: string; href: string } {
  const base = `/clubs/${clubId}`;
  if (type === "ROSTER_CONFIRM") return { title: "내 명부 정보", about: "맞는지 확인해 주세요", href: `${base}/roster/me` };
  if (type === "POLL_ANSWER") return { title: title!, about: "투표에 답해 주세요", href: `${base}/polls/${id}` };
  return { title: title!, about: type === "EVENT_INVITATION" ? "함께 여는 행사에 초대받았어요" : "참석하는지 알려 주세요", href: `${base}/events/${id}` };
}
/** 날짜와 시간 입력칸의 값을 서버에 보낼 시각으로 바꾼다. 고치지 않았으면 저장된 시각 그대로 보낸다 */
export const fromInput = (value: string, old?: string | null) => (!value ? null : old && value === seoulTime(old) ? old : new Date(`${value}:00+09:00`).toISOString());

/** 붙여 넣은 글에서 학번을 나눈다. 줄, 쉼표, 띄어쓰기로 나눈 것을 모두 받는다 */
export const studentIdsOf = (text: string) => [...new Set(text.split(/[\s,;]+/).filter(Boolean))];
/** 부원을 넣은 결과. 줄마다 하나씩 보인다 */
export const addedLines = ({ added, already, unknown }: ClubMemberAdded) => [
  added.length ? `${added.length}명을 부원으로 넣었어요.` : "", already.length ? `이미 부원이에요: ${already.join(", ")}` : "",
  unknown.length ? `세종캠퍼스에 가입하면 넣을 수 있어요: ${unknown.join(", ")}` : "",
].filter(Boolean);

export const seoulToday = () => new Intl.DateTimeFormat("sv-SE", { timeZone: "Asia/Seoul" }).format(new Date());

export function recruitLabel({ status, startsOn, endsOn }: ClubRecruit, today: string): string {
  if (status === "UPCOMING") return `${md(startsOn)}부터 모집해요`;
  if (status === "CLOSED") return "마감됐어요";
  return endsOn ? leftLabel(endsOn, today) : "언제든 지원할 수 있어요";
}

const byDate = (pick: (club: ClubSummary) => string) => (a: ClubSummary, b: ClubSummary) => pick(a).localeCompare(pick(b));

/** 모집에 따라 나눈다: 마감이 있는 모집(가까운 순), 언제든 지원, 곧 시작(가까운 순), 나머지 */
export function byRecruit(clubs: ClubSummary[]) {
  const open = clubs.filter((it) => it.recruit?.status === "OPEN");
  return {
    dated: open.filter((it) => it.recruit!.endsOn).sort(byDate((it) => it.recruit!.endsOn!)),
    anytime: open.filter((it) => !it.recruit!.endsOn),
    upcoming: clubs.filter((it) => it.recruit?.status === "UPCOMING").sort(byDate((it) => it.recruit!.startsOn)),
    others: clubs.filter((it) => it.recruit?.status !== "OPEN" && it.recruit?.status !== "UPCOMING"),
  };
}

const RECRUIT_ALERTS = ["CLUB_RECRUIT_START", "CLUB_RECRUIT_3_DAYS", "CLUB_RECRUIT_TODAY"];
async function hasRecruitAlerts(): Promise<boolean> {
  const { enabled, domains } = await getNotificationSettings(), club = domains.find((it) => it.code === "CLUB");
  return enabled && !!club?.enabled && RECRUIT_ALERTS.every((code) => club.kinds.some((it) => it.code === code && it.enabled));
}
/** 동아리를 저장하거나 푼다. 저장했고 모집 알림이 켜져 있으면 알려 준다는 글을 돌려준다. 설정을 읽지 못하면 약속하지 않는다. */
export async function saveClub(id: string, saved: boolean): Promise<string | undefined> {
  const [alerts] = await Promise.all([saved && hasRecruitAlerts().catch(() => false), changeClubSave(id, saved)]);
  return alerts ? "저장했어요. 모집 시작과 마감을 알려 드려요" : undefined;
}
