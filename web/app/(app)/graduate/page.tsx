"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { Chip } from "@/components/Chip";
import { Skeleton, THREE } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { ApiError, getGraduateNotices, getGraduateSchools, type DocumentCard, type GraduateSchool, type Recruitment } from "@/lib/api";
import { postedLabel } from "@/lib/campus";
import { leftLabel, md, periodLabel } from "@/lib/notice";
import { localDate } from "@/lib/saves";
import a from "../account.module.css";
import s from "./graduate.module.css";

const SHOWN_DEPARTMENTS = 6;
const ASK = "원문에서 확인해 주세요";
const messageOf = (err: unknown) => (err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.");
const seoulDate = (iso: string) => new Date(iso).toLocaleDateString("sv-SE", { timeZone: "Asia/Seoul" });

type Round = { school: GraduateSchool; round: Recruitment };

function RoundCard({ school, round, today }: Round & { today: string }) {
  const { state, applyStart, applyEnd, applyEndTime, examDate, resultDate } = round;
  return (
    <li>
      {state === "OPEN" ? <strong>{leftLabel(applyEnd, today)}</strong> : null}
      <h3>{school.name}</h3>
      <p>{round.name}</p>
      <dl>
        <div><dt>원서접수</dt><dd>{periodLabel(applyStart, applyEnd, applyEndTime) || ASK}</dd></div>
        {/* 일정표에는 시각이 없고 모집요강에만 오후 5시 마감이라고 적은 대학원이 있다 */}
        {applyEnd && !applyEndTime ? <div><dt>마감 시각</dt><dd>{ASK}</dd></div> : null}
        <div><dt>전형일</dt><dd>{examDate ? md(examDate) : ASK}</dd></div>
        <div><dt>합격자 발표</dt><dd>{resultDate ? md(resultDate) : ASK}</dd></div>
      </dl>
      <a href={school.admissionUrl!} target="_blank" rel="noopener noreferrer" aria-label={`${school.name} 모집 원문 보기`}>원문 보기</a>
      <small>{md(seoulDate(school.checkedAt!))} 확인</small>
    </li>
  );
}

function Departments({ names }: { names: string[] }) {
  if (names.length <= SHOWN_DEPARTMENTS) return <p className={s.departments}>{names.join(", ")}</p>;
  return (
    <details className={s.departments}>
      <summary>학과와 과정 {names.length}개 보기</summary>
      <p>{names.join(", ")}</p>
    </details>
  );
}

function Notices({ name }: { name: string }) {
  const [rows, setRows] = useState<DocumentCard[] | null>(null);
  const [error, setError] = useState("");
  useEffect(() => {
    let alive = true;
    getGraduateNotices(name).then((found) => { if (alive) setRows(found); }, (err) => { if (alive) setError(messageOf(err)); });
    return () => { alive = false; };
  }, [name]);
  if (error) return <p className={a.none} role="alert">{error}</p>;
  if (rows === null) return <ul className={s.notices} inert>{THREE.map((i) => <li key={i}><a><Skeleton w="80%" /><small><Skeleton w="6em" /></small></a></li>)}</ul>;
  if (rows.length === 0) return <p className={a.none}>새 공지가 올라오면 여기에 보여요.</p>;
  return <ul className={s.notices}>{rows.map((n) => <li key={n.id}><Link href={`/notices/${n.id}`}>{n.title}<small>{postedLabel(n.postedAt)}</small></Link></li>)}</ul>;
}

/** 대학원 안내: 접수 중인 모집, 대학원 소개, 고른 대학원의 공지. 끝난 모집은 보이지 않는다. */
export default function GraduatePage() {
  const [schools, setSchools] = useState<GraduateSchool[] | null>(null);
  const [error, setError] = useState("");
  const [picked, setPicked] = useState("일반대학원");
  const [today] = useState(() => localDate());
  useEffect(() => { getGraduateSchools().then(setSchools, (err) => setError(messageOf(err))); }, []);

  if (error) return <LoadFailed title="대학원 정보를 불러오지 못했어요" desc={error} />;
  const rounds = (schools ?? []).flatMap((school) => school.recruitments.map((round) => ({ school, round })));
  const cards = (state: Recruitment["state"]) => rounds.filter((r) => r.round.state === state).map((r) => <RoundCard key={`${r.school.name} ${r.round.name}`} {...r} today={today} />);
  const open = cards("OPEN"), later = cards("NOT_YET"), unknown = cards("UNKNOWN");
  return (
    <div className={`${a.page} ${s.page}`}>
      <h1>대학원</h1>
      <p className={a.sub}>대학원 홈페이지에서 AI가 뽑은 내용이에요. 지원하기 전에 원문을 꼭 확인해 주세요.</p>
      <p className={s.labs}><Link href="/graduate/labs">대학원 연구실 찾기</Link><Link href="/graduate/recruits">연구실 모집 글 보기</Link></p>

      <section className={a.sec}>
        <h2>지금 접수하고 있어요</h2>
        {schools === null ? (
          <ul className={s.cards} inert>{THREE.map((i) => <li key={i}><strong><Skeleton w="5em" /></strong><h3><Skeleton w="7em" /></h3><p><Skeleton w="60%" /></p><dl><div><dt><Skeleton w="4em" /></dt><dd><Skeleton w="70%" /></dd></div></dl></li>)}</ul>
        ) : open.length > 0 ? <ul className={s.cards}>{open}</ul> : <p className={a.none}>새 모집이 시작되면 여기에 보여요. 지난 모집은 대학원 원문에서 볼 수 있어요.</p>}
      </section>
      {later.length > 0 ? <section className={a.sec}><h2>곧 접수를 시작해요</h2><ul className={s.cards}>{later}</ul></section> : null}
      {unknown.length > 0 ? <section className={a.sec}><h2>접수 기간을 원문에서 확인해 주세요</h2><ul className={s.cards}>{unknown}</ul></section> : null}

      <section className={a.sec}>
        <h2>대학원 소개</h2>
        <ul className={s.schools}>
          {schools === null ? THREE.map((i) => <li key={i}><h3><Skeleton w="7em" /></h3><p><Skeleton w="90%" /></p></li>) : schools.map((school) => (
            <li key={school.name}>
              <h3>{school.name}</h3>
              {school.introduction ? (
                <>
                  <p>{school.introduction}</p>
                  <Departments names={school.departments} />
                  <a href={school.introductionUrl!} target="_blank" rel="noopener noreferrer" aria-label={`${school.name} 소개 원문 보기`}>소개 원문 보기</a>
                  <a href={school.admissionUrl!} target="_blank" rel="noopener noreferrer" aria-label={`${school.name} 모집 원문 보기`}>모집 원문 보기</a>
                </>
              ) : <p>소개를 모으고 있어요. 나중에 다시 열어 주세요.</p>}
            </li>
          ))}
        </ul>
      </section>

      {schools === null ? null : (
        <section className={a.sec}>
          <h2>대학원 공지</h2>
          <div className={s.pick} role="group" aria-label="대학원 고르기">
            {schools.map(({ name }) => <Chip key={name} selected={picked === name} onClick={() => setPicked(name)}>{name}</Chip>)}
          </div>
          <Notices key={picked} name={picked} />
        </section>
      )}
    </div>
  );
}
