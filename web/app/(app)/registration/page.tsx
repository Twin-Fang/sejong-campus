"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { ApiError, getTimetables, searchLectures, type Lecture, type Term, type Timetable } from "@/lib/api";
import { isGeneral, toSubjects, type Result, type Subject } from "@/lib/registration";
import { Practice } from "./Practice";
import { ResultView } from "./ResultView";
import s from "./registration.module.css";

const PICK_COUNT = 5, MAJOR_COUNT = 3;
const STEPS = ["59초에서 00초가 되면 바로 검색을 눌러요", "대기 순서를 기다려요", "과목마다 신청을 누르고 코드 네 자리를 넣어요", "재조회해서 신청한 과목을 확인하고 결과를 봐요"];
type Picked = Pick<Timetable, "year" | "termCode" | "name" | "lectures">;

const shuffled = <T,>(items: readonly T[]) => items.map((it) => [Math.random(), it] as const).sort((a, b) => a[0] - b[0]).map(([, it]) => it);
// 같은 과목의 다른 분반은 하나만 남긴다
const distinct = (lectures: Lecture[]) => lectures.filter((it, i) => lectures.findIndex((other) => other.courseNumber === it.courseNumber) === i);

/** 수강신청 연습. 시간표나 내 학과의 강의로 실제와 같은 순서를 연습한다. 학교에는 아무것도 보내지 않는다. */
export default function RegistrationPage() {
  const [terms, setTerms] = useState<Term[] | null>(null);
  const [timetables, setTimetables] = useState<Timetable[]>([]);
  const [picked, setPicked] = useState<Picked | null>(null);
  const [subjects, setSubjects] = useState<Subject[] | null>(null);
  const [result, setResult] = useState<Result | null>(null);
  const [error, setError] = useState("");
  useEffect(() => {
    getTimetables().then((found) => {
      const usable = found.timetables.filter((it) => it.lectures.length);
      // 시간표 화면에서 넘어왔으면 주소의 #에 그 시간표가 적혀 있다
      const from = usable.find((it) => it.id === location.hash.slice(1)) ?? usable.at(0);
      setTerms(found.terms);
      setTimetables(usable);
      if (from) setPicked(from);
    }, (err) => setError(err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요."));
  }, []);

  if (error) return <LoadFailed title="연습할 강의를 불러오지 못했어요" desc={error} />;
  if (!terms) return (
    <div className={s.page} aria-busy="true">
      <BackLink className={`${s.back} hit`} />
      <h1>수강신청 연습</h1>
      <Waiting>
        <p className={s.about}><Skeleton /><Skeleton w="40%" /></p>
        <ol className={s.steps}>{STEPS.map((it) => <li key={it}>{it}</li>)}</ol>
        <h2>연습할 과목</h2>
        <p className={s.chips}><Skeleton w="88px" h="44px" /><Skeleton w="120px" h="44px" /></p>
        <ul className={s.list}>{THREE.map((i) => <li key={i}><span><b><Skeleton w="50%" /></b><small><Skeleton w="65%" /></small></span></li>)}</ul>
      </Waiting>
    </div>
  );

  async function pickRandom(term: Term) {
    try {
      const [mine, general] = await Promise.all([searchLectures(term, ""), searchLectures(term, "대양휴머니티칼리지")]);
      const majors = shuffled(distinct(mine.lectures.filter((it) => !isGeneral(it)))).slice(0, MAJOR_COUNT);
      const others = shuffled(distinct(general.lectures.filter(isGeneral))).slice(0, PICK_COUNT - majors.length);
      setPicked({ year: term.year, termCode: term.code, name: "무작위 과목", lectures: [...majors, ...others] });
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.");
    }
  }
  const start = () => { if (picked) { setResult(null); setSubjects(toSubjects(picked.lectures)); scrollTo(0, 0); } };

  if (subjects && result) return <div className={s.page}><ResultView subjects={subjects} result={result} onAgain={start} onLeave={() => { setSubjects(null); setResult(null); }} /></div>;
  if (subjects && picked) {
    const term = terms.find((it) => it.year === picked.year && it.code === picked.termCode);
    return <Practice subjects={subjects} year={picked.year} termName={term?.name ?? ""} onFinish={setResult} onStop={() => setSubjects(null)} />;
  }
  return (
    <div className={s.page}>
      <BackLink className={`${s.back} hit`} />
      <h1>수강신청 연습</h1>
      <p className={s.about}>실제 수강신청과 같은 순서로 미리 해 보세요. 연습이라 학교에는 신청되지 않아요.</p>
      <ol className={s.steps}>{STEPS.map((it) => <li key={it}>{it}</li>)}</ol>
      <h2>연습할 과목</h2>
      <p className={s.chips} role="group" aria-label="연습할 과목 고르기">
        {timetables.map((it) => <Chip key={it.id} selected={picked === it} onClick={() => setPicked(it)}>{it.name}</Chip>)}
        <Chip selected={picked?.name === "무작위 과목" && !timetables.some((it) => it === picked)} onClick={() => pickRandom(terms[0])}>무작위로 {PICK_COUNT}과목</Chip>
      </p>
      {picked ? (
        <ul className={s.list}>{picked.lectures.map((it) => <li key={it.key}><span><b>{it.name}</b><small>{it.category} · {it.credits}학점 · {it.section}분반</small></span></li>)}</ul>
      ) : <p className={s.note}>아직 짜 둔 시간표가 없어요. <Link href="/timetable">시간표를 짜면</Link> 그 과목으로 연습할 수 있어요.</p>}
      <p className={s.start}><Button variant="main" disabled={!picked?.lectures.length} onClick={start}>연습 시작하기</Button></p>
    </div>
  );
}
