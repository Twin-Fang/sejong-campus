"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { Icon } from "@/components/Icon";
import { graduationAnswer } from "@/components/me/SummaryRows";
import { Skeleton } from "@/components/Skeleton";
import ui from "@/components/ui.module.css";
import { Deadlines } from "@/components/course/Tasks";
import { getAcademic, getTimetables, type Academic, type Timetables } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { COURSES, loadDeadlines } from "@/lib/ecampus";
import { useMaybeMe } from "@/lib/me";
import { getSchedule, type ScheduleRow } from "@/lib/schedule";
import { useLoad } from "@/lib/useLoad";
import { nextClass, onVacation, thisTerm, type ThisTerm } from "@/lib/timetable";
import { MenuIcon } from "@/components/MenuIcon";
import s from "./study.module.css";

const TOOLS: { title: string; items: { href: string; label: string; about: string; icon: string }[] }[] = [
  { title: "수강 준비", items: [
    { href: "/timetable", label: "시간표 짜기", about: "강의를 골라 시간표를 만들어요", icon: "timetable" },
    { href: "/registration", label: "수강신청 연습", about: "실제 화면처럼 미리 해 봐요", icon: "registration" },
    { href: "/reviews", label: "강의평", about: "먼저 들은 학생의 평가를 봐요", icon: "reviews" },
  ] },
  { title: "공부", items: [
    { href: "/study-timer", label: "공부 타이머", about: "공부한 시간을 재고 순위를 봐요", icon: "studyTimer" },
    { href: "/exams", label: "족보", about: "시험 자료를 보고 올려요", icon: "exams" },
    { href: "/quizzes", label: "퀴즈", about: "문제를 만들고 다 함께 풀어요", icon: "quiz" },
    { href: "/classrooms", label: "공간 예약", about: "빈 강의실과 스터디룸을 찾아 예약해요", icon: "classroom" },
  ] },
];

/** 보여 줄 수업이 없을 때의 까닭과 할 일 */
function Notice({ title, about, href, label }: { title: string; about: string; href: string; label: string }) {
  return <section className={s.today}><h1>{title}</h1><p>{about}</p><Link href={href} className={`${ui.btn} ${ui.main}`}>{label}</Link></section>;
}

function Lessons({ current: { term, courses }, schedule }: { current: ThisTerm; schedule: ScheduleRow[] }) {
  const [now] = useState(() => new Date());
  if (onVacation(schedule, now)) return <Notice title="방학이에요" about={`${term.name} 수업을 볼 수 있어요.`} href="/me#time" label="시간표 보기" />;
  const next = nextClass(courses, now);
  if (!next) return <Notice title={courses.length ? "시간이 정해진 강의가 없어요" : "이번 학기에 듣는 강의가 없어요"} about="아래에서 시간표를 미리 짜 보세요." href="/me#time" label="시간표 보기" />;
  const { label, lesson, today } = next, isToday = today.includes(lesson);
  const rows = isToday ? today : [...today, lesson];
  const mark = isToday ? (label === "다음 수업" ? label : "지금") : `${lesson.day}요일`;
  return (
    <section className={s.today}>
      <p>{new Intl.DateTimeFormat("ko-KR", { month: "long", day: "numeric", weekday: "long" }).format(now)}</p>
      <h1>{isToday && label === "다음 수업" ? <>다음 수업은<br />{lesson.start}에 시작해요</> : label}</h1>
      <ol>
        {rows.map((it) => (
          <li key={`${it.day}${it.start}${it.name}`} data-next={it === lesson ? "" : undefined}>
            <time>{it.start}</time><span><b>{it.name}</b><small>{it.room ?? "강의실이 아직 없어요"}</small></span>{it === lesson ? <em>{mark}</em> : null}
          </li>
        ))}
      </ol>
      <Link href="/me#time" className={s.all}>시간표 모두 보기<Icon name="arrow" size={18} /></Link>
    </section>
  );
}

/** 내 과목으로 가는 자리. 연결하기 전에는 무엇을 보여 주는지만 적는다 */
function MyCourses() {
  const { value, error } = useLoad(loadDeadlines);
  return (
    <section className={s.tools}>
      {value?.length ? <><h2>가까운 마감</h2><Deadlines tasks={value} /></> : null}
      <Link href={COURSES}><MenuIcon name="courses" /><span><b>내 과목</b><small>{error ? "과목 공지와 마감을 봐요" : value === null ? "집현캠퍼스를 연결해 공지와 마감을 봐요" : "과목마다 새 공지와 할 일을 봐요"}</small></span><Icon name="arrow" size={20} /></Link>
    </section>
  );
}

/** 수업. 오늘 수업이 먼저 나오고, 수업에 쓰는 기능과 졸업까지 남은 학점이 이어진다. 앱의 수업 탭과 같다. */
export default function StudyPage() {
  const signedIn = !!useMaybeMe();
  const [academic, setAcademic] = useState<Academic | null>(null), [timetables, setTimetables] = useState<Timetables | null>(null), [schedule, setSchedule] = useState<ScheduleRow[] | null>(null), [error, setError] = useState("");
  useEffect(() => {
    if (!signedIn) return;
    let alive = true;
    Promise.all([getAcademic(), getTimetables()]).then(([record, mine]) => { if (alive) { setAcademic(record); setTimetables(mine); } }, (err) => { if (alive) setError(reasonOf(err)); });
    getSchedule(Promise.resolve([])).then((rows) => { if (alive) setSchedule(rows); });
    return () => { alive = false; };
  }, [signedIn]);
  const result = academic?.result, current = academic && timetables && thisTerm(timetables, academic.result);
  return (
    <div className={s.page}>
      {!signedIn ? <Notice title="로그인하면 오늘 수업을 볼 수 있어요" about="시간과 강의실을 바로 알려 드려요." href="/login" label="로그인하기" />
        : error ? <section className={s.today}><h1>수업을 불러오지 못했어요</h1><p>{error}</p><button type="button" className={`${ui.btn} ${ui.main}`} onClick={() => location.reload()}>다시 시도하기</button></section>
        : !academic || !schedule ? <section className={s.today} inert><h1><Skeleton w="60%" /></h1><p><Skeleton w="80%" /></p><p><Skeleton w="70%" /></p></section>
        : current ? <Lessons current={current} schedule={schedule} />
        : <Notice title="이번 학기 수업을 여기에서 봐요" about="학사정보시스템에서 시간표를 받아 오늘 수업과 강의실을 알려 드려요." href="/me#time" label={academic.consented ? "시간표 받기" : "동의하고 받기"} />}
      {signedIn ? <MyCourses /> : null}
      {TOOLS.map((group) => (
        <section key={group.title} className={s.tools}>
          <h2>{group.title}</h2>
          <ul>
            {group.items.map((it) => <li key={it.href}><Link href={it.href}><MenuIcon name={it.icon} /><span><b>{it.label}</b><small>{it.about}</small></span><Icon name="arrow" size={20} /></Link></li>)}
          </ul>
        </section>
      ))}
      {result ? <section className={s.tools}><Link href="/me#grades"><MenuIcon name="graduate" /><span><b>성적과 졸업 요건</b><small>{graduationAnswer(result)}</small></span><Icon name="arrow" size={20} /></Link></section> : null}
    </div>
  );
}
