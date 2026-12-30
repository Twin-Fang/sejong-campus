import type { InterviewState, MyRecruit, RecruitApplication, RecruitApplications, RecruitInterview, RecruitInterviewInput, RecruitProcess } from "./api";
import { resultLabel } from "./club";
import { dayText } from "./meet";
import { clock, seoulDate, seoulTime } from "./when";

export const PROCESSES: { value: RecruitProcess; label: string; about: string }[] = [
  { value: "DOCUMENT", label: "서류만 보고 뽑아요", about: "지원서를 보고 바로 최종 결과를 보내요" },
  { value: "DOCUMENT_INTERVIEW", label: "서류를 본 뒤 면접해요", about: "서류에 합격한 학생만 면접해요" },
  { value: "INTERVIEW", label: "지원한 학생을 모두 면접해요", about: "서류 결과 없이 바로 면접 시간을 정해요" },
];
export const stepsOf = (process: RecruitProcess) => (process === "DOCUMENT" ? ["서류", "최종 발표"] : [process === "INTERVIEW" ? "지원서" : "서류", "시간 정하기", "면접", "최종 발표"]);

/** "1월 12일 (화) 18:40" */
export const interviewTime = (iso: string) => `${dayText(seoulDate(iso))} ${clock(iso)}`;
/** 하루씩 묶은 면접 시간 */
export function byDay(slots: string[]): [string, string[]][] {
  const days = new Map<string, string[]>();
  for (const it of slots) days.set(seoulDate(it), [...(days.get(seoulDate(it)) ?? []), it]);
  return [...days];
}

export const isActive = (it: RecruitApplication) => !it.withdrawn && !it.resultSentAt;
/** 면접할 차례인 지원자 */
export const isInterviewee = (process: RecruitProcess, it: RecruitApplication) => isActive(it) && (process === "INTERVIEW" || (process === "DOCUMENT_INTERVIEW" && it.documentPassed));
export const isDocument = (process: RecruitProcess, it: RecruitApplication) => isActive(it) && !isInterviewee(process, it);
export const isChangeWaiting = ({ changeReason, changeKept }: InterviewState) => !!changeReason && !changeKept;
/** 운영진이 처음 볼 단계. 앞 단계에 남은 사람이 있어도 뒤로 넘어갈 수 있어 지금 가장 바쁜 단계를 고른다 */
export function currentStep({ process, applications }: Pick<RecruitApplications, "process" | "applications">): number {
  const last = stepsOf(process).length - 1, waiting = applications.filter((it) => isInterviewee(process, it));
  if (process === "INTERVIEW" ? !applications.some(isActive) && applications.length : waiting.length === 0 && applications.length && !applications.some(isActive)) return last;
  if (!waiting.length || (process === "INTERVIEW" && !waiting.some((it) => it.interview.available || it.interview.at))) return 0;
  return waiting.some((it) => it.interview.sent) && waiting.every((it) => it.interview.sent || !it.interview.at) ? 2 : 1;
}
/** 결과를 하나라도 보냈거나 면접 시간을 열어 뽑는 방식을 바꿀 수 없는지 */
export const isSelecting = ({ interview, applications }: RecruitApplications) => !!interview || applications.some((it) => it.documentPassed || it.resultSentAt);
export const answeredCount = (people: RecruitApplication[]) => people.filter((it) => it.interview.available).length;
/** 관리 첫 화면과 목록에 적는 지금 할 일. 없으면 비어 있다 */
export function nextTask({ process, applications, interview }: RecruitApplications): string {
  const waiting = applications.filter((it) => isInterviewee(process, it)), documents = applications.filter((it) => isDocument(process, it) && !it.decision).length;
  const changes = waiting.filter((it) => isChangeWaiting(it.interview)).length, open = waiting.filter((it) => !it.interview.sent);
  if (changes) return `면접 시간을 바꿔 달라는 학생이 ${changes}명 있어요`;
  if (documents) return `새 지원서 ${documents}개를 확인해 주세요`;
  if (waiting.length && !interview) return "면접 시간을 열어 주세요";
  if (open.length && interview) return `${open.length}명 중 ${answeredCount(open)}명이 되는 시간을 골랐어요`;
  const undecided = waiting.filter((it) => !it.decision).length;
  return undecided ? `${undecided}명의 최종 결과를 정해 주세요` : applications.some((it) => isActive(it) && it.decision) ? "정한 결과를 보내 주세요" : "";
}

/** 시간을 정하지 못한 까닭 */
export const unplacedReason = ({ available, note }: InterviewState) => (available === null ? "답하기 전이에요" : available.length ? "고른 시간이 모두 찼어요" : note ?? "맞는 시간이 없어요");

/** 내 지원서 목록에 적는 지금 상태 */
export function myRecruitState(it: MyRecruit): { label: string; todo: boolean } {
  if (it.withdrawn) return { label: "지원을 포기했어요", todo: false };
  if (it.result) return { label: resultLabel(it.result), todo: it.result === "ACCEPTED" };
  if (it.answerNeeded) return { label: "면접할 수 있는 시간을 골라 주세요", todo: true };
  if (it.interviewAt) return { label: `면접은 ${interviewTime(it.interviewAt)}이에요`, todo: true };
  return { label: it.documentPassed ? "서류에 합격했어요. 면접 시간을 정하고 있어요" : resultLabel(null), todo: false };
}

const EMPTY_WINDOW = { day: "", startsTime: "18:00", endsTime: "20:00" };
/** 면접 시간 여는 칸. until은 날짜와 시간 입력칸의 값이다 */
export const interviewFields = (old: RecruitInterview | null) => ({
  windows: old?.windows ?? [EMPTY_WINDOW], minutes: String(old?.minutes ?? 20), capacity: String(old?.capacity ?? 1), place: old?.place ?? "", until: old ? seoulTime(old.answerUntil) : "",
});
type Fields = ReturnType<typeof interviewFields>;
/** 하루를 더하면 앞 날의 시간을 이어 쓴다 */
export const addWindow = (windows: Fields["windows"]) => [...windows, { ...windows.at(-1)!, day: "" }];
const minuteOf = (time: string) => Number(time.slice(0, 2)) * 60 + Number(time.slice(3));
export function checkInterview({ windows, minutes, capacity, place, until }: Fields) {
  const length = Number(minutes), people = Number(capacity), filled = windows.every((it) => it.day && it.startsTime && it.endsTime);
  const counts = windows.map((it) => Math.floor((minuteOf(it.endsTime) - minuteOf(it.startsTime)) / length));
  const first = windows.map((it) => `${it.day}T${it.startsTime}`).sort()[0];
  const problem = filled && length && counts.some((it) => it < 1) ? "끝나는 시간은 시작하는 시간보다 면접 한 번만큼은 뒤여야 해요."
    : filled && until && until >= first ? "답을 받는 마감은 첫 면접보다 먼저여야 해요." : "";
  const count = filled && length && !problem ? counts.reduce((sum, it) => sum + it, 0) : 0;
  return { problem, count, seats: count * people, ready: !!count && people > 0 && !!place.trim() && !!until };
}
export const toInterviewInput = ({ windows, minutes, capacity, place, until }: Fields): RecruitInterviewInput => ({ windows, minutes: Number(minutes), capacity: Number(capacity), place: place.trim(), answerUntil: new Date(`${until}:00+09:00`).toISOString() });

/** 달력 앱에 넣는 파일을 내려받는다 */
export function downloadInterview(clubName: string, at: string, { minutes, place }: RecruitInterview) {
  const stamp = (time: number) => new Date(time).toISOString().replace(/[-:]|\.\d{3}/g, ""), start = Date.parse(at), text = (value: string) => value.replace(/[\\;,]/g, "\\$&").replace(/\n/g, "\\n");
  const lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//SEJONG CAMPUS//KO", "BEGIN:VEVENT", `UID:${stamp(start)}-${encodeURIComponent(clubName)}@sejong-campus`, `DTSTAMP:${stamp(Date.now())}`, `DTSTART:${stamp(start)}`, `DTEND:${stamp(start + minutes * 60_000)}`, `SUMMARY:${text(`${clubName} 면접`)}`, `LOCATION:${text(place)}`, "END:VEVENT", "END:VCALENDAR"];
  const url = URL.createObjectURL(new Blob([lines.join("\r\n")], { type: "text/calendar" })), link = document.createElement("a");
  link.href = url;
  link.download = `${clubName} 면접.ics`;
  link.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}
