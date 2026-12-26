import { useState } from "react";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import { reportStudentNews } from "@/lib/api";
import { attempt } from "@/lib/community";
import { REASONS } from "@/lib/studentNews";
import { toast } from "@/lib/toast";
import s from "./studentNews.module.css";

export function ReportSheet({ id, onClose, onDone }: { id: string; onClose: () => void; onDone: () => void }) {
  const [reason, setReason] = useState(REASONS[0].value), [busy, setBusy] = useState(false);
  async function send() {
    setBusy(true);
    if (await attempt(() => reportStudentNews(id, reason))) { toast("신고했어요. 확인할게요."); onDone(); }
    else setBusy(false);
  }
  return (
    <Sheet title="이 소식에 어떤 문제가 있어요?" onClose={onClose} action={<Button variant="danger" disabled={busy} onClick={() => void send()}>신고하기</Button>}
      form={<fieldset className={s.by} aria-label="신고하는 까닭">{REASONS.map((it) => <label key={it.value}><input type="radio" name="reason" checked={reason === it.value} onChange={() => setReason(it.value)} />{it.label}</label>)}</fieldset>} />
  );
}
