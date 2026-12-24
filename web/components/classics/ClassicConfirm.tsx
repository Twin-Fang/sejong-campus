"use client";

import { useState } from "react";
import a from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import c from "@/components/classroom/classroom.module.css";
import { Icon } from "@/components/Icon";
import { StepBar } from "@/components/StepBar";
import { ApiError, reserveClassicExam, SCHOOL_LOGIN_REQUIRED, type ClassicBook } from "@/lib/api";
import { dayOf } from "@/lib/classrooms";
import { toast } from "@/lib/toast";
import type { PickedExam } from "./ClassicFlow";
import s from "./classics.module.css";

/** 고른 것을 확인하고 예약한다. onLeave는 예약했거나 결과를 확인하러 현황으로 돌아갈 때 부른다. */
export function ClassicConfirm({ book, exam, onBack, onFull, onDisconnected, onLeave }: { book: ClassicBook; exam: PickedExam; onBack: () => void; onFull: () => void; onDisconnected: () => void; onLeave: () => void }) {
  const [busy, setBusy] = useState(false), [error, setError] = useState<{ reason: string; message: string } | null>(null);
  const { day, weekday } = dayOf(exam.date);
  async function reserve() {
    if (busy) return;
    setBusy(true);
    setError(null);
    try {
      await reserveClassicExam({ bookCode: book.code, examId: exam.id, date: exam.date });
      toast("시험을 예약했어요");
      onLeave();
    } catch (err) {
      if (err instanceof ApiError && err.reason === SCHOOL_LOGIN_REQUIRED) return onDisconnected();
      setError(err instanceof ApiError ? { reason: err.reason, message: err.message } : { reason: "", message: "잠시 뒤 다시 시도해 주세요." });
      setBusy(false);
    }
  }
  // 예약이 됐는지 모를 때와 자리가 찼을 때에는 같은 예약을 다시 보내지 않게 한다
  const unconfirmed = error !== null && ["RESERVATION_UNCONFIRMED", "NO_SERVER"].includes(error.reason);
  return (
    <div className={a.page}>
      <button type="button" className={c.back} onClick={onBack}><Icon name="arrow" />뒤로</button>
      <StepBar step={3} total={3} />
      <h1 className={s.title}>이대로 예약할까요?</h1>
      <dl className={c.info}>
        <div><dt>책</dt><dd>{book.title}</dd></div>
        <div><dt>영역</dt><dd>{book.area}</dd></div>
        <div><dt>시간</dt><dd>{Number(exam.date.slice(5, 7))}월 {day}일({weekday}) {exam.start}</dd></div>
        <div><dt>장소</dt><dd>{exam.place}</dd></div>
      </dl>
      <section className={a.sec}>
        <h2>예약하기 전에 알아 두세요</h2>
        <ul className={c.notes}>
          {book.state === "RETRY" ? <li><b className={s.last}>이 책은 이번이 마지막 기회예요.</b></li> : <li>이 책은 두 번까지 볼 수 있어요.</li>}
          <li>시험을 보지 않으면 기회가 한 번 줄고, 한 달 동안 예약할 수 없어요.</li>
          <li>10문제를 10분 동안 풀고, 50점부터 합격이에요.</li>
          <li>예약은 일주일에 한 번 할 수 있고, 시험 전날까지 취소할 수 있어요.</li>
          <li>신분증을 꼭 가져가세요. {exam.start}부터는 들어갈 수 없어요.</li>
        </ul>
        <p className={c.error} role="alert">{error?.message}</p>
        {unconfirmed ? <Button variant="main" onClick={onLeave}>내 예약 확인하기</Button>
          : error?.reason === "EXAM_FULL" ? <Button variant="main" onClick={onFull}>다른 시간 고르기</Button>
          : <Button variant="main" disabled={busy} onClick={reserve}>{busy ? "예약하고 있어요" : "예약하기"}</Button>}
      </section>
    </div>
  );
}
