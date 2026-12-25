import { changeClubSave, getNotificationSettings, type ClubApplicationStatus, type ClubDivision, type ClubKind, type ClubMemberAdded, type ClubRecruit, type ClubSummary } from "./api";
import { leftLabel, md } from "./notice";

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
