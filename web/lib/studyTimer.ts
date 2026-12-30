import type { StudyGroupBy, StudyPeriod, StudyRanking, StudyScope, StudySession } from "./api";
import { addDays, weekday } from "./todo";

/** 서버의 알림과 앱의 타이머 화면도 이 주소다 */
export const STUDY_TIMER = "/study-timer", STUDY_RECORDS = `${STUDY_TIMER}/records`;
export const PERIODS: { value: StudyPeriod; label: string }[] = [{ value: "DAY", label: "일간" }, { value: "WEEK", label: "주간" }, { value: "MONTH", label: "월간" }];
/** scope면 학생끼리, by면 학과나 학년끼리 견준다 */
export type StudyBoard = { scope: StudyScope; by?: undefined } | { by: StudyGroupBy; scope?: undefined };
export const FRIENDS: StudyBoard = { scope: "FRIEND" };
/** 고를 수 있는 순위. 내 학과나 학년을 모르면 그 순위는 뺀다 */
export const boardsOf = ({ myMajor, myGrade }: Pick<StudyRanking, "myMajor" | "myGrade">): { board: StudyBoard; name: string; about?: string }[] => [
  { board: FRIENDS, name: "친구" },
  ...(myMajor ? [{ board: { scope: "MAJOR" } as const, name: myMajor }] : []),
  ...(myGrade ? [{ board: { scope: "GRADE" } as const, name: myGrade }] : []),
  { board: { scope: "ALL" }, name: "전체" },
  { board: { by: "MAJOR" }, name: "학과끼리", about: "한 사람 평균 시간으로 학과를 견줘요" },
  { board: { by: "GRADE" }, name: "학년끼리", about: "한 사람 평균 시간으로 학년을 견줘요" },
];

/** "2시간 57분", "3시간", "0분". 초는 버린다 */
export function studyTime(seconds: number) {
  const minutes = Math.floor(seconds / 60), hours = Math.floor(minutes / 60), rest = minutes % 60;
  return [hours ? `${hours}시간` : "", rest || !hours ? `${rest}분` : ""].filter(Boolean).join(" ");
}

/** 그 주의 월요일 */
export const mondayOf = (day: string) => addDays(day, -"월화수목금토일".indexOf(weekday(day).label));

const clockText = (time: number) => new Date(time).toLocaleTimeString("ko-KR", { timeZone: "Asia/Seoul", hour: "numeric", minute: "2-digit" });
/** 기록에서 그날에 든 만큼. 하루는 새벽 5시에 바뀐다. 그날과 겹치지 않으면 null */
export function partOfDay({ startedAt, endedAt, seconds }: StudySession, day: string) {
  const opens = Date.parse(`${day}T05:00:00+09:00`), closes = opens + 86_400_000, from = Date.parse(startedAt), to = endedAt ? Date.parse(endedAt) : from + seconds * 1000;
  const start = Math.max(from, opens), end = Math.min(to, closes);
  return end <= start ? null : { span: `${clockText(start)} ~ ${!endedAt && end === to ? "지금" : clockText(end)}`, seconds: Math.floor((end - start) / 1000) };
}
