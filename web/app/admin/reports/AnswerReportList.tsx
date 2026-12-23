"use client";

import { Button } from "@mantine/core";
import Link from "next/link";
import { useCallback, useState } from "react";
import { ANSWER_REASONS } from "@/lib/answerReport";
import { getAnswerReports, putAnswerReportStatus, type AnswerReport, type AnswerReportStatus } from "@/lib/api";
import { toast } from "@/lib/toast";
import { ANSWER_REPORTS, setOpenCount } from "../AdminNav";
import { fullTime } from "../members/format";
import m from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { answerText } from "../members/QuestionList";
import { useFail } from "../useLoad";

const DONE: Record<AnswerReportStatus, string> = { OPEN: "처리 전으로 돌렸어요", RESOLVED: "처리했어요", DISMISSED: "문제없음으로 뒀어요" };

function Report({ report, onChanged }: { report: AnswerReport; onChanged: () => void }) {
  const { question: q, status } = report;
  const fail = useFail();
  const [busy, setBusy] = useState(false);

  async function change(next: AnswerReportStatus) {
    setBusy(true);
    try {
      await putAnswerReportStatus(q.id, next);
      toast(DONE[next]);
      onChanged();
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toast(message);
    } finally {
      setBusy(false);
    }
  }
  return (
    <li>
      <strong>{ANSWER_REASONS[report.reason]}</strong>
      <p className={m.meta}><Link href={`/admin/members/${q.memberId}`}>{q.studentId} {q.name}</Link> 님이 {fullTime(report.reportedAt)}에 신고했어요</p>
      <p>{q.question}</p>
      <p className={m.answer}>{answerText(q)}</p>
      {q.response.sources.length ? <p className={m.meta}>출처: {q.response.sources.map((x, i) => <span key={x.sid}>{i ? ", " : ""}<a href={x.url} target="_blank" rel="noopener noreferrer">{x.title}</a></span>)}</p> : null}
      {report.handledAt ? <p className={m.meta}>{report.handledBy} 님이 {fullTime(report.handledAt)}에 {status === "RESOLVED" ? "처리했어요" : "문제없음으로 뒀어요"}</p> : null}
      <div className={m.buttons}>
        {status === "OPEN" ? <>
          <Button variant="default" disabled={busy} onClick={() => void change("DISMISSED")}>문제없음</Button>
          <Button disabled={busy} onClick={() => void change("RESOLVED")}>처리했어요</Button>
        </> : <Button variant="default" disabled={busy} onClick={() => void change("OPEN")}>처리 전으로 돌리기</Button>}
      </div>
    </li>
  );
}

export function AnswerReportList({ open }: { open: boolean }) {
  const load = useCallback(async (page: number) => {
    const next = await getAnswerReports(open, page);
    if (open) setOpenCount(next.page.totalElements, ANSWER_REPORTS);
    return next;
  }, [open]);
  return (
    <PagedList load={load} unit="건" empty={open ? "확인할 신고를 모두 봤어요" : "처리한 신고가 여기에 모여요"}>
      {(rows, reload) => <ul className={m.list}>{rows.map((r) => <Report key={r.question.id} report={r} onChanged={reload} />)}</ul>}
    </PagedList>
  );
}
