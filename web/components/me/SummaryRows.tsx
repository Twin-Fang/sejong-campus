"use client";

import Link from "next/link";
import { useState, type ReactNode } from "react";
import { Icon } from "@/components/Icon";
import { Skeleton } from "@/components/Skeleton";
import type { Academic, Competency, Credit, Timetables } from "@/lib/api";
import type { ScheduleRow } from "@/lib/schedule";
import { nextClass, onVacation, thisTerm, type ThisTerm } from "@/lib/timetable";
import { CompetencyRadar, DayRail, GradeTrend } from "./MeArt";
import s from "./me.module.css";

/** failed는 받지 못한 까닭이고, 실패하지 않았으면 빈 글자다 */
export type Loaded<T> = { value: T | null; failed: string };
const FAILED = "불러오지 못했어요";

// 주소의 #이름으로 자세한 화면을 연다. next/link는 #만 바뀌면 hashchange를 내지 않아 a를 쓴다
function Row({ to, name, answer, get, art }: { to: string; name: string; answer: ReactNode; get?: boolean; art?: ReactNode }) {
  return <a className={s.line} href={`#${to}`}><span><strong>{name}</strong><small data-get={get ? "" : undefined}>{answer}</small></span>{art ?? <span />}<Icon name="arrow" size={20} /></a>;
}

/** 아래(넓은 화면은 오른쪽): 시간표, 성적과 졸업 요건, 역량, 계정. 기능의 이름을 크게 적고 그 답을 아래에 둔다. 누르면 자세히 본다. */
export function SummaryRows({ academic, timetables, competency, schedule, credit }: { academic: Loaded<Academic>; timetables: Loaded<Timetables>; competency: Loaded<Competency>; schedule: ScheduleRow[] | null; credit: Loaded<Credit> }) {
  const [now] = useState(() => new Date());
  const record = academic.value?.result, scores = competency.value?.result;
  const current = timetables.value && (academic.value || academic.failed) ? thisTerm(timetables.value, record ?? null) : null;
  const waiting = <Skeleton w="9em" />;
  const receive = academic.value ? "비밀번호를 확인하고 받기" : academic.failed ? FAILED : waiting;
  return (
    <aside className={s.side}>
      <h2>내 학교생활</h2>
      {current && schedule ? <ClassRow current={current} schedule={schedule} now={now} /> : <Row to="time" name="시간표" get={!!timetables.value && !!academic.value && !current} answer={timetables.failed ? FAILED : current || !timetables.value ? waiting : receive} />}
      <Link className={`${s.line} ${s.narrow}`} href="/knowledge"><span><strong>내 브레인</strong><small>저장하고 열어 본 공지가 이어져 있어요</small></span><span /><Icon name="arrow" size={20} /></Link>
      <Link className={`${s.line} ${s.wide}`} href="/timetable"><span><strong>시간표 짜기</strong><small>개설 강의를 찾아 다음 학기를 준비해요</small></span><span /><Icon name="arrow" size={20} /></Link>
      <Link className={`${s.line} ${s.wide}`} href="/registration"><span><strong>수강신청 연습</strong><small>실제와 같은 순서로 미리 해 봐요</small></span><span /><Icon name="arrow" size={20} /></Link>
      <Link className={`${s.line} ${s.wide}`} href="/reviews"><span><strong>강의평</strong><small>수업을 들은 학생의 이야기를 보고 써요</small></span><span /><Icon name="arrow" size={20} /></Link>
      <Link className={`${s.line} ${s.wide}`} href="/exams"><span><strong>족보</strong><small>시험 자료를 크레딧으로 사고팔아요</small></span><span /><Icon name="arrow" size={20} /></Link>
      <Link className={`${s.line} ${s.wide}`} href="/market"><span><strong>장터</strong><small>학생끼리 사고팔고 같이 사고 같이 먹어요</small></span><span /><Icon name="arrow" size={20} /></Link>
      <Row to="grades" name="성적과 졸업 요건" get={!!academic.value && !record} answer={record ? graduationAnswer(record) : receive}
        art={record ? <GradeTrend values={record.semesters.flatMap((it) => it.averageGrade ?? []).reverse()} /> : null} />
      <Row to="finance" name="장학금과 등록금" answer="받은 장학금과 낸 돈을 학기별로 봐요" />
      {scores
        ? <Row to="competency" name="역량 점수" answer={scores.ranking ? `회원 가운데 상위 ${scores.ranking.topPercent}%예요` : `${Math.round(scores.total).toLocaleString("ko-KR")}점을 모았어요`} art={<CompetencyRadar result={scores} />} />
        : <Row to="competency" name="역량 점수" get={competency.value?.consented === false} answer={competency.value ? (competency.value.consented ? "아직 받지 못했어요" : "동의하고 받기") : competency.failed ? FAILED : waiting} />}
      <Row to="credit" name="크레딧" answer={credit.value ? `${credit.value.balance.toLocaleString("ko-KR")}크레딧이 있어요` : credit.failed ? FAILED : waiting} art={<Icon name="coin" size={28} />} />
      <Row to="account" name="계정" answer="관심 분야, 로그아웃" />
    </aside>
  );
}

export function graduationAnswer({ graduation, summary }: NonNullable<Academic["result"]>): string {
  const total = graduation?.credits.find((it) => it.name === "총학점");
  if (total) return total.lacking > 0 ? `졸업까지 ${total.lacking}학점 남았어요` : "졸업 학점을 다 채웠어요";
  return summary.averageGrade === null ? "아직 나온 성적이 없어요" : `평균 평점은 ${summary.averageGrade.toFixed(2)}점이에요`;
}

function ClassRow({ current: { term, courses }, schedule, now }: { current: ThisTerm; schedule: ScheduleRow[]; now: Date }) {
  const next = onVacation(schedule, now) ? null : nextClass(courses, now);
  if (!next) return <Row to="time" name="시간표" answer={onVacation(schedule, now) ? `방학이에요. ${term.name} 수업을 볼 수 있어요` : `${term.name} 수업을 볼 수 있어요`} />;
  const { label, lesson, today } = next, isToday = today.includes(lesson);
  return (
    <a className={s.class} href="#time">
      <span className={s.line}><span><strong>시간표</strong><small>{label} · {isToday ? "" : `${lesson.day}요일 `}{lesson.start} {lesson.name} {lesson.room}</small></span><span /><Icon name="arrow" size={20} /></span>
      {isToday ? <DayRail lessons={today} current={lesson} now={now} /> : null}
    </a>
  );
}
