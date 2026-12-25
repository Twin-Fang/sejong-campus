"use client";

import { useState } from "react";
import a from "@/app/(app)/account.module.css";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/classroom/classroom.module.css";
import type { useSchool } from "@/components/classroom/useSchool";
import { Dialog } from "@/components/Dialog";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, cancelClassicExam, SCHOOL_LOGIN_REQUIRED, type ClassicArea, type ClassicProgress, type ClassicReservation } from "@/lib/api";
import { CLASSICS_URL, leftOf, TOSC_URL } from "@/lib/classics";
import { slotLabel } from "@/lib/classrooms";
import { toast } from "@/lib/toast";
import s from "./classics.module.css";

/** 몇 권이 남았는지, 예약한 시험, SW코딩 졸업인증 안내. hasExam이 null이면 아직 모른다. */
export function ClassicHome({ progress, hasExam, onChanged, onStart }: { progress: ReturnType<typeof useSchool<ClassicProgress>>; hasExam: boolean | null; onChanged: () => void; onStart: () => void }) {
  const { data, error, loading } = progress;
  const left = data?.areas.reduce((sum, it) => sum + leftOf(it), 0) ?? 0, total = data?.areas.reduce((sum, it) => sum + it.required, 0) ?? 0;
  return (
    <div className={a.page}>
      <BackLink className={c.back} />
      {error ? (
        <><h1>인증 현황을 불러오지 못했어요</h1><SectionFailed wide message={error} onRetry={onChanged} /></>
      ) : loading || !data ? (
        <div inert><h1><Skeleton w="8em" /></h1><p className={a.sub}><Skeleton w="60%" /></p>{THREE.map((i) => <p key={i} className={c.hint}><Skeleton h="34px" /></p>)}</div>
      ) : (
        <>
          <h1>{left ? `고전 ${left}권을 더 인증하면 돼요` : "고전독서 인증을 모두 채웠어요"}</h1>
          <p className={a.sub}>{total}권 가운데 {total - left}권을 인증했어요.</p>
          {data.reservations.map((it) => <Reserved key={it.date + it.start} reservation={it} onChanged={onChanged} />)}
          {data.reservations.length ? <section className={a.sec}><h2>영역별 인증</h2><Areas areas={data.areas} /></section> : <Areas areas={data.areas} />}
          {!left ? null : hasExam === false ? <p className={c.hint}>지금은 한 달 안에 열리는 시험이 없어요. 새 시험이 열리면 여기에서 예약할 수 있어요.</p>
            : <Button className={s.start} variant={data.reservations.length ? "neutral" : "main"} onClick={onStart}>{data.reservations.length ? "다른 시험 예약하기" : "시험 볼 책 고르기"}</Button>}
        </>
      )}
      <section className={a.sec} id="coding">
        <h2>SW코딩 졸업인증</h2>
        <p className={a.none}>TOSC 시험에서 인공지능융합대학은 3급, 다른 단과대학은 5급까지 받으면 통과해요. 응시료는 3~5급이 10,000원, 1~2급이 15,000원이에요.</p>
        <p className={c.hint}>과목으로도 인증받을 수 있어요. 인공지능융합대학은 고급C프로그래밍및실습 B0 이상, 다른 단과대학은 K-MOOC:코딩과스토리텔링이에요.</p>
        <a className={`${ui.btn} ${c.wide}`} href={TOSC_URL} target="_blank" rel="noreferrer">TOSC에서 접수하기</a>
      </section>
    </div>
  );
}

function Areas({ areas }: { areas: ClassicArea[] }) {
  return (
    <ul className={s.areas}>
      {areas.map((it) => (
        <li key={it.name}>
          <b>{it.name}</b><span data-need={leftOf(it) ? "" : undefined}>{leftOf(it) ? `${leftOf(it)}권 남았어요` : "다 채웠어요"}</span>
          <div role="img" aria-label={`${it.required}권 중 ${it.certified}권`}>{Array.from({ length: it.required }, (_, i) => <i key={i} data-on={i < it.certified ? "" : undefined} />)}</div>
        </li>
      ))}
    </ul>
  );
}

function Reserved({ reservation: r, onChanged }: { reservation: ClassicReservation; onChanged: () => void }) {
  const [asking, setAsking] = useState(false), [busy, setBusy] = useState(false), [error, setError] = useState("");
  async function cancel() {
    if (busy || !r.id) return;
    setBusy(true);
    setError("");
    try {
      await cancelClassicExam(r.id);
      toast("예약을 취소했어요");
      onChanged();
    } catch (err) {
      // 취소됐는지 모르거나 접속이 끊겼으면 다시 누르게 하지 않고 학교의 내역을 다시 읽는다
      if (err instanceof ApiError && ["CANCEL_UNCONFIRMED", "NO_SERVER", SCHOOL_LOGIN_REQUIRED].includes(err.reason)) {
        if (err.reason !== SCHOOL_LOGIN_REQUIRED) toast("취소됐는지 확인하지 못했어요. 예약이 남아 있는지 봐 주세요.");
        return onChanged();
      }
      setError(err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.");
      setAsking(false);
      setBusy(false);
    }
  }
  return (
    <>
      <section className={a.sec}>
        <p className={c.status}>예약했어요</p>
        <dl className={c.info}>
          <div><dt>책</dt><dd>{r.title}</dd></div>
          <div><dt>시간</dt><dd>{slotLabel(r)}</dd></div>
          <div><dt>장소</dt><dd>{r.place}</dd></div>
        </dl>
        <p className={c.hint}>신분증을 챙겨 {r.start} 전에 들어가 주세요. 시험을 보지 않으면 한 달 동안 예약할 수 없어요.</p>
        <p className={c.error} role="alert">{error}</p>
        {r.cancelable ? <Button className={c.wide} onClick={() => setAsking(true)}>예약 취소하기</Button> : <>
          <p className={c.hint}>시험 당일에는 취소할 수 없어요.</p>
          <a className={`${ui.btn} ${c.wide}`} href={CLASSICS_URL} target="_blank" rel="noreferrer">학교에서 예약 보기</a>
        </>}
      </section>
      <Dialog open={asking} onClose={() => setAsking(false)} title="예약을 취소할까요?" actions={<>
        <Button onClick={() => setAsking(false)}>닫기</Button>
        <Button variant="danger" disabled={busy} onClick={cancel}>{busy ? "취소하고 있어요" : "예약 취소하기"}</Button>
      </>}>{r.title}<br />{slotLabel(r)}</Dialog>
    </>
  );
}
