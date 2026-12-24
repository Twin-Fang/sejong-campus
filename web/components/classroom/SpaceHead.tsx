import Link from "next/link";
import { dayOf } from "@/lib/classrooms";
import { SPACES } from "@/lib/spaces";
import me from "@/components/me/me.module.css";
import s from "./classroom.module.css";

const TABS = [{ path: "/classrooms", label: "강의실" }, SPACES.STUDY, SPACES.LOUNGE];

/** 공간 예약의 제목과 탭. 강의실, 스터디룸, S-Lounge가 같이 쓴다. */
export function SpaceHead({ path }: { path: string }) {
  return (
    <>
      <div className={s.head}><h1>언제 쓸 공간을 찾아요?</h1><Link href="/classrooms/reservations">내 예약</Link></div>
      <nav className={`${me.tabs} ${s.kinds}`} aria-label="공간">
        {TABS.map((t) => <Link key={t.path} href={t.path} aria-current={t.path === path ? "page" : undefined}>{t.label}</Link>)}
      </nav>
    </>
  );
}

/** 날짜 고르기. closed인 날은 누를 수 없다. */
export function DayStrip({ days, value, onChange }: { days: readonly { date: string; closed?: boolean }[]; value: string; onChange: (date: string) => void }) {
  return (
    <div className={s.days} role="group" aria-label="날짜">
      {days.map(({ date, closed }) => {
        const { day, weekday } = dayOf(date), month = Number(date.slice(5, 7));
        return (
          <button key={date} type="button" disabled={closed} aria-pressed={date === value} aria-label={`${month}월 ${day}일 ${weekday}요일${closed ? ", 쉬는 날" : ""}`} onClick={() => onChange(date)}>
            <small>{day === 1 ? `${month}월` : weekday}</small>{day}
          </button>
        );
      })}
    </div>
  );
}
