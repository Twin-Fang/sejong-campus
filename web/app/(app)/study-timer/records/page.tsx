"use client";

import { useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { InApp } from "@/components/studyTimer/InApp";
import s from "@/components/studyTimer/studyTimer.module.css";
import { getStudyRecords, getStudyToday } from "@/lib/api";
import { md } from "@/lib/notice";
import { mondayOf, partOfDay, STUDY_TIMER, studyTime } from "@/lib/studyTimer";
import { addDays, weekday } from "@/lib/todo";
import { useLoad } from "@/lib/useLoad";

const BAR = 118;
const Loading = () => <Waiting>{THREE.map((it) => <div key={it} className={s.line}><span><Skeleton w="50%" /></span></div>)}</Waiting>;
const Failed = ({ error, retry }: { error: string; retry: () => void }) => <SectionFailed message={`기록을 불러오지 못했어요. ${error}`} onRetry={retry} />;

/** 내 기록: 한 주의 합계와 요일 막대, 고른 날의 기록 */
export default function StudyRecordsPage() {
  const { value: today, error, retry } = useLoad(getStudyToday);
  return (
    <div className={s.page} data-own-bar="">
      <BackLink className={s.back} home={STUDY_TIMER} label="공부 순위" />
      <div className={s.head}><h1>내 기록</h1></div>
      <InApp />
      {error ? <Failed error={error} retry={retry} /> : today ? <Weeks today={today} /> : <Loading />}
    </div>
  );
}

function Weeks({ today }: { today: string }) {
  const [day, setDay] = useState(today), monday = mondayOf(day), now = monday === mondayOf(today);
  // 다른 주의 같은 요일로 옮긴다. 아직 오지 않은 날이면 오늘이다
  const move = (weeks: number) => { const next = addDays(day, 7 * weeks); setDay(next > today ? today : next); };
  return (
    <>
      <div className={s.week}><button type="button" aria-label="지난주" onClick={() => move(-1)}><Icon name="next" /></button><p aria-live="polite">{md(monday)} ~ {md(addDays(monday, 6))}</p><button type="button" aria-label="다음 주" disabled={now} onClick={() => move(1)}><Icon name="next" /></button></div>
      <Week key={monday} monday={monday} label={now ? "이번 주" : "이 주"} day={day} today={today} onPick={setDay} />
    </>
  );
}

function Week({ monday, label, day, today, onPick }: { monday: string; label: string; day: string; today: string; onPick: (day: string) => void }) {
  const { value, error, retry } = useLoad(useCallback(async () => {
    // 한 주가 두 달에 걸치면 두 달을 모두 받는다
    const months = [...new Set([monday, addDays(monday, 6)].filter((it) => it <= today).map((it) => it.slice(0, 7)))], found = await Promise.all(months.map(getStudyRecords));
    return { days: new Map(found.flatMap((it) => it.days).map((it) => [it.date, it.seconds])), sessions: [...new Map(found.flatMap((it) => it.sessions).map((it) => [it.id, it])).values()].sort((a, b) => b.startedAt.localeCompare(a.startedAt)) };
  }, [monday, today]));
  if (error) return <Failed error={error} retry={retry} />;
  if (!value) return <Loading />;
  const days = Array.from({ length: 7 }, (_, i) => addDays(monday, i)).map((date) => ({ date, seconds: value.days.get(date) ?? 0 })), most = Math.max(1, ...days.map((it) => it.seconds));
  return (
    <>
      <p className={s.sub}>{label}<strong className={s.total}>{studyTime(days.reduce((sum, it) => sum + it.seconds, 0))}</strong></p>
      <div className={s.bars} role="group" aria-label="요일">
        {days.map((it) => <button key={it.date} type="button" disabled={it.date > today} aria-pressed={it.date === day} aria-label={`${weekday(it.date).label}요일${it.date > today ? "" : ` ${studyTime(it.seconds)}`}`} onClick={() => onPick(it.date)}><i style={{ height: (it.seconds / most) * BAR }} />{weekday(it.date).label}</button>)}
      </div>
      <p className={s.mine}><span className={s.sub}>{md(day)} {weekday(day).label}요일</span><strong>{studyTime(value.days.get(day) ?? 0)}</strong></p>
      <ul>{value.sessions.map((it) => { const part = partOfDay(it, day); return part ? <li key={it.id} className={s.line}><span className={s.span}>{part.span}</span><em>{studyTime(part.seconds)}</em></li> : null; })}</ul>
    </>
  );
}
