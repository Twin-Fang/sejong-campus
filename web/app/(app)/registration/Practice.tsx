"use client";

import { useEffect, useRef, useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { TextField } from "@/components/TextField";
import { clockText, COUNTDOWN_SECONDS, judge, newCode, queueAt, type Attempt, type Outcome, type Result, type Subject } from "@/lib/registration";
import s from "./registration.module.css";
import ui from "@/components/ui.module.css";

const TICK_MS = 100;
const since = (start: number) => (performance.now() - start) / 1000;
const MESSAGE: Record<Outcome, string> = {
  SUCCESS: "과목이 신청되었습니다. 수강신청내역을 재조회 하시겠습니까?",
  FULL: "수강 여석이 없습니다!",
  WRONG_CODE: "입력하신 코드가 일치하지 않습니다.",
  ALREADY: "이미 수강신청된 과목입니다!",
};
type Queue = { at: number; seconds: number; ahead: number };
type Step = { kind: "code"; subject: Subject; startedAt: number; code: string } | { kind: "confirm"; subject: Subject; startedAt: number; matched: boolean } | { kind: "done"; outcome: Outcome };

/** 연습 한 판. 열리기를 기다렸다가 검색, 대기, 신청을 차례로 한다. 모든 과목이 신청되거나 마감되면 끝난다. */
export function Practice({ subjects, onFinish, onStop }: { subjects: Subject[]; onFinish: (result: Result) => void; onStop: () => void }) {
  // 열리는 때. 화면이 뜬 뒤에 정한다
  const opensAt = useRef(0);
  const [now, setNow] = useState(-COUNTDOWN_SECONDS); // 열린 때부터의 초. 열리기 전에는 음수다
  const [early, setEarly] = useState(false);
  const [search, setSearch] = useState<Queue | null>(null);
  const [step, setStep] = useState<Step | null>(null);
  const [typed, setTyped] = useState("");
  const [attempts, setAttempts] = useState<Attempt[]>([]);
  const [shown, setShown] = useState<string[]>([]); // 재조회해서 내역에 보이는 과목
  const [queue, setQueue] = useState<Queue | null>(null); // 지금 서 있거나 마지막으로 선 줄. 검색할 때와 재조회할 때 선다
  const refreshTimer = useRef<ReturnType<typeof setTimeout>>(undefined);
  const [refreshed, setRefreshed] = useState(0);
  useEffect(() => {
    opensAt.current = performance.now() + COUNTDOWN_SECONDS * 1000;
    const timer = setInterval(() => setNow(since(opensAt.current)), TICK_MS);
    return () => { clearInterval(timer); clearTimeout(refreshTimer.current); };
  }, []);

  const waiting = !!queue && now < queue.at + queue.seconds;
  const taken = attempts.filter((it) => it.outcome === "SUCCESS").map((it) => it.key);
  const settled = (list: Attempt[]) => subjects.every(({ lecture }) => list.some((it) => it.key === lecture.key && (it.outcome === "SUCCESS" || it.outcome === "FULL")));

  function pressSearch() {
    const at = since(opensAt.current);
    if (at < 0) return setEarly(true);
    setEarly(false);
    const line = { at, ...queueAt(at) };
    setSearch(line);
    setQueue(line);
  }
  function apply(subject: Subject) {
    setTyped("");
    setStep({ kind: "code", subject, startedAt: since(opensAt.current), code: newCode() });
  }
  function submitCode() {
    if (step?.kind === "code" && typed) setStep({ kind: "confirm", subject: step.subject, startedAt: step.startedAt, matched: typed === step.code });
  }
  function confirm() {
    if (step?.kind !== "confirm") return;
    const at = since(opensAt.current), outcome = judge(step.subject, at, step.matched, attempts);
    setAttempts((list) => [...list, { key: step.subject.lecture.key, outcome, startedAt: step.startedAt, endedAt: at }]);
    setStep({ kind: "done", outcome });
  }
  function finish(refreshed: number) {
    if (search && settled(attempts)) onFinish({ searchedAt: search.at, waited: search.seconds, refreshed, finishedAt: since(opensAt.current), attempts });
  }
  // 재조회하면 처음과 같은 시간만큼 접속대기를 다시 한다. 올클의 연습과 같다
  function refresh() {
    if (!search) return;
    const total = refreshed + search.seconds;
    setQueue({ ...search, at: since(opensAt.current) });
    setRefreshed(total);
    setShown(taken);
    refreshTimer.current = setTimeout(() => finish(total), search.seconds * 1000);
  }
  // 재조회를 취소하면 바로 이어 가지만 내역에는 보이지 않는다
  function close(again: boolean) {
    setStep(null);
    if (again) return refresh();
    finish(refreshed);
  }
  const credits = subjects.filter((it) => shown.includes(it.lecture.key)).reduce((sum, it) => sum + it.lecture.credits, 0);
  return (
    <>
      <p className={ui.state} data-on="">연습 중 · 학교에는 신청되지 않아요</p>
      <h1 className={s.clock} role="timer">{clockText(now)}</h1>
      {!search ? (
        <>
          <p className={s.about}>{early && now < 0 ? "아직 수강신청 기간이 아니에요. 열린 뒤에 다시 눌러 주세요." : "10:00:00이 되면 바로 검색을 누르세요."}</p>
          <p className={s.start}><Button variant="main" onClick={pressSearch}>검색</Button></p>
        </>
      ) : waiting ? (
        <section className={s.queue} role="status">
          <h2>서비스 접속대기 중입니다</h2>
          <p>예상대기시간 <b>{Math.max(1, Math.ceil(queue.at + queue.seconds - now))}초</b></p>
          <p>앞에 <b>{Math.max(0, Math.round(queue.ahead * (1 - (now - queue.at) / queue.seconds))).toLocaleString("ko-KR")}명</b>이 있어요</p>
        </section>
      ) : (
        <>
          <h2>수강 대상 교과목</h2>
          <ul className={s.list}>
            {subjects.map((it) => {
              const full = attempts.some((a) => a.key === it.lecture.key && a.outcome === "FULL");
              return (
                <li key={it.lecture.key}>
                  <span><b>{it.lecture.name}</b><small>{it.lecture.category} · {it.lecture.credits}학점 · {it.lecture.section}분반</small></span>
                  {full ? <em>마감</em> : <Button onClick={() => apply(it)} aria-label={`${it.lecture.name} 신청`}>신청</Button>}
                </li>
              );
            })}
          </ul>
          <h2 className={s.history}>수강신청 내역 <span>{shown.length}과목 {credits}학점</span></h2>
          {shown.length ? <ul className={s.list}>{subjects.filter((it) => shown.includes(it.lecture.key)).map((it) => <li key={it.lecture.key}><b>{it.lecture.name}</b></li>)}</ul> : <p className={s.note}>신청한 과목이 여기에 보여요.</p>}
          {taken.length > shown.length ? <p className={s.note}><Button onClick={refresh}>재조회</Button> 모두 신청한 뒤에 재조회하면 내역을 확인할 수 있어요.</p> : null}
        </>
      )}
      <p className={s.acts}><Button variant="link" onClick={onStop}>그만하기</Button></p>
      <Dialog open={step?.kind === "code"} onClose={() => setStep((it) => (it?.kind === "code" ? null : it))} title="매크로방지 코드입력" actions={<>
        <Button onClick={() => setStep(null)}>닫기</Button>
        <Button variant="danger" onClick={submitCode}>코드입력</Button>
      </>}>
        <span className={s.code} aria-label="생성된 코드">{step?.kind === "code" ? step.code : ""}</span>
        {step?.kind === "code" ? <TextField autoFocus label="생성된 코드 입력" inputMode="numeric" autoComplete="off" maxLength={4} value={typed} onChange={(e) => setTyped(e.target.value.replace(/\D/g, ""))} onKeyDown={(e) => { if (e.key === "Enter") e.preventDefault(); }} /> : null}
      </Dialog>
      <Dialog open={step?.kind === "confirm"} onClose={() => setStep((it) => (it?.kind === "confirm" ? null : it))} title="선택한 과목을 수강신청 하시겠습니까?" actions={<>
        <Button onClick={() => setStep(null)}>취소</Button>
        <Button variant="danger" onClick={confirm}>확인</Button>
      </>}>
        교과목명: {step?.kind === "confirm" ? step.subject.lecture.name : ""}
      </Dialog>
      <Dialog open={step?.kind === "done"} onClose={() => { if (step?.kind === "done") close(false); }} title={step?.kind === "done" ? MESSAGE[step.outcome] : ""} actions={step?.kind === "done" && step.outcome === "SUCCESS" ? <>
        <Button onClick={() => close(false)}>취소</Button>
        <Button variant="danger" onClick={() => close(true)}>확인</Button>
      </> : <Button variant="danger" onClick={() => close(false)}>확인</Button>}>
        {step?.kind === "done" && step.outcome === "SUCCESS" ? "확인을 누르면 접속대기를 다시 해야 해요. 취소하면 바로 다음 과목을 신청할 수 있어요." : null}
      </Dialog>
    </>
  );
}
