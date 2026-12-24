"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Dialog } from "@/components/Dialog";
import { ANSWER_REASONS } from "@/lib/answerReport";
import { ApiError, reportAnswer, type AnswerReportReason } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import s from "@/app/(app)/search/search.module.css";

/** 답변 아래의 신고 버튼. 이유를 하나 골라야 보낼 수 있고, 신고한 답변은 다시 신고하지 않는다. */
export function ReportAnswer({ historyId, reported }: { historyId: string; reported: boolean }) {
  const [open, setOpen] = useState(false);
  const [reason, setReason] = useState<AnswerReportReason | null>(null);
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState(reported);

  async function send() {
    if (!reason) return;
    setBusy(true);
    try {
      await reportAnswer(historyId, reason);
      setDone(true);
      setOpen(false);
      toast("신고했어요. 확인할게요.");
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 신고하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  if (done) return <p className={s.report}>신고한 답변이에요</p>;
  return (
    <>
      <button type="button" className={s.report} onClick={() => setOpen(true)}>답변 신고하기</button>
      <Dialog open={open} onClose={() => setOpen(false)} title="이 답변에 어떤 문제가 있어요?" actions={<>
        <Button onClick={() => setOpen(false)}>닫기</Button>
        <Button variant="main" disabled={!reason || busy} onClick={() => void send()}>신고하기</Button>
      </>}>
        <span className={s.reasons}>
          {(Object.keys(ANSWER_REASONS) as AnswerReportReason[]).map((key) => <Chip key={key} selected={reason === key} onClick={() => setReason(key)}>{ANSWER_REASONS[key]}</Chip>)}
        </span>
      </Dialog>
    </>
  );
}
