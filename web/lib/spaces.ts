// 학술정보원 스터디룸과 S-Lounge (#583). 표와 신청 화면이 같이 쓴다.
import type { Companion, SpaceKind } from "./api";

export const SPACES: Record<SpaceKind, { label: string; floor: number; path: string }> = {
  STUDY: { label: "스터디룸", floor: 4, path: "/classrooms/study" },
  LOUNGE: { label: "S-Lounge", floor: 2, path: "/classrooms/lounge" },
};
/** 여기에서 취소하거나 볼 수 없는 예약은 학교 화면에서 한다 */
export const LIBRARY_URL = "https://library.sejong.ac.kr/relation/studyroom";
/** 스터디룸 04, S-Lounge SL9 */
export const spaceLabel = (r: { kind: SpaceKind; room: string }) => `${SPACES[r.kind].label} ${r.room}`;
/** 학술정보원 4층 스터디룸 04 */
export const spacePlace = (r: { kind: SpaceKind; room: string }) => `학술정보원 ${SPACES[r.kind].floor}층 ${spaceLabel(r)}`;

export const hourOf = (time: string) => Number(time.slice(0, 2));
export const toTime = (hour: number) => `${String(hour).padStart(2, "0")}:00`;
/** 게이트를 지나야 하는 때. 정각에 시작하므로 20분만 붙인다 */
export const gateTime = (start: string) => `${start.slice(0, 2)}:20`;

const STUDENT_ID = /^\d{8}$/;
const isFilled = (c: Companion) => STUDENT_ID.test(c.studentId) && c.name.trim() !== "";
/** 신청할 수 있으면 people에 보낼 사람이, 아니면 problem에 할 일이 들어 있다. 빈 줄은 없는 것으로 본다. */
export function checkCompanions(rows: readonly Companion[], minPeople: number): { people: Companion[]; problem: string } {
  const used = rows.filter((r) => r.studentId || r.name.trim()), people = used.filter(isFilled).map((r) => ({ studentId: r.studentId, name: r.name.trim() }));
  const need = minPeople - 1 - people.length;
  // 학번을 적는 동안에는 틀렸다고 하지 않는다. 이름까지 적었으면 알린다
  const problem = used.some((r) => r.name.trim() && !STUDENT_ID.test(r.studentId)) ? "학번 8자리를 확인해 주세요."
    : new Set(people.map((r) => r.studentId)).size < people.length ? "같은 학번이 두 번 들어 있어요. 한 명만 남겨 주세요."
    : need > 0 ? `${need}명을 더 넣으면 신청할 수 있어요.`
    : people.length < used.length ? "학번과 이름을 모두 적어 주세요." : "";
  return { people, problem };
}

// 전에 함께 쓴 사람. 다른 학생의 정보라 서버에 두지 않고 이 기기에만 둔다. 기기를 같이 쓰는 회원끼리는 나눈다.
const key = (memberId: string) => `space-companions:${memberId}`;
export function getCompanions(memberId: string): Companion[] {
  try { return JSON.parse(localStorage.getItem(key(memberId)) ?? "[]"); } catch { return []; }
}
function store(memberId: string, people: Companion[]): Companion[] {
  // 저장소를 막아 둔 브라우저에서도 예약은 된다
  try { localStorage.setItem(key(memberId), JSON.stringify(people)); } catch (err) { console.error("함께 쓴 사람을 저장하지 못함", err); }
  return people;
}
export const keepCompanions = (memberId: string, people: Companion[]) =>
  store(memberId, [...people, ...getCompanions(memberId).filter((k) => !people.some((p) => p.studentId === k.studentId))]);
export const forgetCompanion = (memberId: string, studentId: string) => store(memberId, getCompanions(memberId).filter((k) => k.studentId !== studentId));
