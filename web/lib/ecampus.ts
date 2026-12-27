// 집현캠퍼스에서 모은 과제와 영상의 마감을 화면 글로 바꾼다. 홈, 수업, 내 과목, 과목 화면이 같이 쓴다.
import { getEcampusConnection, getEcampusDeadlines, type CourseInfo, type EcampusCourse, type EcampusTask, type NotificationSettings } from "./api";
import { clock, daysFromToday, isToday, seoulTime } from "./when";

export const COURSES = "/courses";
export const TASK_KIND: Record<EcampusTask["kind"], string> = { ASSIGNMENT: "과제", VIDEO: "영상" };
/** 급한 것은 오늘과 내일까지다 */
export const isUrgent = ({ endsAt }: EcampusTask) => endsAt !== null && daysFromToday(endsAt) <= 1;

/** 같은 과목에서 함께 마감하는 영상은 한 줄로 묶는다. 순서는 그대로다 */
export function groupTasks(tasks: EcampusTask[]): EcampusTask[][] {
  const groups = new Map<string, EcampusTask[]>();
  for (const it of tasks) {
    const key = it.kind === "VIDEO" && it.endsAt ? `${it.courseId} ${it.endsAt}` : it.id;
    groups.set(key, [...(groups.get(key) ?? []), it]);
  }
  return [...groups.values()];
}
export const titleOf = ([first, ...rest]: EcampusTask[]) => (rest.length ? `${first.title} 외 ${rest.length}개` : first.title);

/** "12월 4일 (금) 23:59" */
export const fullTime = (iso: string) => `${new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", month: "long", day: "numeric", weekday: "short" }).format(new Date(iso))} ${clock(iso)}`;
/** 줄의 첫머리: "오늘 23:59까지예요", "내일까지예요", "3일 남았어요" */
export function dueLabel(endsAt: string | null): string {
  if (!endsAt) return "마감이 따로 없어요";
  const left = daysFromToday(endsAt);
  if (Date.parse(endsAt) < Date.now()) return "마감됐어요";
  return left === 0 ? `오늘 ${clock(endsAt)}까지예요` : left === 1 ? "내일까지예요" : `${left}일 남았어요`;
}
/** 줄의 끝에 짧게: "오늘까지", "내일까지", "6일 남았어요". 끝냈으면 "냈어요", "다 봤어요" */
export function stateLabel(task: EcampusTask): string {
  if (task.done) return task.kind === "VIDEO" ? "다 봤어요" : "냈어요";
  if (!task.endsAt) return "";
  const left = daysFromToday(task.endsAt);
  return Date.parse(task.endsAt) < Date.now() ? "마감됐어요" : left === 0 ? "오늘까지" : left === 1 ? "내일까지" : `${left}일 남았어요`;
}
/** 끝냈거나 지난 것 */
export const isOver = ({ done, endsAt }: EcampusTask) => done === true || (endsAt !== null && Date.parse(endsAt) < Date.now());
/** 할 일 화면의 마감 시각. 날짜는 고른 날에 있어 뺀다: "오늘 23:59까지", "23:59에 마감됐어요" */
export function dueTime(endsAt: string): { label: string; isPast: boolean } {
  const isPast = Date.parse(endsAt) < Date.now();
  return { isPast, label: isPast ? `${clock(endsAt)}에 마감됐어요` : `${isToday(endsAt) ? "오늘 " : ""}${clock(endsAt)}까지` };
}
/** 오늘 마감은 첫머리에 시각까지 있어 날짜를 되풀이하지 않는다 */
export const aboutTask = (task: EcampusTask) => [task.courseName, TASK_KIND[task.kind], task.endsAt && !isToday(task.endsAt) ? fullTime(task.endsAt) : null].filter(Boolean).join(" · ");

export const COURSE_INFO: Record<CourseInfo, string> = { COURSE_NUMBER: "학수번호", SECTION: "분반", INSTRUCTOR: "교수님 이름" };
/** "009912 · 001분반 · 김세종 교수님". 모르는 것과 보이지 않기로 한 것은 뺀다 */
export function identityOf({ courseNumber, section, instructor }: EcampusCourse, hidden: CourseInfo[]): string {
  const known: Record<CourseInfo, string | null> = { COURSE_NUMBER: courseNumber, SECTION: section && `${section}분반`, INSTRUCTOR: instructor && `${instructor} 교수님` };
  return (Object.keys(known) as CourseInfo[]).filter((it) => !hidden.includes(it)).map((it) => known[it]).filter(Boolean).join(" · ");
}
/** "009912 · 001분반 · 김세종 교수님 · 화, 목 10:30 · 집현관 402호" */
export function aboutCourse(course: EcampusCourse, hidden: CourseInfo[]): string {
  const { slots, room } = course;
  const days = new Map<string, string[]>();
  for (const { day, start } of slots) days.set(start, [...(days.get(start) ?? []), day]);
  return [identityOf(course, hidden), [...days].map(([start, names]) => `${names.join(", ")} ${start}`).join(", "), room].filter(Boolean).join(" · ");
}
/** "새 공지 1개 · 할 일 2개". 새 소식이 없으면 빈 글이다 */
export const newsOf = ({ newNoticeCount, newMaterialCount, todoCount }: EcampusCourse) =>
  [newNoticeCount && `새 공지 ${newNoticeCount}개`, newMaterialCount && `새 자료 ${newMaterialCount}개`, todoCount && `할 일 ${todoCount}개`].filter(Boolean).join(" · ");
/** 과목의 알림 종류. enabled는 모든 과목에 적용하는 설정이고, on은 이 과목에서도 켜져 있는지다 */
export function alarmKinds({ domains }: NotificationSettings, mutedKinds: string[]) {
  const course = domains.find((it) => it.code === "COURSE");
  return (course?.kinds ?? []).map(({ code, label, enabled }) => ({ code, label, enabled: course!.enabled && enabled, on: course!.enabled && enabled && !mutedKinds.includes(code) }));
}
/** "모두 받아요", "과제 마감만 받아요", "새 공지, 과제 마감 알림을 받아요", "받지 않아요" */
export function alarmSummary(settings: NotificationSettings, mutedKinds: string[]): string {
  const kinds = alarmKinds(settings, mutedKinds), on = kinds.filter((it) => it.on).map((it) => it.label);
  return !on.length ? "받지 않아요" : on.length === kinds.length ? "모두 받아요" : on.length === 1 ? `${on[0]}만 받아요` : `${on.join(", ")} 알림을 받아요`;
}
/** 공지와 자료의 날짜. 올린 날을 모르는 자료면 빈 글이다 */
export const postedLabel = (postedOn: string | null) => (!postedOn ? "" : postedOn === seoulTime(Date.now()).slice(0, 10) ? "오늘" : `${Number(postedOn.slice(5, 7))}월 ${Number(postedOn.slice(8, 10))}일`);

/** 연결했으면 끝내지 않은 과제와 영상, 연결하지 않았으면 null */
export const loadDeadlines = () => getEcampusConnection().then(({ connected }) => (connected ? getEcampusDeadlines() : null));
