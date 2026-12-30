"use client";

import { Badge, Button, Modal, Paper, Textarea } from "@mantine/core";
import { use, useCallback, useState } from "react";
import { getAdminEmoticonPack, putAdminEmoticonPack, putAdminEmoticonStatus, type AdminEmoticonPack, type EmoticonStatus } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { AdminLink as Link } from "../../AdminLink";
import { refreshPending } from "../../AdminNav";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { useFail, useLoad } from "../../useLoad";
import { PackForm } from "../PackForm";

const STATUS: Record<EmoticonStatus, string> = { PENDING: "확인할 신청", APPROVED: "공개 중", REJECTED: "돌려보낸 신청", CLOSED: "내린 이모티콘", BLOCKED: "막은 이모티콘" };
type Asked = { status: EmoticonStatus; title: string; desc: string; action: string; done: string };
const CLOSE: Asked = { status: "CLOSED", title: "이 이모티콘을 내릴까요?", desc: "새로 받을 수 없게 돼요. 이미 받은 학생은 계속 쓰고, 보낸 메시지에도 그대로 보여요.", action: "내리기", done: "이모티콘을 내렸어요" };
const BLOCK: Asked = { status: "BLOCKED", title: "이 이모티콘을 막을까요?", desc: "이미 받은 학생도 쓸 수 없고, 보낸 메시지에서도 가려져요. 다시 공개하면 모두 돌아와요.", action: "막기", done: "이모티콘을 막았어요" };

/** 묶음 하나. 신청을 확인하고, 고치고, 내리거나 막는다 */
export default function EmoticonPackAdminPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), fail = useFail();
  const { data: pack, setData, error, reload } = useLoad(useCallback(() => getAdminEmoticonPack(id), [id]));
  const [busy, setBusy] = useState(false), [rejecting, setRejecting] = useState(false), [reason, setReason] = useState(""), [asked, setAsked] = useState<Asked | null>(null);
  if (error) return <p role="alert">{error}</p>;
  if (!pack) return <p role="status">불러오고 있어요</p>;
  async function act(action: () => Promise<AdminEmoticonPack>, done: string) {
    setBusy(true);
    try {
      setData(await action());
      toast(done);
      setRejecting(false);
      setAsked(null);
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
      // 그사이 바뀌었으면 바뀐 내용을 보여 준다
      await reload();
    }
    refreshPending();
    setBusy(false);
  }
  const { status, version } = pack, change = (next: EmoticonStatus, done: string, rejectReason: string | null = null) => act(() => putAdminEmoticonStatus(id, { status: next, rejectReason, version }), done);
  return (
    <>
      <Link href="/admin/emoticons" className={s.back}>이모티콘 목록</Link>
      <div className={s.head}>
        <h1>{pack.name}</h1><Badge color={status === "APPROVED" ? "crimson" : "gray"}>{STATUS[status]}</Badge>
        <div className={s.acts}>
          {status === "PENDING" ? <Button variant="default" disabled={busy} onClick={() => { setReason(""); setRejecting(true); }}>돌려보내기</Button> : null}
          {status === "APPROVED" ? <Button variant="default" disabled={busy} onClick={() => setAsked(CLOSE)}>내리기</Button> : null}
          {status === "APPROVED" || status === "CLOSED" ? <Button variant="default" disabled={busy} onClick={() => setAsked(BLOCK)}>막기</Button> : null}
          {status === "APPROVED" ? null : <Button disabled={busy} onClick={() => void change("APPROVED", "이모티콘을 공개했어요")}>{pack.publishedAt ? "다시 공개하기" : "승인하고 공개하기"}</Button>}
        </div>
      </div>
      <Paper withBorder component="section" className={s.panel}>
        <dl className={s.facts}>
          <div><dt>신청한 학생</dt><dd>{pack.applicant ? <Link href={`/admin/members/${pack.applicant.memberId}`}>{pack.applicant.studentId} {pack.applicant.name}</Link> : "–"}</dd></div>
          <div><dt>받은 학생</dt><dd>{pack.receivedCount.toLocaleString("ko-KR")}명</dd></div>
          <div><dt>{pack.applicant ? "신청한 때" : "만든 때"}</dt><dd>{fullTime(pack.createdAt)}</dd></div>
          <div><dt>마지막 처리</dt><dd>{pack.handledAt ? `${fullTime(pack.handledAt)} ${pack.handledBy ? `${pack.handledBy} 님` : "만든 학생이 내림"}` : "–"}</dd></div>
          {pack.rejectReason ? <div><dt>돌려보낸 이유</dt><dd>{pack.rejectReason}</dd></div> : null}
        </dl>
      </Paper>
      <Paper withBorder component="section" className={s.panel}><h2>이모티콘 고치기</h2><PackForm key={version} pack={pack} busy={busy} onSave={(body) => void act(() => putAdminEmoticonPack(id, body), "이모티콘을 고쳤어요")} /></Paper>
      <Modal opened={rejecting} onClose={() => setRejecting(false)} title={`${pack.name} 신청을 돌려보낼까요?`} centered closeButtonProps={{ "aria-label": "닫기" }}>
        <Textarea label="돌려보내는 이유" description="신청한 학생에게 그대로 보여요" maxLength={200} autosize minRows={3} value={reason} onChange={(e) => setReason(e.currentTarget.value)} />
        <div className={s.confirm} style={{ marginTop: 16 }}>
          <Button variant="default" onClick={() => setRejecting(false)}>닫기</Button>
          <Button loading={busy} disabled={!reason.trim()} onClick={() => void change("REJECTED", "신청을 돌려보냈어요", reason.trim())}>돌려보내기</Button>
        </div>
      </Modal>
      <Modal opened={!!asked} onClose={() => setAsked(null)} title={asked?.title} centered closeButtonProps={{ "aria-label": "닫기" }}>
        <p>{asked?.desc}</p>
        <div className={s.confirm}>
          <Button variant="default" onClick={() => setAsked(null)}>닫기</Button>
          <Button loading={busy} onClick={() => { if (asked) void change(asked.status, asked.done); }}>{asked?.action}</Button>
        </div>
      </Modal>
    </>
  );
}
