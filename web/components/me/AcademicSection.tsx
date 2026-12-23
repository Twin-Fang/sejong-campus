"use client";

import Link from "next/link";
import { useState, type FormEvent } from "react";
import s from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { TextField } from "@/components/TextField";
import { TimetableGrid } from "@/components/TimetableGrid";
import ui from "@/components/ui.module.css";
import { ApiError, receiveAcademic, type Academic } from "@/lib/api";
import a from "./academic.module.css";
import { GraduationPlanCard } from "./GraduationPlanCard";
import { GraduationProgress } from "./GraduationProgress";

type Result = NonNullable<Academic["result"]>;

const grade = (value: number | null) => value?.toFixed(2) ?? "–";

/** 학사정보시스템의 내 성적과 이번 학기 시간표. 로그인할 때 서버가 받아 두고, 비밀번호를 확인하면 바로 받는다. 본인만 볼 수 있다. part가 time이면 시간표, grades면 성적과 졸업 요건이다. */
export function AcademicSection({ part, found, failed, onChange }: { part: "time" | "grades"; found: Academic | null; failed: boolean; onChange: (value: Academic) => void }) {
  return (
    <section>
      {found?.result ? (part === "time" ? <Schedule result={found.result} /> : <Record result={found.result} />)
        : found ? (
          <>
            <p className={s.none}>학사정보시스템의 내 성적과 이번 학기 시간표, 졸업 요건을 여기에서 바로 볼 수 있어요. 나만 볼 수 있어요.</p>
            <ReceiveForm label={found.consented ? "성적 받기" : "동의하고 성적 받기"} onReceived={onChange} />
          </>
        )
        : failed ? <p className={s.none}>지금은 성적과 시간표를 불러오지 못했어요. 잠시 뒤 다시 열어 주세요.</p> : null}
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

function Schedule({ result: { currentTerm, currentCourses } }: { result: Result }) {
  return (
    <>
      <p className={s.sub}>{currentTerm.year}년 {currentTerm.name}{currentCourses.length ? `에 ${currentCourses.reduce((sum, it) => sum + it.credits, 0)}학점을 들어요` : ""}</p>
      {currentCourses.length ? <TimetableGrid courses={currentCourses} /> : <p className={s.none}>이번 학기에 듣는 강의가 없어요.</p>}
      <p className={a.next}><Link href="/timetable" className={`${ui.btn} ${ui.main}`}>다음 학기 시간표 짜기</Link></p>
    </>
  );
}

function Record({ result }: { result: Result }) {
  const { summary, semesters } = result;
  return (
    <>
      {result.graduation ? <GraduationPlanCard /> : null}
      <GraduationProgress graduation={result.graduation} />
      <h2 className={a.title}>성적</h2>
      <dl className={s.nums}>
        <div><dt>평균 평점</dt><dd>{grade(summary.averageGrade)}</dd></div>
        <div><dt>취득 학점</dt><dd>{summary.earnedCredits ?? "–"}</dd></div>
      </dl>
      <p className={s.none}>전공 {summary.majorCredits ?? 0}학점, 교양 {summary.generalCredits ?? 0}학점을 땄어요. 전공 평점은 {grade(summary.majorAverageGrade)}점이에요.</p>
      <h3 className={a.subtitle}>학기별 성적</h3>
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
