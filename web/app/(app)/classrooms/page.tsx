"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { ApplyForm } from "@/components/classroom/ApplyForm";
import s from "@/components/classroom/classroom.module.css";
import { SchoolConnect } from "@/components/classroom/SchoolConnect";
import { DayStrip, SpaceHead } from "@/components/classroom/SpaceHead";
import { useSchool } from "@/components/classroom/useSchool";
import { Button } from "@/components/Button";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { findClassrooms, type Classroom, type ClassroomSlot } from "@/lib/api";
import { useClassNote } from "@/lib/classes";
import { bookableDays, CLASSROOM_BUILDINGS, roomLabel, TIMES } from "@/lib/classrooms";
import { useMaybeMe } from "@/lib/me";
import a from "../account.module.css";

const FIRST = 6;

/** 강의실은 학교 계정으로 찾는다. 로그인하지 않았으면 탭은 보이고 이 자리에서 로그인을 권한다. */
export default function ClassroomsPage() {
  if (useMaybeMe()) return <ClassroomFinder />;
  return (
    <div className={a.page}>
      <SpaceHead path="/classrooms" />
      <section className={`${a.sec} ${s.times}`}>
        <h2>로그인하면 빈 강의실을 찾을 수 있어요</h2>
        <p className={a.none}>스터디룸과 S-Lounge의 빈 시간은 로그인하지 않아도 볼 수 있어요.</p>
        <Link href="/login" className={`${ui.btn} ${ui.main} ${s.link}`}>로그인하기</Link>
      </section>
    </div>
  );
}

function ClassroomFinder() {
  const router = useRouter();
  const [days, setDays] = useState(() => bookableDays());
  const [slot, setSlot] = useState<ClassroomSlot>(() => ({ date: days[0].date, start: "18:00", end: "20:00", people: 8 }));
  // 관심 지도에서 건물을 들고 오면(?building=군자관) 그 건물을 고른 채로 시작한다
  const asked = useSearchParams().get("building") ?? "";
  const [building, setBuilding] = useState(CLASSROOM_BUILDINGS.includes(asked) ? asked : ""), [all, setAll] = useState(false);
  const [room, setRoom] = useState<Classroom | null>(null);
  const { data, error, disconnected, loading, reload } = useSchool(() => findClassrooms(slot), JSON.stringify(slot));
  const classNote = useClassNote()({ start: `${slot.date}T${slot.start}`, end: `${slot.date}T${slot.end}`, timeKnown: true });
  const change = (patch: Partial<ClassroomSlot>) => { setSlot({ ...slot, ...patch }); setAll(false); };
  // 자정이 지나면 날짜 목록을 새로 만든다. 고른 날짜는 이미 지났을 때만 첫 날짜로 옮긴다
  const refreshDays = () => {
    const next = bookableDays();
    setDays(next);
    setSlot((now) => (now.date < next[0].date ? { ...now, date: next[0].date } : now));
  };
  useEffect(() => {
    // 신청서를 쓰는 중에는 고른 날짜를 바꾸지 않는다. 뒤로 올 때 새로 만든다
    if (room) return;
    // 첫 날짜(내일)가 시작되는 때가 자정이다. 기기가 잠들면 타이머가 늦어서 다시 볼 때도 확인한다
    const timer = setTimeout(refreshDays, new Date(`${days[0].date}T00:00`).getTime() - Date.now());
    const onVisible = () => { if (document.visibilityState === "visible") refreshDays(); };
    document.addEventListener("visibilitychange", onVisible);
    return () => { clearTimeout(timer); document.removeEventListener("visibilitychange", onVisible); };
  }, [days, room]);
  // 시작을 끝보다 늦게 고르면 끝을 30분 뒤로 민다
  const changeStart = (start: string) => change({ start, end: slot.end > start ? slot.end : TIMES[TIMES.indexOf(start) + 1] });

  if (disconnected) return (
    <div className={a.page}>
      <BackLink className={s.back} />
      <SpaceHead path="/classrooms" />
      <section className={a.sec}><h2>학교 계정을 한 번 더 확인할게요</h2><SchoolConnect inline onConnected={reload} /></section>
    </div>
  );
  if (room) return <ApplyForm room={room} slot={slot} classNote={classNote} onBack={() => { setRoom(null); refreshDays(); reload(); }} onReserved={(r) => router.replace(`/classrooms/reservations/${r.number}/done`)} />;

  const buildings = [...new Set([...(data ?? []).map((r) => r.building), ...(building ? [building] : [])])].sort();
  const rows = (data ?? []).filter((r) => !building || r.building === building);
  const shown = all ? rows : rows.slice(0, FIRST);
  return (
    <div className={a.page}>
      <SpaceHead path="/classrooms" />
      <DayStrip days={days} value={slot.date} onChange={(date) => change({ date })} />
      <div className={s.when}>
        <label className={s.select}>시작<select value={slot.start} onChange={(e) => changeStart(e.target.value)}>{TIMES.slice(0, -1).map((t) => <option key={t}>{t}</option>)}</select></label>
        <label className={s.select}>끝<select value={slot.end} onChange={(e) => change({ end: e.target.value })}>{TIMES.filter((t) => t > slot.start).map((t) => <option key={t}>{t}</option>)}</select></label>
        <label className={s.select}>인원<input type="number" inputMode="numeric" min={1} value={slot.people || ""} onChange={(e) => change({ people: Math.max(0, Math.trunc(Number(e.target.value))) })} /></label>
      </div>
      {classNote ? <p className={s.classNote}>{classNote}</p> : null}
      <section className={a.sec}>
        <label className={s.select}>건물<select value={building} onChange={(e) => { setBuilding(e.target.value); setAll(false); }}><option value="">모든 건물</option>{buildings.map((b) => <option key={b}>{b}</option>)}</select></label>
        <div aria-live="polite" aria-busy={loading}>
          {loading ? (
            <ul className={s.rooms} inert>{THREE.map((i) => <li key={i}><div><b><Skeleton w="7em" /></b><small><Skeleton w="12em" /></small></div></li>)}</ul>
          ) : error ? (
            <><h2 className={s.title}>강의실을 불러오지 못했어요</h2><SectionFailed wide message={error} onRetry={reload} /></>
          ) : rows.length === 0 ? (
            <><h2 className={s.title}>날짜나 시간, 인원을 바꿔 보세요</h2><p className={a.none}>이 조건에 빌릴 수 있는 강의실이 없어요.</p></>
          ) : <>
            <h2 className={s.title}>{rows.length}곳이 비어 있어요</h2>
            <ul className={s.rooms}>
              {shown.map((r) => (
                <li key={r.id}>
                  <div><b>{roomLabel(r)}</b><small>{r.capacity}명까지 · {r.autoConfirmed ? "신청하면 바로 확정돼요" : "학교가 확인한 뒤 확정돼요"}</small>{r.remark ? <small>{r.remark}</small> : null}</div>
                  <Button aria-label={`${roomLabel(r)} 고르기`} onClick={() => { setRoom(r); scrollTo(0, 0); }}>고르기</Button>
                </li>
              ))}
            </ul>
            {rows.length > shown.length ? <Button className={s.wide} onClick={() => setAll(true)}>{rows.length - shown.length}곳 더 보기</Button> : null}
          </>}
        </div>
      </section>
    </div>
  );
}
