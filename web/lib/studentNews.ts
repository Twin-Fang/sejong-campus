import type { MyStudentNews, StudentNews, StudentNewsContent, StudentNewsHost, StudentNewsKind, StudentNewsReportReason } from "./api";
import { md } from "./notice";
import { clock, daysFromToday, seoulTime, whenLabel } from "./when";

/** 목록은 공지 화면을 나눈 한쪽이라 주소가 같고 ?tab만 다르다 */
export const NEWS_LIST = "/notices?tab=student";
export const NEWS = "/student-news", MY_NEWS = `${NEWS}/mine`;
export const MAX_POSTERS = 5;

export const KINDS: { value: StudentNewsKind; label: string }[] = [
  { value: "PERFORMANCE", label: "공연" }, { value: "EXHIBITION", label: "전시" }, { value: "CONTEST", label: "대회" }, { value: "GATHERING", label: "행사와 모임" }, { value: "ETC", label: "모집과 그 밖" },
];
export const kindLabel = (kind: StudentNewsKind) => KINDS.find((it) => it.value === kind)!.label;
export const REASONS: { value: StudentNewsReportReason; label: string }[] = [
  { value: "AD", label: "광고 같아요" }, { value: "FALSE_INFO", label: "내용이 사실과 달라요" }, { value: "COPYRIGHT", label: "다른 사람의 사진이나 그림이에요" }, { value: "UNPLEASANT", label: "보기 불편한 내용이 있어요" },
];

/** "별빛천문회", "총학생회", "22학번 컴퓨터공학과 홍길동" */
export function hostName({ club, group, member }: StudentNewsHost): string {
  if (club || group) return (club ?? group)!.name;
  return member ? [member.admissionYear && `${member.admissionYear}학번`, member.major, member.name].filter(Boolean).join(" ") : "세종캠퍼스";
}
export const hostRole = ({ club, group, member }: StudentNewsHost) => (club ? "동아리" : group ? group.kind : member ? "학생" : "서비스");

type Period = Pick<StudentNewsContent, "startsAt" | "endsAt">;
export const hasStarted = ({ startsAt }: Period, now = Date.now()) => Date.parse(startsAt) <= now;
export const hasEnded = ({ endsAt }: Period, now = Date.now()) => Date.parse(endsAt) <= now;

const dated = (iso: string) => `${md(seoulTime(iso))} (${new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", weekday: "short" }).format(new Date(iso))}) ${clock(iso)}`;
/** "12월 30일 (수) 19:00 ~ 21:00", 날이 다르면 끝에도 날짜를 적는다 */
export const periodText = ({ startsAt, endsAt }: Period) => `${dated(startsAt)} ~ ${seoulTime(startsAt).slice(0, 10) === seoulTime(endsAt).slice(0, 10) ? clock(endsAt) : dated(endsAt)}`;
/** 목록에서 제목 위에 보인다: "12월 31일까지", "오늘 21:00까지", "내일 19:00" */
export function shortText(it: Period): string {
  if (hasEnded(it)) return "끝났어요";
  if (!hasStarted(it)) return whenLabel(it.startsAt);
  return daysFromToday(it.endsAt) ? `${md(seoulTime(it.endsAt))}까지` : `오늘 ${clock(it.endsAt)}까지`;
}
/** 하나를 볼 때 때 아래에 보인다. 끝났으면 빈 글이다 */
export function leftText(it: Period): string {
  if (hasEnded(it)) return "";
  const started = hasStarted(it), days = daysFromToday(started ? it.endsAt : it.startsAt);
  return started ? (days ? `${days}일 뒤에 끝나요` : "오늘 끝나요") : days ? `${days}일 뒤에 해요` : "오늘 해요";
}
export const lastDay = ({ endsAt }: Period) => md(seoulTime(endsAt));

type State = { label: string; tone: "good" | "hot" | "plain"; about: string };
/** 내가 올린 소식의 상태와 그 설명 */
export function stateOf({ news, status, reason, edit }: MyStudentNews): State {
  if (status === "PENDING") return { label: "확인하고 있어요", tone: "plain", about: "확인하고 나면 알려 드려요. 그동안 다른 학생에게는 보이지 않아요." };
  if (status === "REJECTED") return { label: "돌려보냈어요", tone: "hot", about: reason ?? "" };
  if (status === "HIDDEN") return { label: "내려갔어요", tone: reason ? "hot" : "plain", about: reason ?? "올린 사람이 내린 소식이에요." };
  if (news.ended) return { label: "끝났어요", tone: "plain", about: `${lastDay(news)}에 목록에서 내려갔어요.` };
  if (!edit) return { label: "올라갔어요", tone: "good", about: `${lastDay(news)}까지 목록에 보여요.` };
  return edit.reason ? { label: "올라갔어요", tone: "good", about: `고친 내용은 돌려보냈어요. ${edit.reason} 고치기 전 소식은 그대로 보여요.` }
    : { label: "올라갔어요", tone: "good", about: "고친 내용을 확인하고 있어요. 그동안 고치기 전 소식이 보여요." };
}

/** 지금 하는 것과 곧 하는 것. 서버가 준 순서를 지킨다 */
export const splitNews = (list: StudentNews[]) => ({ now: list.filter((it) => hasStarted(it) && !hasEnded(it)), soon: list.filter((it) => !hasStarted(it)) });
