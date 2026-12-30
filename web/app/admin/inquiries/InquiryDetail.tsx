"use client";

import { Textarea } from "@mantine/core";
import { useState } from "react";
import { Button } from "@/components/Button";
import { InquiryPhotos } from "@/components/inquiry/InquiryPhotos";
import q from "@/components/inquiry/inquiry.module.css";
import { adminInquiryImageUrl, answerInquiry, putInquiryStatus, type AdminInquiry } from "@/lib/api";
import { AdminLink as Link } from "../AdminLink";
import c from "../community/community.module.css";
import s from "../notices/review.module.css";
import { formatTime } from "../settings/formatTime";
import { TypeLine } from "./InquiryList";

const MAX_LENGTH = 2000;

export function InquiryDetail({ found, busy, run }: { found: AdminInquiry; busy: boolean; run: (work: () => Promise<unknown>, done: string) => Promise<void> }) {
  const { inquiry, sender, version } = found, { id, status } = inquiry;
  const [answer, setAnswer] = useState("");
  const environment = [found.client, found.device].filter(Boolean).join(" · ");
  const change = (label: string, next: "IN_PROGRESS" | "DONE", done: string) => <Button disabled={busy} onClick={() => void run(() => putInquiryStatus(id, next, version), done)}>{label}</Button>;
  return (
    <article>
      <TypeLine type={inquiry.type} />
      <div className={s.meta}>{formatTime(inquiry.createdAt)}</div>
      <p className={c.content} style={{ marginBottom: 14 }}>{inquiry.content}</p>
      <InquiryPhotos images={inquiry.images} urlOf={(fileId) => adminInquiryImageUrl(id, fileId)} />
      <dl className={c.info}>
        <div><dt>보낸 학생</dt><dd><Link href={`/admin/members/${sender.memberId}`}>{sender.studentId} {sender.name}</Link>{sender.major ? <small>{sender.major}</small> : null}</dd></div>
        {environment || found.screen ? <div><dt>함께 보낸 정보</dt><dd>{environment}{found.screen ? <small>보던 화면: {found.screen}</small> : null}</dd></div> : null}
      </dl>
      {inquiry.answer ? (
        <>
          <section className={q.answer} style={{ marginTop: 18 }}><h3>보낸 답변</h3><p>{inquiry.answer}</p></section>
          <p className={s.done}>{found.answeredBy} 님이 {formatTime(inquiry.answeredAt!)}에 답변했어요.</p>
        </>
      ) : status === "DONE" ? <p className={s.done}>{found.handledBy} 님이 {formatTime(found.handledAt!)}에 답변 없이 처리했어요.</p> : (
        <div className={q.reply}>
          <Textarea label="답변" autosize minRows={4} maxRows={16} maxLength={MAX_LENGTH} value={answer} onChange={(e) => setAnswer(e.currentTarget.value)} />
          <p className={q.note}>보내면 학생의 알림함과 앱 푸시로 알려요. 보낸 뒤에는 고칠 수 없어요.</p>
        </div>
      )}
      <div className={s.acts}>
        {status === "OPEN" ? change("처리 중으로 바꾸기", "IN_PROGRESS", "처리 중으로 바꿨어요") : null}
        {status === "DONE" ? change("처리 중으로 되돌리기", "IN_PROGRESS", "처리 중으로 되돌렸어요")
          : change(inquiry.answer ? "처리함으로 바꾸기" : "답변 없이 처리하기", "DONE", "처리함으로 바꿨어요")}
        {status !== "DONE" && !inquiry.answer ? <Button variant="main" className={s.primary} disabled={busy || !answer.trim()} onClick={() => void run(() => answerInquiry(id, answer, version), "답변을 보냈어요")}>답변 보내기</Button> : null}
      </div>
    </article>
  );
}
