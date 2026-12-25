"use client";

import Link from "next/link";
import { useCallback, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { CourseSkeleton } from "@/components/course/CourseSkeleton";
import { PasswordAgain } from "@/components/course/PasswordAgain";
import { Deadlines } from "@/components/course/Tasks";
import s from "@/components/course/course.module.css";
import { Icon } from "@/components/Icon";
import { LoadFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getEcampusConnection, getEcampusCourses, getEcampusDeadlines, refreshEcampus, type EcampusConnection, type EcampusCourses, type EcampusTask } from "@/lib/api";
import { attempt, didAgo, reasonOf } from "@/lib/community";
import { COURSES, identityOf, newsOf } from "@/lib/ecampus";
import { getSchedule, type ScheduleRow } from "@/lib/schedule";
import { onVacation } from "@/lib/timetable";
import { dayLabel } from "@/lib/when";

const POLL_MS = 3000, TONES = 5;
type Found = { connection: EcampusConnection; mine: (EcampusCourses & { deadlines: EcampusTask[] }) | null };

async function load(): Promise<Found> {
  const connection = await getEcampusConnection();
  if (!connection.connected) return { connection, mine: null };
  const [courses, deadlines] = await Promise.all([getEcampusCourses(), getEcampusDeadlines()]);
  return { connection, mine: { ...courses, deadlines } };
}

/** 내 과목. 집현캠퍼스에서 모은 마감과 과목을 보여 준다. 모으는 동안에는 끝날 때까지 다시 묻는다 */
export default function CoursesPage() {
  const [found, setFound] = useState<Found | null>(null), [error, setError] = useState(""), [schedule, setSchedule] = useState<ScheduleRow[]>([]), [busy, setBusy] = useState(false);
  const reload = useCallback(() => load().then((next) => { setFound(next); setError(""); }, (err) => setError(reasonOf(err))), []);
  useEffect(() => { void reload(); getSchedule(Promise.resolve([])).then(setSchedule); }, [reload]);
  const collecting = found?.connection.collecting ?? false;
  useEffect(() => {
    if (!collecting) return;
    const timer = setInterval(() => void reload(), POLL_MS);
    return () => clearInterval(timer);
  }, [collecting, reload]);
  if (error && !found) return <LoadFailed title="내 과목을 불러오지 못했어요" desc={error} />;
  if (!found) return <CourseSkeleton />;
  const { connection, mine } = found;
  async function refresh() {
    setBusy(true);
    await attempt(async () => { await refreshEcampus(); await reload(); });
    setBusy(false);
  }
  if (!mine) {
    return <div className={s.empty}><Icon name="book" size={40} /><h1>과목 공지와 마감을 여기에서 봐요</h1><p>집현캠퍼스를 연결하면 과제와 영상 마감이 가까운 것부터 보이고, 새 공지도 알려 드려요.</p><Link href="/courses/connect" className={`${ui.btn} ${ui.danger}`}>집현캠퍼스 연결하기</Link></div>;
  }
  const { term, checkedAt, hiddenInfo, courses, deadlines } = mine;
  const head = <><BackLink className={`${c.back} hit`} label="수업" home="/study" /><div className={s.head}><h1>내 과목</h1><Link href="/courses/settings"><Icon name="sliders" size={20} />내 과목 설정</Link></div></>;
  if (connection.passwordRequired) {
    return (
      <div className={`${s.page} ${s.narrow}`}>
        {head}
        <PasswordAgain rejected onConnected={() => void reload()} />
        {checkedAt && deadlines.length ? <section style={{ marginTop: 32 }}><h2>{dayLabel(checkedAt)}까지 받은 마감</h2><Deadlines tasks={deadlines} /></section> : null}
      </div>
    );
  }
  if (!courses.length) {
    const [title, about] = collecting ? ["과목을 가져오고 있어요", "처음에는 1분쯤 걸려요. 다른 화면을 봐도 계속 가져와요."]
      : checkedAt ? [`${term.name} 과목을 기다리고 있어요`, "집현캠퍼스에 과목이 올라오면 여기에 바로 보여 드려요."] : ["과목을 아직 가져오지 못했어요", "잠시 뒤 다시 가져와 주세요."];
    return (
      <div className={s.page}>
        {head}
        <div className={s.empty} role="status"><Icon name={collecting ? "inbox" : "calendar"} size={40} /><h1>{title}</h1><p>{about}</p>
          {collecting ? null : checkedAt ? <Link href="/timetable" className={ui.btn}>시간표 짜기</Link> : <Button disabled={busy} onClick={() => void refresh()}>다시 가져오기</Button>}
        </div>
      </div>
    );
  }
  return (
    <div className={s.page}>
      {head}
      <div className={s.cols}>
        <section>
          <h2>가까운 마감</h2>
          {deadlines.length ? <Deadlines tasks={deadlines} />
            : onVacation(schedule, new Date()) ? <p className={s.none}>{term.name} 수업이 끝났어요. 다음 과목이 집현캠퍼스에 올라오면 바로 보여 드려요.<br /><Link href="/timetable" className={ui.btn}>다음 학기 시간표 짜기</Link></p>
            : <p className={s.none}>지금 할 일을 모두 끝냈어요. 새 과제나 영상이 올라오면 여기에 보여요.</p>}
        </section>
        <section>
          <h2>과목</h2>
          <ul className={s.courses}>
            {courses.map((it, i) => ({ it, i, about: identityOf(it, hiddenInfo), news: newsOf(it) })).map(({ it, i, about, news }) => (
              <li key={it.id} data-tone={i % TONES}><Link href={`${COURSES}/${it.id}`}><span><strong>{it.name}{it.newNoticeCount + it.newMaterialCount ? <i role="img" aria-label=", 새 소식이 있어요" /> : null}</strong>{about ? <small>{about}</small> : null}{news ? <small data-news="">{news}</small> : null}</span><Icon name="next" size={20} /></Link></li>
            ))}
          </ul>
          <p className={s.checked}>{term.year}년 {term.name}{collecting ? " · 새 소식을 확인하고 있어요" : checkedAt ? ` · ${didAgo(checkedAt, "확인했어요")}` : ""}{collecting ? null : <button type="button" disabled={busy} onClick={() => void refresh()}>지금 확인하기</button>}</p>
        </section>
      </div>
    </div>
  );
}
