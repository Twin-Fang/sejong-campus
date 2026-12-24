"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Dialog } from "@/components/Dialog";
import { LoadFailed } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import { TimetableGrid } from "@/components/TimetableGrid";
import { ApiError, createTimetable, deleteTimetable, getTimetables, updateTimetable, type Lecture, type Term, type Timetable } from "@/lib/api";
import { toast } from "@/lib/toast";
import { LectureSearch } from "./LectureSearch";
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
  useEffect(() => {
    getTimetables().then((found) => {
      const params = new URLSearchParams(location.search);
      setAsked(params.get("q") ?? "");
      setTerms(found.terms);
      // 마법사에서 저장하고 오면 그 학기의 그 시간표를 연다
      setTerm(found.terms.find((it) => `${it.year}-${it.code}` === params.get("term")) ?? found.terms[0]);
      setPickedId(params.get("id"));
      setAll(found.timetables);
    }, (err) => setError(messageOf(err, "잠시 뒤 다시 시도해 주세요.")));
  }, []);

  if (error) return <LoadFailed title="시간표를 불러오지 못했어요" desc={error} />;
  if (!terms || !term) return <div className={s.page} aria-busy="true" />;
  const mine = all.filter((it) => it.year === term.year && it.termCode === term.code);
  const picked = mine.find((it) => it.id === pickedId) ?? mine.at(0) ?? null;
  const lectures = picked?.lectures ?? [];
  const credits = lectures.reduce((sum, it) => sum + it.credits, 0);

  async function run(action: () => Promise<void>, otherwise: string) {
    if (busy) return;
    setBusy(true);
    try {
      await action();
    } catch (err) {
      toast(messageOf(err, otherwise));
    } finally {
      setBusy(false);
    }
  }
  const nextName = () => {
    const names = mine.map((it) => it.name);
    return Array.from({ length: names.length + 1 }, (_, i) => `시간표 ${i + 1}`).find((name) => !names.includes(name))!;
  };
  const create = (keys: string[]) => run(async () => {
    const made = await createTimetable({ year: term.year, termCode: term.code, name: nextName(), lectureKeys: keys });
    setAll((now) => [...now, made]);
    setPickedId(made.id);
  }, "지금은 시간표를 만들지 못했어요. 잠시 뒤 다시 시도해 주세요.");
  const save = (it: Timetable, name: string, keys: string[]) => run(async () => {
    const saved = await updateTimetable(it.id, { year: it.year, termCode: it.termCode, name, lectureKeys: keys });
    setAll((now) => now.map((row) => (row.id === saved.id ? saved : row)));
    setNaming(null);
  }, "지금은 시간표를 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
  // 아직 시간표가 없으면 첫 강의를 넣을 때 만든다
  const add = (lecture: Lecture) => (picked ? save(picked, picked.name, [...lectures.map((it) => it.key), lecture.key]) : create([lecture.key]));
  const drop = (lecture: Lecture) => { if (picked) void save(picked, picked.name, lectures.filter((it) => it.key !== lecture.key).map((it) => it.key)); };
  const remove = (it: Timetable) => run(async () => {
    await deleteTimetable(it.id);
    setAll((now) => now.filter((row) => row.id !== it.id));
    setPickedId(null);
    setRemoving(false);
  }, "지금은 시간표를 지우지 못했어요. 잠시 뒤 다시 시도해 주세요.");

  return (
    <div className={s.page}>
      <header>
        <BackLink className={`${s.back} hit`} />
        <h1>시간표 짜기</h1>
        <p className={s.about}>학교에 올라온 개설 강의를 찾아 넣어 보세요. 넣고 뺄 때마다 저장돼요.</p>
        <p className={s.chips} role="group" aria-label="학기">
          {terms.map((it) => <Chip key={`${it.year}-${it.code}`} selected={it === term} onClick={() => { setTerm(it); setPickedId(null); }}>{it.year}년 {it.name}</Chip>)}
        </p>
      </header>
      <section className={s.mine} aria-label="내 시간표">
        <p className={s.chips} role="group" aria-label="시간표 고르기">
          {mine.map((it) => <Chip key={it.id} selected={it === picked} onClick={() => setPickedId(it.id)}>{it.name}</Chip>)}
          <Chip onClick={() => create([])}>새 시간표</Chip>
        </p>
        <Link className={s.wizard} href={`/timetable/wizard?term=${term.year}-${term.code}`}><b>마법사로 만들기</b><span>원하는 것을 적으면 겹치지 않는 시간표를 만들어 드려요.</span></Link>
        <h2>{picked?.name ?? "아직 만든 시간표가 없어요"} <span>{credits}학점</span></h2>
        <TimetableGrid courses={lectures.map((it) => ({ name: it.name, slots: it.slots.map((slot) => ({ ...slot, room: it.room || null })) }))} />
        {picked?.missingCount ? <p className={s.warn} role="status">넣은 강의 {picked.missingCount}개가 학교 개설 강의에서 사라졌어요.</p> : null}
        {lectures.length ? (
          <ul className={s.list} aria-label="넣은 강의">
            {lectures.map((it) => (
              <li key={it.key}><span><b>{it.name}</b><small>{it.category} · {it.credits}학점 · {it.section}분반 · {it.instructor || "교수 미정"}</small></span><Button disabled={busy} onClick={() => drop(it)} aria-label={`${it.name} 빼기`}>빼기</Button></li>
            ))}
          </ul>
        ) : null}
        {picked ? (
          <p className={s.acts}>
            {lectures.length ? <Link href={`/registration#${picked.id}`}>이 시간표로 수강신청 연습하기</Link> : null}
            <Button variant="link" onClick={() => setNaming(picked.name)}>이름 바꾸기</Button>
            <Button variant="link" onClick={() => setRemoving(true)}>시간표 지우기</Button>
          </p>
        ) : null}
      </section>
      <LectureSearch key={`${term.year}-${term.code}`} term={term} asked={asked} chosen={lectures} busy={busy} onAdd={add} onDrop={drop} />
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
