"use client";

import { useEffect, useState, type FormEvent } from "react";
import s from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { TextField } from "@/components/TextField";
import { ApiError, getAcademic, receiveAcademic, withdrawAcademicConsent, type Academic, type CurrentCourse } from "@/lib/api";
import { toast } from "@/lib/toast";
import a from "./academic.module.css";
import { GraduationProgress } from "./GraduationProgress";

type Result = NonNullable<Academic["result"]>;

const WEEKDAYS = ["월", "화", "수", "목", "금"];
const grade = (value: number | null) => value?.toFixed(2) ?? "–";
const hours = (time: string) => { const [h, m] = time.split(":").map(Number); return h + m / 60; };
const receivedOn = (at: string) => new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", month: "long", day: "numeric" }).format(new Date(at));

/** 학사정보시스템의 내 성적과 이번 학기 시간표. 로그인할 때 서버가 받아 두고, 비밀번호를 확인하면 바로 받는다. 본인만 볼 수 있다. */
export function AcademicSection() {
  const [found, setFound] = useState<Academic | null>(null);
  const [failed, setFailed] = useState(false);
  const [busy, setBusy] = useState(false);
  const [removing, setRemoving] = useState(false);
  const [asking, setAsking] = useState(false);
  useEffect(() => {
    let alive = true;
    getAcademic().then((value) => { if (alive) setFound(value); }, () => { if (alive) setFailed(true); });
    return () => { alive = false; };
  }, []);

  async function withdraw() {
    if (busy) return;
    setBusy(true);
    try {
      await withdrawAcademicConsent();
      setFound({ consented: false, result: null });
    } catch (err) {
      toast(err instanceof ApiError ? err.message : "지금은 동의를 철회하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
      setRemoving(false);
    }
  }
  const received = (value: Academic) => { setFound(value); setAsking(false); };
  return (
    <section className={s.sec}>
      <h2>내 성적과 시간표</h2>
      {found?.result ? <Record result={found.result} />
        : found ? (
          <>
            <p className={s.none}>학사정보시스템의 내 성적과 이번 학기 시간표, 졸업 요건을 여기에서 바로 볼 수 있어요. 나만 볼 수 있어요.</p>
            <ReceiveForm label={found.consented ? "성적 받기" : "동의하고 성적 받기"} onReceived={received} />
          </>
        )
        : failed ? <p className={s.none}>지금은 성적과 시간표를 불러오지 못했어요. 잠시 뒤 다시 열어 주세요.</p> : null}
      {found?.result && asking ? <ReceiveForm label="새로 받기" onReceived={received} /> : null}
      {found?.consented ? (
        <p className={a.foot}>
          {found.result ? <span>{receivedOn(found.result.fetchedAt)}에 받았어요.</span> : null}
          <span>
            {found.result && !asking ? <Button variant="link" onClick={() => setAsking(true)}>새로 받기</Button> : null}
            <Button variant="link" onClick={() => setRemoving(true)}>동의 철회하기</Button>
          </span>
        </p>
      ) : null}
      <Dialog open={removing} onClose={() => setRemoving(false)} title="동의를 철회할까요?" actions={<>
        <Button onClick={() => setRemoving(false)}>닫기</Button>
        <Button variant="danger" onClick={withdraw}>철회하기</Button>
      </>}>
        받아 둔 성적과 시간표, 졸업 요건을 모두 지우고, 앞으로 로그인할 때도 받지 않아요.
      </Dialog>
    </section>
  );
}

/** 비밀번호를 저장하지 않아서 받을 때마다 확인한다 */
function ReceiveForm({ label, onReceived }: { label: string; onReceived: (value: Academic) => void }) {
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  async function submit(e: FormEvent) {
    e.preventDefault();
    if (busy) return;
    if (!password) return setError("포털 비밀번호를 입력해 주세요.");
    setBusy(true);
    setError("");
    try {
      onReceived(await receiveAcademic(password));
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "지금은 성적을 받지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setPassword("");
      setBusy(false);
    }
  }
  return (
    <form className={a.receive} noValidate onSubmit={submit}>
      <TextField label="포털 비밀번호" name="password" type="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} />
      <p className={a.error} role="alert">{error}</p>
      <Button type="submit" variant="main" disabled={busy}>{busy ? "받는 중이에요" : label}</Button>
      <p className={a.note}>비밀번호는 성적을 받는 데만 쓰고 저장하지 않아요.</p>
    </form>
  );
}

function Record({ result }: { result: Result }) {
  const { summary, semesters, currentTerm, currentCourses } = result;
  return (
    <>
      <dl className={s.nums}>
        <div><dt>평균 평점</dt><dd>{grade(summary.averageGrade)}</dd></div>
        <div><dt>취득 학점</dt><dd>{summary.earnedCredits ?? "–"}</dd></div>
        <div><dt>이번 학기 학점</dt><dd>{currentCourses.reduce((sum, it) => sum + it.credits, 0)}</dd></div>
      </dl>
      <p className={s.none}>전공 {summary.majorCredits ?? 0}학점, 교양 {summary.generalCredits ?? 0}학점을 땄어요. 전공 평점은 {grade(summary.majorAverageGrade)}점이에요.</p>
      <h3 className={a.title}>{currentTerm.year}년 {currentTerm.name} 시간표</h3>
      {currentCourses.length ? <Timetable courses={currentCourses} /> : <p className={s.none}>이번 학기에 듣는 강의가 없어요.</p>}
      <GraduationProgress graduation={result.graduation} />
      <h3 className={a.title}>학기별 성적</h3>
      {semesters.length ? semesters.map(({ term, averageGrade, credits, courses }) => (
        <details key={`${term.year}-${term.code}`} className={a.term}>
          <summary><b>{term.year}년 {term.name}</b><span>{credits}학점</span><strong>{grade(averageGrade)}</strong></summary>
          <ul>
            {courses.map((it) => (
              <li key={`${it.courseNumber}-${it.name}`}><span>{it.name}<small>{it.category} · {it.credits}학점</small></span><b>{it.grade}</b></li>
            ))}
          </ul>
        </details>
      )) : <p className={s.none}>아직 성적이 나온 학기가 없어요.</p>}
    </>
  );
}

function Timetable({ courses }: { courses: CurrentCourse[] }) {
  const lessons = courses.flatMap((course) => course.slots.map((slot) => ({ ...slot, name: course.name })));
  const unscheduled = courses.filter((it) => !it.slots.length);
  const days = [...WEEKDAYS, ...["토", "일"].filter((day) => lessons.some((it) => it.day === day))];
  const from = Math.floor(Math.min(9, ...lessons.map((it) => hours(it.start))));
  const to = Math.ceil(Math.max(from + 1, ...lessons.map((it) => hours(it.end))));
  const at = (hour: number) => `${((hour - from) / (to - from)) * 100}%`;
  return (
    <>
      {lessons.length ? (
        <div className={a.table} style={{ "--hours": to - from } as React.CSSProperties}>
          <div className={a.hours} aria-hidden="true">{Array.from({ length: to - from }, (_, i) => <span key={i} style={{ top: at(from + i) }}>{from + i}</span>)}</div>
          {days.map((day) => (
            <section key={day} aria-label={`${day}요일`}>
              <h4>{day}</h4>
              <ol>
                {lessons.filter((it) => it.day === day).sort((x, y) => hours(x.start) - hours(y.start)).map((it) => (
                  <li key={`${it.name}-${it.start}`} style={{ top: at(hours(it.start)), height: `calc(${at(from + hours(it.end) - hours(it.start))} - 2px)` }}>
                    <b>{it.name}</b><span className={a.time}>{it.start}부터 {it.end}까지</span>{it.room ? <small>{it.room}</small> : null}
                  </li>
                ))}
              </ol>
            </section>
          ))}
        </div>
      ) : null}
      {unscheduled.length ? <p className={s.none}>시간이 정해지지 않은 강의: {unscheduled.map((it) => it.name).join(", ")}</p> : null}
    </>
  );
}
