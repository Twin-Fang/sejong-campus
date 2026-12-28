// 회원 관리 API의 고정 응답. 모두 지어낸 학생이고, 새로 고치면 처음으로 돌아간다.
import type { AdminAction, AdminActivity, AdminMember, AdminMemberCounts, AdminMemberSummary, AdminQuestion, MemberSeen, Paged, SuspendInput, Suspension } from "./api";
import { fail, getAdminMe, wait } from "./mock-admin";

const SIZE = 20;
const ago = (minutes: number) => new Date(Date.now() - minutes * 60_000).toISOString();
const paged = <T,>(rows: T[], number: number): Paged<T> =>
  ({ content: rows.slice(number * SIZE, (number + 1) * SIZE), page: { size: SIZE, number, totalElements: rows.length, totalPages: Math.ceil(rows.length / SIZE) } });

let members: AdminMember[] = Array.from({ length: 45 }, (_, i) => ({
  id: `m${i}`, studentId: String(99000001 + i), name: `테스트학생${i + 1}`, major: ["컴퓨터공학과", "경영학부", "물리학과"][i % 3], grade: String((i % 4) + 1), enrollmentStatus: i % 5 ? "재학" : "휴학",
  joinedAt: ago(i * 400), interests: ["장학금", "취업"], careerGoal: "백엔드 개발자", gpa: 3.8, language: { test: "토익", score: 850 }, secondMajor: null,
  academic: { consented: true, result: null }, competency: { consented: true, result: null },
  saves: [{ id: "n1", title: "2027학년도 교내 장학금 신청 안내", url: "https://www.sejong.ac.kr", at: ago(90) }], views: [], photoUrl: null, suspensions: [],
}));
let suspensions: Suspension[] = [];
let actions: AdminAction[] = [];
const questions: AdminQuestion[] = members.slice(0, 25).map((m, i) => ({
  id: `q${i}`, memberId: m.id, studentId: m.studentId, name: m.name, question: "이번 주에 마감하는 장학금 알려 줘", askedAt: ago(i * 30),
  response: { status: "NOT_FOUND", sentences: [], nextAction: "", sources: [], steps: [], searched: [], remainingToday: 7, credit: 7 },
}));

export async function act(type: AdminAction["type"], studentId: string, detail = "") {
  const { username } = await getAdminMe();
  actions = [{ id: actions.length + 1, adminName: username, type, studentId, detail, createdAt: ago(0) }, ...actions];
  return username;
}
const find = (id: string) => members.find((m) => m.id === id);
const seoulDay = (at: number) => Math.floor((at + 9 * 3_600_000) / 86_400_000);
const seenAt = (m: AdminMember) => ago(members.indexOf(m) * 2);
const isSeen = (m: AdminMember, seen: MemberSeen) => {
  const at = Date.parse(seenAt(m));
  return seen === "ONLINE" ? Date.now() - at < 5 * 60_000 : seoulDay(at) === seoulDay(Date.now());
};
const NOT_FOUND = () => fail(404, "RESOURCE_NOT_FOUND", "요청한 대상을 찾을 수 없습니다");
const active = (studentId: string) => suspensions.filter((x) => x.active && x.studentId === studentId);

export async function getAdminMembers(query: string, page: number, seen?: MemberSeen): Promise<Paged<AdminMemberSummary>> {
  await getAdminMe();
  const rows = members.filter((m) => [m.studentId, m.name, m.major ?? ""].some((x) => x.includes(query.trim())) && (!seen || isSeen(m, seen)));
  return wait(paged(rows.map((m) => ({
    ...m, lastQuestionAt: questions.find((q) => q.memberId === m.id)?.askedAt ?? null, lastSeenAt: seenAt(m),
    serviceSuspended: active(m.studentId).some((x) => x.scope === "SERVICE"), communitySuspended: active(m.studentId).some((x) => x.scope === "COMMUNITY"),
  })), page));
}
export async function getAdminMemberCounts(): Promise<AdminMemberCounts> {
  await getAdminMe();
  const joinedWithin = (days: number) => members.filter((m) => seoulDay(Date.now()) - seoulDay(Date.parse(m.joinedAt)) < days).length;
  return wait({ total: members.length, today: joinedWithin(1), recent: joinedWithin(7), suspended: members.filter((m) => active(m.studentId).length).length, online: members.filter((m) => isSeen(m, "ONLINE")).length, visited: members.filter((m) => isSeen(m, "TODAY")).length });
}
export async function getAdminMember(id: string): Promise<AdminMember> {
  const found = find(id);
  if (!found) return NOT_FOUND();
  await act("VIEW", found.studentId);
  return wait({ ...found, suspensions: suspensions.filter((x) => x.studentId === found.studentId) });
}
export const getAdminQuestions = (page: number, memberId?: string) => wait(paged(questions.filter((q) => !memberId || q.memberId === memberId), page));
export const getSuspensions = (page: number) => wait(paged(suspensions.filter((x) => x.active), page));
export const getAdminActivity = () => wait<AdminActivity>({ loginFailures: [{ studentId: "99000003", address: "192.0.2.10", failureCount: 2 }], crawlFinishedAt: [ago(40), ago(400)] });
export const getAdminActions = (page: number) => wait(paged(actions, page));
export async function suspendMember(id: string, { scope, days, reason }: SuspendInput): Promise<void> {
  const found = find(id);
  if (!found) return NOT_FOUND();
  const suspendedBy = await act("SUSPEND", found.studentId, reason);
  suspensions = [
    { id: suspensions.length + 1, studentId: found.studentId, scope, reason, suspendedBy, createdAt: ago(0), endsAt: days === null ? null : ago(-days * 1440), liftedAt: null, liftedBy: null, active: true },
    ...suspensions.map((x) => (x.studentId === found.studentId && x.scope === scope ? { ...x, active: false } : x)),
  ];
}
export async function liftSuspension(id: number): Promise<void> {
  const found = suspensions.find((x) => x.id === id && x.active);
  if (!found) return NOT_FOUND();
  const liftedBy = await act("LIFT", found.studentId, found.reason);
  suspensions = suspensions.map((x) => (x === found ? { ...x, active: false, liftedAt: ago(0), liftedBy } : x));
}
export async function withdrawMember(id: string, studentId: string): Promise<void> {
  const found = find(id);
  if (!found) return NOT_FOUND();
  if (found.studentId !== studentId) return fail(400, "STUDENT_ID_MISMATCH", "학번이 달라요. 탈퇴시킬 회원의 학번을 다시 확인해 주세요.");
  await act("WITHDRAW", studentId);
  members = members.filter((m) => m !== found);
}
