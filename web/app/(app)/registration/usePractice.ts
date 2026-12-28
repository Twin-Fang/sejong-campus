import { useEffect, useRef, useState } from "react";
import { COUNTDOWN_SECONDS, isSettled, isTaken, judge, newCode, queueAt, seatsAt, type Attempt, type Outcome, type Result, type Subject } from "@/lib/registration";

const TICK_MS = 100, SESSION_SECONDS = 30 * 60;
/** "데이터 처리중" 막대가 보이는 시간 */
const BUSY_MS = { open: 700, search: 500, code: 500, submit: 400, apply: 500, reload: 600, drop: 500, seats: 500 };
const since = (start: number) => (performance.now() - start) / 1000;

export type Queue = { at: number; seconds: number; ahead: number };
/** 지금 떠 있는 창. code와 seats는 처리중에는 비어 있다 */
export type OpenWindow =
  | { kind: "early" }
  | { kind: "queue"; queue: Queue }
  | { kind: "code"; subject: Subject; startedAt: number; code: string | null }
  | { kind: "confirm"; subject: Subject; startedAt: number; matched: boolean }
  | { kind: "judged"; outcome: Outcome }
  | { kind: "drop"; subject: Subject }
  | { kind: "seats"; subject: Subject; seats: { total: number; left: number } | null };

/** 연습 한 판의 상태와 규칙. PC 화면과 휴대폰 화면이 함께 쓴다 */
export function usePractice(subjects: Subject[], onFinish: (result: Result) => void) {
  // 열리는 때. 화면이 뜬 뒤에 정한다
  const opensAt = useRef(0);
  const [now, setNow] = useState(-COUNTDOWN_SECONDS); // 열린 때부터의 초. 열리기 전에는 음수다
  const [extendedAt, setExtendedAt] = useState(-COUNTDOWN_SECONDS); // 처리할 때마다 접속 시간이 30분으로 돌아간다
  const [search, setSearch] = useState<Queue | null>(null);
  const [searched, setSearched] = useState(false);
  const [opened, setOpened] = useState<OpenWindow | null>(null);
  const [busy, setBusy] = useState(false);
  const [attempts, setAttempts] = useState<Attempt[]>([]);
  const [shown, setShown] = useState<string[]>([]); // 재조회해서 신청내역에 보이는 과목
  const [focused, setFocused] = useState<{ target?: string; history?: string }>({});
  const [finishedAt, setFinishedAt] = useState<number | null>(null);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  useEffect(() => {
    opensAt.current = performance.now() + COUNTDOWN_SECONDS * 1000;
    const tick = setInterval(() => setNow(since(opensAt.current)), TICK_MS);
    return () => { clearInterval(tick); clearTimeout(timer.current); };
  }, []);

  function process(ms: number, next: () => void) {
    setBusy(true);
    setExtendedAt(since(opensAt.current));
    clearTimeout(timer.current);
    timer.current = setTimeout(() => { setBusy(false); next(); }, ms);
  }
  /** 신청한 과목은 아래 표로, 나머지는 위 표로 나눈다 */
  function load(list: Attempt[]) {
    const taken = list.filter(isTaken).map((it) => it.key);
    setShown(taken);
    setFocused({ target: subjects.find((it) => !taken.includes(it.lecture.key))?.lecture.key, history: subjects.find((it) => taken.includes(it.lecture.key))?.lecture.key });
  }
  function pressSearch() {
    const at = since(opensAt.current);
    if (at < 0) return setOpened({ kind: "early" });
    if (searched) return process(BUSY_MS.search, () => load(attempts));
    const queue = { at, ...queueAt(at) };
    setSearch(queue);
    setOpened({ kind: "queue", queue });
    timer.current = setTimeout(() => {
      setOpened(null);
      process(BUSY_MS.open, () => { setSearched(true); load(attempts); });
    }, queue.seconds * 1000);
  }
  function stopQueue() {
    clearTimeout(timer.current);
    setOpened(null);
  }
  function openCode(subject: Subject, startedAt = since(opensAt.current)) {
    setOpened({ kind: "code", subject, startedAt, code: null });
    process(BUSY_MS.code, () => setOpened({ kind: "code", subject, startedAt, code: newCode() }));
  }
  function submitCode(typed: string) {
    if (opened?.kind !== "code") return;
    const { subject, startedAt, code } = opened;
    process(BUSY_MS.submit, () => setOpened({ kind: "confirm", subject, startedAt, matched: typed === code }));
  }
  function confirmApply() {
    if (opened?.kind !== "confirm") return;
    const { subject, startedAt, matched } = opened, at = since(opensAt.current);
    process(BUSY_MS.apply, () => {
      const outcome = judge(subject, at, matched, attempts), next = [...attempts, { key: subject.lecture.key, outcome, startedAt, endedAt: at }];
      setAttempts(next);
      setFinishedAt((before) => before ?? (isSettled(subjects, next) ? at : null));
      setOpened({ kind: "judged", outcome });
    });
  }
  function reload() {
    setOpened(null);
    process(BUSY_MS.reload, () => load(attempts));
  }
  function confirmDrop() {
    if (opened?.kind !== "drop") return;
    const { key } = opened.subject.lecture;
    process(BUSY_MS.drop, () => {
      const next = attempts.map((it) => (it.key === key && isTaken(it) ? { ...it, dropped: true } : it));
      setAttempts(next);
      setFinishedAt(null);
      setOpened(null);
      load(next);
    });
  }
  function openSeats(subject: Subject) {
    setOpened({ kind: "seats", subject, seats: null });
    process(BUSY_MS.seats, () => setOpened({ kind: "seats", subject, seats: seatsAt(subject, since(opensAt.current)) }));
  }
  function showResult() {
    if (search && finishedAt !== null) onFinish({ searchedAt: search.at, waited: search.seconds, finishedAt, attempts });
  }

  const isShown = (it: Subject) => shown.includes(it.lecture.key);
  return {
    now, searched, opened, busy, focused, setFocused,
    sessionLeft: Math.max(0, Math.floor(SESSION_SECONDS - (now - extendedAt))),
    targets: searched ? subjects.filter((it) => !isShown(it)) : [],
    history: subjects.filter(isShown),
    isFinished: finishedAt !== null,
    pressSearch, stopQueue, openCode, submitCode, confirmApply, reload, confirmDrop, openSeats, showResult,
    openDrop: (subject: Subject) => setOpened({ kind: "drop", subject }),
    close: () => setOpened(null),
  };
}
export type PracticeState = ReturnType<typeof usePractice>;
