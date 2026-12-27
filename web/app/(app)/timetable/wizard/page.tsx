"use client";

import { useRouter } from "next/navigation";
import { useEffect, useRef, useState, type FormEvent } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Skeleton, THREE } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { TimetableGrid } from "@/components/TimetableGrid";
import { ApiError, createTimetable, getTimetables, planTimetables, readWizardWish, searchLectures, startWizard, type Term, type WizardCondition, type WizardCourse, type WizardPlan, type WizardStart } from "@/lib/api";
import { OPEN_TERMS } from "@/lib/timetable";
import { toast, toastError } from "@/lib/toast";
import { DAYS, isLunch, START, toChips, withLunch } from "@/lib/wizard";
import s from "./wizard.module.css";

const messageOf = (err: unknown, otherwise: string) => (err instanceof ApiError ? err.message : otherwise);
const LATER = "잠시 뒤 다시 시도해 주세요.";
const FIRST_SUGGESTIONS = 5;
const CREDITS: [number, number][] = [[9, 12], [12, 15], [15, 18], [18, 21]];

/** 시간표 마법사. 원하는 것을 글로 적거나 칩으로 고르면 겹치지 않는 시간표를 만들고, 결과를 보면서 다시 고친다. */
export default function WizardPage() {
  const router = useRouter();
  const [terms, setTerms] = useState<Term[]>([]);
  const [term, setTerm] = useState<Term | null>(null);
  const [start, setStart] = useState<WizardStart | null>(null);
  const [error, setError] = useState("");
  const [picked, setPicked] = useState<WizardCourse[]>([]);
  const [offers, setOffers] = useState<WizardCourse[]>([]);
  const [fill, setFill] = useState(false);
  const [condition, setCondition] = useState<WizardCondition>(START);
  const [text, setText] = useState("");
  const [notes, setNotes] = useState<string[]>([]);
  const [plans, setPlans] = useState<WizardPlan[] | null>(null);
  const [problems, setProblems] = useState<string[]>([]);
  const [at, setAt] = useState(0);
  const [busy, setBusy] = useState<"" | "wish" | "plan" | "save">("");
  const [allOffers, setAllOffers] = useState(false);
  const top = useRef<HTMLHeadingElement>(null);

  useEffect(() => {
    // 다음 학기가 먼저 온다. 시간표 짜기에서 고른 학기를 주소로 받는다
    getTimetables().then((found) => {
      const asked = new URLSearchParams(location.search).get("term");
      const open = found.terms.slice(0, OPEN_TERMS);
      setTerms(open);
      setTerm(open.find((it) => `${it.year}-${it.code}` === asked) ?? open[0]);
    }, (err) => setError(messageOf(err, LATER)));
  }, []);
  useEffect(() => {
    if (!term) return;
    let alive = true;
    startWizard(term).then((found) => {
      if (!alive) return;
      setStart(found); setPicked(found.required); setOffers(found.suggested); setFill(found.verified); setPlans(null); setProblems([]);
    }, (err) => { if (alive) setError(messageOf(err, LATER)); });
    return () => { alive = false; };
  }, [term]);

  if (error) return <LoadFailed title="시간표 마법사를 열지 못했어요" desc={error} />;
  if (!term || !start) return (
    <div className={s.page} aria-busy="true">
      <header>
        <BackLink className={s.back} />
        <h1>어떤 시간표를 원해요?</h1>
        <p className={s.about} role="status">들을 과목을 찾고 있어요.</p>
      </header>
      <div className={s.main} inert>
        <div className={s.wish}><Skeleton h="136px" style={{ opacity: .6 }} /></div>
        <h2>조건</h2>
        <p className={s.chips}>{[...THREE, 3, 4].map((i) => <Skeleton key={i} w={i % 2 ? "132px" : "108px"} h="44px" />)}</p>
      </div>
      <section className={s.side} inert>
        <h2><Skeleton w="7em" /></h2>
        <p className={s.about}><Skeleton w="85%" /></p>
        <ul className={s.list}>{[...THREE, 3].map((i) => <li key={i}><span><b><Skeleton w="50%" /></b><small><Skeleton w="70%" /></small></span><Skeleton w="60px" h="44px" /></li>)}</ul>
      </section>
    </div>
  );

  async function make(courses: WizardCourse[], next: WizardCondition, rest = offers) {
    setBusy("plan");
    try {
      const found = await planTimetables(term!, courses.map((it) => it.courseNumber), fill ? rest.map((it) => it.courseNumber) : [], next);
      setPlans(found.plans); setProblems(found.problems); setAt(0);
      requestAnimationFrame(() => top.current?.focus());
    } catch (err) {
      toastError(messageOf(err, `지금은 시간표를 만들지 못했어요. ${LATER}`));
    } finally {
      setBusy("");
    }
  }
  async function readWish(e: FormEvent) {
    e.preventDefault();
    if (!text.trim() || busy) return;
    setBusy("wish");
    try {
      const wish = await readWizardWish(term!, text.trim(), condition, start!.price);
      const has = new Set(picked.map((it) => it.courseNumber));
      const courses = [...picked, ...wish.add.filter((it) => !has.has(it.courseNumber))].filter((it) => !wish.remove.includes(it.courseNumber));
      const rest = offers.filter((it) => !wish.remove.includes(it.courseNumber));
      setCondition(wish.condition); setPicked(courses); setOffers(rest); setNotes(wish.unsupported); setText("");
      if (plans) await make(courses, wish.condition, rest);
    } catch (err) {
      toastError(messageOf(err, `지금은 글을 읽지 못했어요. ${LATER}`));
      // 고른 과목과 조건은 두고 가격만 다시 받는다
      if (err instanceof ApiError && err.reason === "CREDIT_PRICE_CHANGED") {
        const { price } = await startWizard(term!).catch(() => start!);
        setStart((now) => now && { ...now, price });
      }
    } finally {
      setBusy("");
    }
  }
  const change = (next: WizardCondition) => { setCondition(next); if (plans) void make(picked, next); };
  const pick = (it: WizardCourse) => { setPicked((now) => [...now, it]); setOffers((now) => now.filter((row) => row !== it)); };
  const drop = (it: WizardCourse) => { setPicked((now) => now.filter((row) => row !== it)); setOffers((now) => [it, ...now]); };
  async function save(plan: WizardPlan) {
    setBusy("save");
    try {
      const { timetables } = await getTimetables();
      const names = timetables.filter((it) => it.year === term!.year && it.termCode === term!.code).map((it) => it.name);
      const name = Array.from({ length: names.length + 1 }, (_, i) => `마법사 ${i + 1}`).find((it) => !names.includes(it))!;
      const saved = await createTimetable({ year: term!.year, termCode: term!.code, name, lectureKeys: plan.lectures.map((it) => it.key) });
      toast(`'${name}'으로 저장했어요.`);
      router.push(`/timetable?term=${term!.year}-${term!.code}&id=${saved.id}`);
    } catch (err) {
      toastError(messageOf(err, `지금은 시간표를 저장하지 못했어요. ${LATER}`));
      setBusy("");
    }
  }

  const wishForm = (
    <form className={s.wish} onSubmit={readWish}>
      <label htmlFor="wish">{plans ? "바꾸고 싶은 것을 적어 보세요" : "원하는 것을 편하게 적어 보세요"}</label>
      <textarea id="wish" rows={plans ? 2 : 3} maxLength={300} value={text} onChange={(e) => setText(e.target.value)}
        placeholder={plans ? "수요일은 5시 전에 끝나게 해 줘" : "금요일은 비우고 아침 수업은 싫어. 16학점 정도로 짜 줘"} />
      <p><span>{start.price} 크레딧</span><Button type="submit" disabled={!text.trim() || !!busy}>{busy === "wish" ? "읽고 있어요" : "조건으로 바꾸기"}</Button></p>
    </form>
  );
  const chips = (
    <section className={s.block} aria-labelledby="conditions">
      <h2 id="conditions">조건</h2>
      <p className={s.about}>누르면 추가되고, 다시 누르면 빠져요.</p>
      <p className={s.chips}>
        {toChips(condition).map((it) => <button key={it.label} type="button" className={s.on} disabled={!!busy} aria-label={`${it.label} 조건 빼기`} onClick={() => change(it.without)}>{it.label}<span aria-hidden="true">×</span></button>)}
        {DAYS.filter((day) => !condition.freeDays.includes(day)).map((day) => <Chip key={day} disabled={!!busy} onClick={() => change({ ...condition, freeDays: [...condition.freeDays, day] })}>{day}요일 비우기</Chip>)}
        {condition.startAfter ? null : <Chip disabled={!!busy} onClick={() => change({ ...condition, startAfter: "10:00" })}>10시 이후 시작</Chip>}
        {condition.blocks.some(isLunch) ? null : <Chip disabled={!!busy} onClick={() => change(withLunch(condition))}>점심시간 비우기</Chip>}
        {condition.avoidBackToBack ? null : <Chip disabled={!!busy} onClick={() => change({ ...condition, avoidBackToBack: true })}>연강 줄이기</Chip>}
        {condition.excludeOnline ? null : <Chip disabled={!!busy} onClick={() => change({ ...condition, excludeOnline: true })}>온라인 강의 빼기</Chip>}
      </p>
      <label className={s.credits}>학점
        <select value={`${condition.minCredits}-${condition.maxCredits}`} disabled={!!busy} onChange={(e) => { const [minCredits, maxCredits] = e.target.value.split("-").map(Number); change({ ...condition, minCredits, maxCredits }); }}>
          {[...CREDITS, [condition.minCredits, condition.maxCredits]].filter(([a, b], i, all) => all.findIndex(([x, y]) => x === a && y === b) === i).map(([a, b]) => <option key={`${a}-${b}`} value={`${a}-${b}`}>{a}~{b}학점</option>)}
        </select>
      </label>
      {notes.length ? <ul className={s.notes} role="status">{notes.map((it) => <li key={it}>{it}</li>)}</ul> : null}
    </section>
  );
  const plan = plans?.[at];

  if (plans) return (
    <div className={s.page}>
      <header>
        <button type="button" className={s.again} onClick={() => setPlans(null)}>과목 다시 고르기</button>
        <h1 ref={top} tabIndex={-1}>{plan ? plan.title : "이 조건으로는 만들 수 없어요"}</h1>
        {plan ? <p className={s.about}>{plan.description}</p> : <ul className={s.problems}>{problems.map((it) => <li key={it}>{it}</li>)}</ul>}
      </header>
      {plan ? (
        <section className={s.result} aria-label="만든 시간표" aria-busy={busy === "plan"}>
          <p className={s.pager}>
            <Button disabled={at === 0} onClick={() => setAt(at - 1)} aria-label="이전 시간표">이전</Button>
            <b aria-live="polite">{at + 1} / {plans.length}</b>
            <Button disabled={at === plans.length - 1} onClick={() => setAt(at + 1)} aria-label="다음 시간표">다음</Button>
          </p>
          <TimetableGrid courses={plan.lectures.map((it) => ({ name: it.name, slots: it.slots.map((slot) => ({ ...slot, room: it.room || null })) }))} />
          <dl className={s.facts}>
            <div><dt>학점</dt><dd>{plan.credits}</dd></div>
            <div><dt>과목</dt><dd>{plan.lectures.length}</dd></div>
            <div><dt>가장 이른 수업</dt><dd>{plan.firstClass ?? "없음"}</dd></div>
            <div><dt>강의평</dt><dd>{plan.rating ? plan.rating.toFixed(1) : "없음"}</dd></div>
          </dl>
          <ul className={s.list} aria-label="넣은 강의">
            {plan.lectures.map((it) => <li key={it.key}><span><b>{it.name}</b><small>{it.credits}학점 · {it.section}분반 · {it.instructor || "교수 미정"}</small></span></li>)}
          </ul>
        </section>
      ) : null}
      <div className={s.side}>
        {chips}
        {wishForm}
        <p className={s.foot}>결과는 참고용이에요. 수강신청 전에 졸업 요건을 학과 사무실에 확인해 주세요.</p>
      </div>
      {plan ? <div className={s.bar}><Button variant="main" disabled={!!busy} onClick={() => save(plan)}>{busy === "save" ? "저장하고 있어요" : "이 시간표 저장하기"}</Button></div> : null}
    </div>
  );

  return (
    <div className={s.page}>
      <header>
        <BackLink className={s.back} />
        <h1>어떤 시간표를 원해요?</h1>
        <p className={s.chips} role="group" aria-label="학기">
          {terms.map((it) => <Chip key={`${it.year}-${it.code}`} selected={it === term} onClick={() => { if (it !== term) { setStart(null); setTerm(it); } }}>{it.year}년 {it.name}</Chip>)}
        </p>
        {start.scheduled ? null : <p className={s.warn}>아직 시간이 정해지지 않은 강의가 많아요. 학교가 시간을 올리면 이 학기 시간표를 만들 수 있어요.</p>}
      </header>
      <div className={s.main}>
        {wishForm}
        {chips}
      </div>
      <section className={s.side} aria-labelledby="courses">
        <h2 id="courses">넣을 과목 {picked.length}개</h2>
        <p className={s.about}>{start.verified ? "학교 성적을 보고 아직 듣지 않은 필수과목을 골랐어요."
          : start.known ? `수강편람에서 ${start.grade}학년이 듣는 필수과목을 골랐어요. 이미 들은 과목은 빼 주세요.` : "내 학과의 전공필수 과목을 골랐어요. 이미 들은 과목은 빼 주세요."}</p>
        {picked.length ? <CourseList courses={picked} action="빼기" onAct={drop} /> : <p className={s.warn}>아래에서 듣고 싶은 과목을 넣어 보세요.</p>}
        <label className={s.fill}><input type="checkbox" checked={fill} onChange={(e) => setFill(e.target.checked)} />남는 학점은 추천 과목으로 채우기</label>
        {offers.length ? <>
          <h2>이번에 들으면 좋아요</h2>
          <CourseList courses={allOffers ? offers : offers.slice(0, FIRST_SUGGESTIONS)} action="넣기" onAct={pick} />
          {!allOffers && offers.length > FIRST_SUGGESTIONS ? <Button variant="link" onClick={() => setAllOffers(true)}>{offers.length - FIRST_SUGGESTIONS}개 더 보기</Button> : null}
        </> : null}
        <CourseSearch key={`${term.year}-${term.code}`} term={term} chosen={picked} onPick={pick} />
      </section>
      <div className={s.bar}><Button variant="main" disabled={!!busy || (!picked.length && !fill)} onClick={() => make(picked, condition)}>{busy === "plan" ? "만들고 있어요" : "시간표 만들기"}</Button></div>
    </div>
  );
}

function CourseList({ courses, action, onAct }: { courses: WizardCourse[]; action: string; onAct: (it: WizardCourse) => void }) {
  return (
    <ul className={s.list}>
      {courses.map((it) => <li key={it.courseNumber}><span><b>{it.name}</b><small>{it.credits}학점 · {it.reason}</small></span><Button onClick={() => onAct(it)} aria-label={`${it.name} ${action}`}>{action}</Button></li>)}
    </ul>
  );
}

/** 추천에 없는 과목을 이름으로 찾아 넣는다. 분반은 마법사가 고르므로 같은 과목은 한 번만 보인다. */
function CourseSearch({ term, chosen, onPick }: { term: Term; chosen: WizardCourse[]; onPick: (it: WizardCourse) => void }) {
  const [query, setQuery] = useState("");
  const [found, setFound] = useState<WizardCourse[] | null>(null);
  async function search(e: FormEvent) {
    e.preventDefault();
    if (!query.trim()) return;
    try {
      const { lectures } = await searchLectures(term, query);
      setFound([...new Map(lectures.map((it) => [it.courseNumber, { courseNumber: it.courseNumber, name: it.name, credits: it.credits, category: it.category, reason: `${it.category} · ${it.department}` }])).values()]);
    } catch (err) {
      toastError(messageOf(err, `지금은 과목을 찾지 못했어요. ${LATER}`));
    }
  }
  const rows = found?.filter((it) => !chosen.some((row) => row.courseNumber === it.courseNumber)).slice(0, 8);
  return (
    <form className={s.find} role="search" onSubmit={search}>
      <label htmlFor="course">직접 더하기</label>
      <p><input id="course" type="search" placeholder="과목 이름" value={query} onChange={(e) => setQuery(e.target.value)} /><Button type="submit">찾기</Button></p>
      {rows ? rows.length ? <CourseList courses={rows} action="넣기" onAct={onPick} /> : <p role="status">맞는 과목을 찾지 못했어요. 다른 말로 찾아보세요.</p> : null}
    </form>
  );
}
