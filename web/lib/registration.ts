// 수강신청 연습의 가상 경쟁. 대기 인원과 마감 시각은 올클의 수강신청 연습(allcll/allcll-frontend, MIT)을, 화면과 순서는 세종대학교 학사정보시스템을 참고했다.
// 모두 브라우저 안에서 계산하고 학교에는 아무것도 보내지 않는다. 시간은 신청이 열린 때부터의 초다.
import type { Lecture } from "./api";
import { timeText } from "./timetable";

export const COUNTDOWN_SECONDS = 5;
const OPENS_AT = 10 * 60 * 60;
const QUEUE_BASE = 124, QUEUE_PER_SECOND = 500, SERVED_PER_SECOND = 395;
const GENERAL_DEPARTMENT = "대양휴머니티칼리지";
/** 교양은 여러 학과가 함께 신청해서 먼저 찬다 */
const CLOSES_AT = { general: 16, major: 40 };
const CLOSES_JITTER = 0.25;
/** 연습용 가상 정원. 강의 자료에는 정원이 없다 */
const CAPACITY = 40;

export type Subject = { lecture: Lecture; closesAt: number };
export type Outcome = "SUCCESS" | "FULL" | "WRONG_CODE" | "ALREADY";
/** dropped는 신청했다가 삭제한 것이다. 성공으로 세지 않고 다시 신청할 수 있다 */
export type Attempt = { key: string; outcome: Outcome; startedAt: number; endedAt: number; dropped?: boolean };
/** finishedAt은 모든 과목이 신청되거나 마감된 것을 확인한 때다 */
export type Result = { searchedAt: number; waited: number; finishedAt: number; attempts: Attempt[] };

export const isGeneral = (lecture: Lecture) => lecture.department === GENERAL_DEPARTMENT;

/** 과목마다 자리가 차는 시각. 연습할 때마다 조금씩 달라진다. */
export function toSubjects(lectures: readonly Lecture[], random = Math.random): Subject[] {
  return lectures.map((lecture) => {
    const base = isGeneral(lecture) ? CLOSES_AT.general : CLOSES_AT.major;
    return { lecture, closesAt: base * (1 + CLOSES_JITTER * (random() * 2 - 1)) };
  });
}

/** 검색을 늦게 누를수록 앞에 선 사람이 많다. */
export function queueAt(searchedAt: number): { ahead: number; seconds: number } {
  const ahead = Math.round(QUEUE_BASE + searchedAt * QUEUE_PER_SECOND);
  return { ahead, seconds: Math.max(1, ahead / SERVED_PER_SECOND) };
}

/** 연습용 시계. 09:59:55에서 시작해 10:00:00에 열린다. */
export function clockText(now: number): string {
  const time = OPENS_AT + Math.floor(now);
  return [Math.floor(time / 3600), Math.floor(time / 60) % 60, time % 60].map((it) => String(it).padStart(2, "0")).join(":");
}

export const newCode = (random = Math.random) => String(Math.floor(1000 + random() * 9000));

/** 지금 신청되어 있는 기록 */
export const isTaken = (attempt: Attempt) => attempt.outcome === "SUCCESS" && !attempt.dropped;
export const isSettled = (subjects: readonly Subject[], attempts: readonly Attempt[]) =>
  subjects.every(({ lecture }) => attempts.some((it) => it.key === lecture.key && (isTaken(it) || it.outcome === "FULL")));

/** 수강인원 창에 보이는 가상 인원. 마감 시각까지 고르게 찬다 */
export function seatsAt({ closesAt }: Subject, at: number): { total: number; left: number } {
  const left = Math.max(0, Math.ceil(CAPACITY * (1 - at / closesAt)));
  return { total: CAPACITY - left, left };
}

/** 학사정보시스템의 시간표 칸처럼 "월수09:00-10:30(교수/강의실)"로 쓴다. 자료에 없는 것은 비운다 */
export function scheduleText({ slots, instructor, room }: Lecture): string {
  const time = slots.length ? timeText(slots).replaceAll("~", "-").replace(/([일월화수목금토]) /g, "$1") : "";
  const place = [instructor, room].filter(Boolean).join("/");
  return place ? `${time}(${place})` : time;
}

export function judge(subject: Subject, at: number, codeMatched: boolean, attempts: readonly Attempt[]): Outcome {
  if (!codeMatched) return "WRONG_CODE";
  if (attempts.some((it) => it.key === subject.lecture.key && isTaken(it))) return "ALREADY";
  return at < subject.closesAt ? "SUCCESS" : "FULL";
}

/** 다음에 무엇을 줄이면 좋을지 한 문장으로 */
export function adviceOf({ searchedAt, attempts }: Result): string {
  const wrong = attempts.filter((it) => it.outcome === "WRONG_CODE").length, full = attempts.filter((it) => it.outcome === "FULL").length;
  if (wrong > 1) return "코드를 여러 번 틀렸어요. 조금 천천히 보고 한 번에 맞히는 편이 빨라요.";
  if (searchedAt > 1.5) return "열리자마자 검색을 누르면 앞에 서는 사람이 크게 줄어요.";
  if (full) return "먼저 차는 교양 과목부터 신청해 보세요.";
  const average = attempts.reduce((sum, it) => sum + it.endedAt - it.startedAt, 0) / Math.max(1, attempts.length);
  return average > 6 ? "확인 창이 뜨는 순서를 익히면 과목마다 걸리는 시간이 줄어요." : "잘했어요. 이 속도면 실제 신청도 해볼 만해요.";
}
