"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import chat from "@/components/chat/chat.module.css";
import { SchoolConnect } from "@/components/classroom/SchoolConnect";
import { Sheet } from "@/components/community/Sheet";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import { TimetableGrid } from "@/components/TimetableGrid";
import { ApiError, createTimetable, deleteTimetable, getTimetables, importTimetables, SCHOOL_LOGIN_REQUIRED, setMainTimetable, updateTimetable, type Lecture, type Term, type Timetable } from "@/lib/api";
import { LESSON_FIELDS, notesOf, useLessonFields } from "@/lib/lessonFields";
import { isRunning, OPEN_TERMS, timeText, withMain, withoutTimetable } from "@/lib/timetable";
import { toast, toastError } from "@/lib/toast";
import { LectureSearch } from "./LectureSearch";
import { TimetablePicker } from "./TimetablePicker";
import s from "./timetable.module.css";

const messageOf = (err: unknown, otherwise: string) => (err instanceof ApiError ? err.message : otherwise);

/** 시간표 짜기. 학기를 고르고 개설 강의를 찾아 넣는다. 넣고 뺄 때마다 바로 저장된다. */
export default function TimetablePage() {
  const [terms, setTerms] = useState<Term[] | null>(null);
  const [all, setAll] = useState<Timetable[]>([]);
  const [term, setTerm] = useState<Term | null>(null);
  const [pickedId, setPickedId] = useState<string | null>(null);
  const [error, setError] = useState("");
  const [asked, setAsked] = useState(""); // 졸업 요건의 필수과목에서 넘어오면 주소에 찾을 과목이 있다
  const [busy, setBusy] = useState(false);
  const [naming, setNaming] = useState<string | null>(null);
  const [removing, setRemoving] = useState(false);
  const [choosing, setChoosing] = useState(false);
  const [finding, setFinding] = useState(false);
  const [menu, setMenu] = useState<"actions" | "fields" | null>(null);
  const { fields, toggle } = useLessonFields();
  const [preview, setPreview] = useState<Lecture | null>(null);
  const [importing, setImporting] = useState(false);
  const [disconnected, setDisconnected] = useState(false);
  const [viewed, setViewed] = useState<Lecture | null>(null);
  useEffect(() => {
    getTimetables().then((found) => {
      const params = new URLSearchParams(location.search);
      setAsked(params.get("q") ?? "");
      setFinding(!!params.get("q"));
      setTerms(found.terms);
      // 마법사에서 저장하고 오면 그 학기의 그 시간표를 연다
      setTerm(found.terms.find((it) => `${it.year}-${it.code}` === params.get("term")) ?? found.terms[0]);
      setPickedId(params.get("id"));
      setAll(found.timetables);
    }, (err) => setError(messageOf(err, "잠시 뒤 다시 시도해 주세요.")));
  }, []);

  async function bringTaken() {
    if (importing) return;
    setImporting(true);
    try {
      const found = await importTimetables();
      const fresh = found.timetables.filter((it) => !all.some((row) => row.id === it.id));
      setTerms(found.terms);
      setAll(found.timetables);
      // 가져온 것 가운데 가장 최근 학기를 연다. 학기는 새로 받은 목록의 것으로 바꿔야 고른 학기로 보인다
      const newest = found.terms.find((of) => fresh.some((it) => it.year === of.year && it.termCode === of.code));
      setTerm((now) => newest ?? found.terms.find((of) => of.year === now?.year && of.code === now.code) ?? found.terms[0]);
      if (newest) setPickedId(fresh.find((it) => it.year === newest.year && it.termCode === newest.code)!.id);
      setFinding(false);
      setChoosing(false);
      toast(fresh.length ? `들은 시간표 ${fresh.length}개를 가져왔어요` : "들은 시간표를 이미 모두 가져왔어요");
    } catch (err) {
      if (err instanceof ApiError && err.reason === SCHOOL_LOGIN_REQUIRED) {
        setChoosing(false);
        setDisconnected(true);
      } else toastError(messageOf(err, "지금은 시간표를 가져오지 못했어요. 잠시 뒤 다시 시도해 주세요."));
    } finally {
      setImporting(false);
    }
  }

  if (error) return <LoadFailed title="시간표를 불러오지 못했어요" desc={error} />;
  if (disconnected) return <SchoolConnect head={<BackLink className={`${s.back} hit`} />} onConnected={() => { setDisconnected(false); void bringTaken(); }} />;
  if (!terms || !term) return (
    <div className={s.page} aria-busy="true">
      <header>
        <BackLink className={`${s.back} hit`} />
        <p className={s.top}><span className={s.picker}><small><Skeleton w="7em" /></small><b><Skeleton w="6em" /></b></span><span className={s.sum}><Skeleton w="6em" /></span></p>
      </header>
      <section className={s.mine}><Waiting><TimetableGrid courses={[]} /><Skeleton h="76px" radius="16" style={{ marginTop: 16 }} /></Waiting></section>
      <section className={s.search} style={{ height: "auto" }} inert>
        <Skeleton h="52px" />
        <ul className={s.courses}>{[...THREE, 3, 4, 5].map((i) => <li key={i}><div className={s.course}><span><b><Skeleton w="60%" /></b><small><Skeleton w="40%" /></small></span></div></li>)}</ul>
      </section>
    </div>
  );
  const mine = all.filter((it) => it.year === term.year && it.termCode === term.code);
  const picked = mine.find((it) => it.id === pickedId) ?? mine.find((it) => it.main) ?? null;
  const lectures = picked?.lectures ?? [];
  const isPast = terms.indexOf(term) >= OPEN_TERMS;
  const unscheduled = lectures.filter((it) => !it.slots.length);
  const isEmpty = !lectures.length && !isPast;
  const toCourse = (it: Lecture) => ({ name: it.name, notes: notesOf(it, fields), slots: it.slots.map((slot) => ({ ...slot, room: null })) });
  const wizardHref = `/timetable/wizard?term=${term.year}-${term.code}`;
  const find = () => { setFinding(true); scrollTo({ top: 0 }); };
  const credits = lectures.reduce((sum, it) => sum + it.credits, 0);

  async function run(action: () => Promise<void>, otherwise: string) {
    if (busy) return;
    setBusy(true);
    try {
      await action();
    } catch (err) {
      toastError(messageOf(err, otherwise));
    } finally {
      setBusy(false);
    }
  }
  const nextName = (of: Term) => {
    const names = all.filter((it) => it.year === of.year && it.termCode === of.code).map((it) => it.name);
    return Array.from({ length: names.length + 1 }, (_, i) => `시간표 ${i + 1}`).find((name) => !names.includes(name))!;
  };
  const create = (of: Term, keys: string[]) => run(async () => {
    const made = await createTimetable({ year: of.year, termCode: of.code, name: nextName(of), lectureKeys: keys });
    setAll((now) => [...now, made]);
    setTerm(of);
    setPickedId(made.id);
  }, "지금은 시간표를 만들지 못했어요. 잠시 뒤 다시 시도해 주세요.");
  const save = (it: Timetable, name: string, keys: string[]) => run(async () => {
    const saved = await updateTimetable(it.id, { year: it.year, termCode: it.termCode, name, lectureKeys: keys });
    setAll((now) => now.map((row) => (row.id === saved.id ? saved : row)));
    setNaming(null);
  }, "지금은 시간표를 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
  // 아직 시간표가 없으면 첫 강의를 넣을 때 만든다
  const add = (lecture: Lecture) => { setPreview(null); void (picked ? save(picked, picked.name, [...lectures.map((it) => it.key), lecture.key]) : create(term, [lecture.key])); };
  const drop = (lecture: Lecture) => { if (picked) void save(picked, picked.name, lectures.filter((it) => it.key !== lecture.key).map((it) => it.key)); };
  const makeMain = (it: Timetable) => run(async () => {
    await setMainTimetable(it.id);
    setAll((now) => withMain(now, it.id));
    toast("대표 시간표로 정했어요");
  }, "지금은 대표 시간표를 바꾸지 못했어요. 잠시 뒤 다시 시도해 주세요.");
  const remove = (it: Timetable) => run(async () => {
    await deleteTimetable(it.id);
    setAll((now) => withoutTimetable(now, it.id));
    setPickedId(null);
    setRemoving(false);
  }, "지금은 시간표를 지우지 못했어요. 잠시 뒤 다시 시도해 주세요.");

  return (
    <div className={s.page}>
      <header>
        <BackLink className={`${s.back} hit`} />
        <h1 className={s.hidden}>시간표 짜기</h1>
        <p className={s.top}>
          <button type="button" className={s.picker} aria-haspopup="dialog" onClick={() => setChoosing(true)}><b>{picked?.name ?? "새 시간표"}<Icon name="down" /></b></button>
          <button type="button" className={s.more} aria-haspopup="dialog" aria-label="시간표 더 보기" onClick={() => setMenu("actions")}><Icon name="more" /></button>
        </p>
        <p className={s.sum}>{term.year}년 {term.name}{picked?.main ? " · 대표" : ""} · {lectures.length}과목 <b>{credits}학점</b></p>
      </header>
      <section className={s.mine} aria-label="내 시간표" data-empty={(isEmpty && !finding) || undefined}>
        {isEmpty && !finding ? (
          <div className={s.start}>
            <h2>{term.year}년 {term.name} 시간표를 짜 볼까요?</h2>
            <p>넣고 뺄 때마다 저장돼요.</p>
            <Link href={wizardHref}><Icon name="wand" size={30} /><span><b>마법사로 만들기</b>원하는 것을 적으면 겹치지 않게 만들어요.</span><Icon name="next" size={20} /></Link>
            <button type="button" onClick={find}><Icon name="search" size={30} /><span><b>직접 강의 찾기</b>과목이나 교수 이름으로 찾아 넣어요.</span><Icon name="next" size={20} /></button>
            <button type="button" disabled={importing} onClick={() => void bringTaken()}><Icon name="clock" size={30} /><span><b>{importing ? "가져오고 있어요" : "지난 시간표 가져오기"}</b>학교에서 들은 과목을 학기별로 가져와요.</span><Icon name="next" size={20} /></button>
          </div>
        ) : null}
        <TimetableGrid showsNow={isRunning(term)} courses={[
          ...lectures.map((it) => ({ ...toCourse(it), onPick: () => setViewed(it) })).filter((it) => it.slots.length),
          ...(preview?.slots.length ? [{ ...toCourse(preview), isPreview: true }] : []),
        ]} />
        {unscheduled.length ? (
          <>
            <h2>시간이 정해지지 않은 강의</h2>
            <ul className={s.loose}>{unscheduled.map((it) => <li key={it.key}><button type="button" onClick={() => setViewed(it)}><b>{it.name}</b><small>{it.courseNumber} · {it.section}분반</small></button></li>)}</ul>
          </>
        ) : null}
        {picked?.missingCount ? <p className={s.warn} role="status">넣은 강의 {picked.missingCount}개가 학교 개설 강의에서 사라졌어요.</p> : null}
        {finding || (isPast && !lectures.length) ? null : (
          <nav className={s.tools} aria-label="시간표 도구">
            {isPast ? null : <Link href={wizardHref}><Icon name="wand" />마법사</Link>}
            {isPast ? null : <button type="button" onClick={find}><Icon name="search" />강의 찾기</button>}
            {picked && lectures.length ? <Link href={`/registration#${picked.id}`}><Icon name="clock" />신청 연습</Link> : null}
          </nav>
        )}
      </section>
      {isPast ? null : <LectureSearch key={`${term.year}-${term.code}`} term={term} asked={asked} chosen={lectures} busy={busy} open={finding} onClose={() => { setFinding(false); setPreview(null); }} onPreview={setPreview} onAdd={add} onDrop={drop} />}
      {choosing ? (
        <TimetablePicker terms={terms} all={all} term={term} picked={picked} importing={importing} onImport={() => void bringTaken()} onClose={() => setChoosing(false)}
          onPick={(of, id) => { setTerm(of); setPickedId(id); setChoosing(false); }} onCreate={(of) => { setChoosing(false); void create(of, []); }} />
      ) : null}
      {menu === "actions" ? (
        <Sheet key="actions" title={picked?.name ?? "새 시간표"} onClose={() => setMenu(null)}>
          <button type="button" onClick={() => setMenu("fields")}>칸에 보여 줄 내용</button>
          {picked ? (
            <>
              {picked.main ? null : <button type="button" disabled={busy} onClick={() => { setMenu(null); void makeMain(picked); }}>대표로 정하기</button>}
              <button type="button" onClick={() => { setMenu(null); setNaming(picked.name); }}>이름 바꾸기</button>
              <button type="button" onClick={() => { setMenu(null); setRemoving(true); }}>시간표 지우기</button>
            </>
          ) : null}
        </Sheet>
      ) : null}
      {menu === "fields" ? (
        <Sheet key="fields" title="칸에 보여 줄 내용" onClose={() => setMenu(null)}>
          {LESSON_FIELDS.map((it) => <button key={it.value} type="button" role="switch" aria-checked={fields.includes(it.value)} onClick={() => toggle(it.value)}>{it.label}<i className={chat.switch} aria-hidden="true" /></button>)}
        </Sheet>
      ) : null}
      {viewed ? (
        <Sheet title={viewed.name} onClose={() => setViewed(null)} action={<Button variant="danger" disabled={busy} onClick={() => { drop(viewed); setViewed(null); }}>시간표에서 빼기</Button>}>
          <dl className={s.detail}>
            <dt>학수번호</dt><dd>{viewed.courseNumber}</dd>
            <dt>분반</dt><dd>{viewed.section}</dd>
            <dt>시간</dt><dd>{timeText(viewed.slots)}</dd>
            <dt>강의실</dt><dd>{viewed.room || "미정"}</dd>
            <dt>교수</dt><dd>{viewed.instructor || "미정"}</dd>
            <dt>이수</dt><dd>{viewed.category} · {viewed.credits}학점</dd>
          </dl>
        </Sheet>
      ) : null}
      {picked ? (
        <>
          <Dialog open={naming !== null} onClose={() => setNaming(null)} title="이름 바꾸기" actions={<>
            <Button onClick={() => setNaming(null)}>닫기</Button>
            <Button variant="danger" disabled={busy || !naming?.trim()} onClick={() => save(picked, naming!.trim(), lectures.map((it) => it.key))}>바꾸기</Button>
          </>}>
            <TextField label="시간표 이름" maxLength={20} value={naming ?? ""} onChange={(e) => setNaming(e.target.value)} />
          </Dialog>
          <Dialog open={removing} onClose={() => setRemoving(false)} title="시간표를 지울까요?" actions={<>
            <Button onClick={() => setRemoving(false)}>닫기</Button>
            <Button variant="danger" disabled={busy} onClick={() => remove(picked)}>지우기</Button>
          </>}>
            {picked.name}의 강의도 함께 지워요. 지운 시간표는 되돌릴 수 없어요.
          </Dialog>
        </>
      ) : null}
    </div>
  );
}
