"use client";

import Link from "next/link";
import { useState, type FormEvent } from "react";
import s from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { SectionFailed } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import { TimetableGrid } from "@/components/TimetableGrid";
import ui from "@/components/ui.module.css";
import { ApiError, receiveAcademic, withdrawAcademicConsent, type Academic, type Timetables } from "@/lib/api";
import { isRunning, thisTerm, type ThisTerm } from "@/lib/timetable";
import { toastError } from "@/lib/toast";
import a from "./academic.module.css";
import { CurrentGrades } from "./CurrentGrades";
import { GraduationPlanCard } from "./GraduationPlanCard";
import { GraduationProgress } from "./GraduationProgress";
import type { Loaded } from "./SummaryRows";

type Result = NonNullable<Academic["result"]>;

const grade = (value: number | null) => value?.toFixed(2) ?? "–";

/** 학사정보시스템의 내 성적과 이번 학기 시간표. 로그인할 때 서버가 받아 두고, 비밀번호를 확인하면 바로 받는다. part가 time이면 이번 학기 대표 시간표(없으면 학교 시간표), grades면 성적과 졸업 요건이다. */
export function AcademicSection({ part, timetables, found, failed, onChange }: { part: "time" | "grades"; timetables: Loaded<Timetables>; found: Academic | null; failed: string; onChange: (value: Academic) => void }) {
  // 받는 사이에 철회하면 서버가 받은 뒤 동의를 다시 남긴다. 둘 중 하나만 하게 막는다
  const [busy, setBusy] = useState<"receive" | "withdraw" | null>(null);
  const [asking, setAsking] = useState(false);
  async function withdraw() {
    setAsking(false);
    setBusy("withdraw");
    try {
      await withdrawAcademicConsent();
      onChange({ consented: false, result: null });
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 동의를 철회하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    }
    setBusy(null);
  }
  const current = part === "time" && timetables.value && (found || failed) ? thisTerm(timetables.value, found?.result ?? null) : null;
  return (
    <section>
      {current ? <Schedule current={current} />
        : part === "time" && timetables.failed ? <SectionFailed message={`시간표를 불러오지 못했어요. ${timetables.failed}`} />
        : part === "time" && !timetables.value ? null
        : found?.result ? <Record result={found.result} />
        : found ? (
          <>
            <p className={s.none}>학사정보시스템의 내 성적과 이번 학기 시간표, 졸업 요건을 여기에서 바로 볼 수 있어요.</p>
            {/* 철회하면 적던 비밀번호를 비운다 */}
            <ReceiveForm key={String(found.consented)} label={found.consented ? "성적 받기" : "동의하고 성적 받기"} busy={busy} onBusy={setBusy} onReceived={onChange} />
          </>
        )
        : failed ? <SectionFailed message={`성적과 시간표를 불러오지 못했어요. ${failed}`} /> : null}
      {found?.consented ? <p className={s.acts}><Button variant="link" disabled={busy !== null} onClick={() => setAsking(true)}>동의 철회하기</Button></p> : null}
      <Dialog open={asking} onClose={() => setAsking(false)} title="동의를 철회할까요?" actions={<>
        <Button onClick={() => setAsking(false)}>닫기</Button>
        <Button variant="danger" onClick={withdraw}>철회하기</Button>
      </>}>
        받아 둔 성적과 시간표, 졸업 요건을 모두 지우고, 앞으로 로그인할 때도 받지 않아요.
      </Dialog>
    </section>
  );
}

/** 본인이 받는 것인지 받을 때마다 비밀번호로 확인한다 */
function ReceiveForm({ label, busy, onBusy, onReceived }: { label: string; busy: "receive" | "withdraw" | null; onBusy: (value: "receive" | null) => void; onReceived: (value: Academic) => void }) {
  const [password, setPassword] = useState("");
  async function submit(e: FormEvent) {
    e.preventDefault();
    if (busy) return;
    if (!password) return toastError("포털 비밀번호를 입력해 주세요.");
    onBusy("receive");
    try {
      onReceived(await receiveAcademic(password));
      onBusy(null);
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 성적을 받지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setPassword("");
      onBusy(null);
    }
  }
  return (
    <form className={a.receive} noValidate onSubmit={submit}>
      <TextField label="포털 비밀번호" name="password" type="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} />
      <Button type="submit" variant="main" disabled={busy !== null}>{busy === "receive" ? "받는 중이에요" : label}</Button>
      <p className={a.note}>비밀번호는 암호화해서 보관하고, 학교에서 내 정보를 받을 때만 써요.</p>
    </form>
  );
}

function Schedule({ current: { term, courses } }: { current: ThisTerm }) {
  return (
    <>
      <p className={s.sub}>{term.year}년 {term.name}{courses.length ? `에 ${courses.reduce((sum, it) => sum + it.credits, 0)}학점을 들어요` : ""}</p>
      {courses.length ? <TimetableGrid courses={courses} showsNow={isRunning(term)} /> : <p className={s.none}>이번 학기에 듣는 강의가 없어요.</p>}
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
      <CurrentGrades />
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
