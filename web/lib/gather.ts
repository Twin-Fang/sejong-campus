import type { IconName } from "@/components/Icon";
import type { Gathering, GatherType } from "./api";
import { seatsLabel, won } from "./market";
import { clock, dayLabel, isToday, whenLabel } from "./when";

export const GATHER = "/community/gather";
/** 같이 하기 게시판. 서버의 마이그레이션이 만든 번호다 */
export const GATHER_BOARD_ID = "5e1f0a3c-7b24-4c1d-9a60-987000000001";
/** 공모전 화면에서 여는 글 올리기. 제목과 마감을 채워 둔다 */
export const contestHref = (title: string, applyEnd: string | null) => `${GATHER}/write?${new URLSearchParams({ type: "CONTEST", title: `${title.slice(0, 80)} 같이 나가요`, ...(applyEnd && { until: applyEnd }) })}`;
/** meeting이면 만나는 시각이 있어 그 시각이 지나면 끝난다. 아니면 deadline은 모집을 마치는 때다. first는 글이 없을 때의 말이다 */
type Kind = { value: GatherType; label: string; icon: IconName; desc: string; meeting?: boolean; roles?: boolean; first: string };
export const KINDS: Kind[] = [
  { value: "MEAL", label: "같이 먹기", icon: "meal", desc: "같이 밥 먹을 사람을 구해요", meeting: true, first: "같이 먹을 자리를 열어 보세요" },
  { value: "TAXI", label: "택시 같이 타기", icon: "taxi", desc: "같은 곳으로 갈 사람과 요금을 나눠요", meeting: true, first: "첫 택시를 불러 보세요" },
  { value: "PROJECT", label: "프로젝트", icon: "stack", desc: "함께 만들 팀원을 찾아요", roles: true, first: "첫 프로젝트를 열어 보세요" },
  { value: "CONTEST", label: "공모전", icon: "trophy", desc: "같이 나갈 팀원을 찾아요", roles: true, first: "같이 나갈 사람을 찾아보세요" },
  { value: "STUDY", label: "스터디", icon: "book", desc: "같이 공부할 사람을 모아요", first: "첫 스터디를 열어 보세요" },
  { value: "COURSE", label: "강의 팀플", icon: "cap", desc: "같은 과목 학생과 팀을 짜요", first: "팀플을 같이할 사람을 찾아보세요" },
  { value: "HOBBY", label: "운동과 취미", icon: "ball", desc: "같이 운동하고 놀 사람을 구해요", meeting: true, first: "같이 놀 사람을 찾아보세요" },
  { value: "ETC", label: "기타", icon: "more", desc: "그 밖에 같이 하고 싶은 일이에요", first: "같이 하고 싶은 일을 올려 보세요" },
];
export const kindOf = (type: GatherType) => KINDS.find((it) => it.value === type)!;
/** 만날 시각이 가까운 것부터 보일 종류와, 새 글부터 보일 종류 */
export const MEETING = KINDS.filter((it) => it.meeting).map((it) => it.value), OTHERS = KINDS.filter((it) => !it.meeting).map((it) => it.value);

export const seatsOf = (item: Gathering) => item.capacity - item.participantCount;
export const isFull = (item: Gathering) => seatsOf(item) <= 0;
export const isOver = (item: Gathering, now = Date.now()) => Date.parse(item.deadline) <= now;
/** 만나는 시각이 지났다. 더 바꿀 것이 없다 */
export const hasMet = (item: Gathering) => !!kindOf(item.type).meeting && isOver(item);
/** 한 사람 몫. 나누어떨어지지 않으면 100원 단위로 올린다. 앱과 같다 */
export const shareOf = (fare: number, people: number) => Math.ceil(fare / people / 100) * 100;
/** "오늘 12:30", "1월 3일까지" */
export const timeOf = (item: Gathering) => (kindOf(item.type).meeting ? whenLabel(item.deadline) : `${isToday(item.deadline) && clock(item.deadline) !== "23:59" ? whenLabel(item.deadline) : dayLabel(item.deadline)}까지`);
/** "디자인 1명, 개발 1명을 찾아요" */
const wanted = (item: Gathering) => item.roles.filter((it) => it.count < it.capacity).map((it) => `${it.name} ${it.capacity - it.count}명`).join(", ");
/** 제목 아래의 한 줄 */
export function aboutOf(item: Gathering): string {
  if (item.roles.length) { const names = wanted(item); return names ? `${names}을 찾아요` : "모든 역할이 정해졌어요"; }
  if (item.type === "COURSE") return item.sectionOnly ? `${item.courseName} ${item.section}분반에게만 보여요` : `${item.courseName} ${item.section}분반`;
  return item.place;
}
/** "지금 2명 · 함께 타면 한 사람 3,200원". 이미 탔으면 지금 인원으로 나눈다 */
export function fareOf(item: Gathering): string {
  const people = `지금 ${item.participantCount}명`;
  if (!item.fare) return people;
  return item.mine || item.joined || item.closed ? (item.participantCount > 1 ? `${people} · 한 사람 ${won(shareOf(item.fare, item.participantCount))}` : `${people} · 예상 요금 ${won(item.fare)}`)
    : `${people} · 함께 타면 한 사람 ${won(shareOf(item.fare, item.participantCount + 1))}`;
}
/** 글의 지금 상태. on이면 아직 모으고 있거나 내가 함께한다 */
export function stateOf(item: Gathering): { label: string; on: boolean } {
  if (item.closed && !item.finished && isFull(item) && !hasMet(item)) return { label: "모두 모였어요", on: item.joined || item.mine };
  if (item.closed) return { label: "모집을 마쳤어요", on: false };
  if (item.joined) return { label: item.type === "TAXI" ? "같이 타요" : "함께해요", on: true };
  if (item.applied) return { label: "지원했어요", on: true };
  return { label: kindOf(item.type).roles ? "팀원을 찾고 있어요" : "모집 중", on: true };
}
/** 남은 자리나, 끝났으면 그 까닭 */
export const seatsText = (item: Gathering) => (item.closed ? stateOf(item).label : seatsLabel(seatsOf(item)));
