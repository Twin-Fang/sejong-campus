"use client";

import { Button, Paper, Table, Textarea, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { Dialog } from "@/components/Dialog";
import { getServiceMessages, sendServiceMessage } from "@/lib/api";
import { toast } from "@/lib/toast";
import { formatTime } from "../settings/formatTime";
import { useFail, useLoad } from "../useLoad";
import s from "./messages.module.css";
import { NotificationStats } from "./NotificationStats";

const TITLE_MAX = 50;
const BODY_MAX = 200;

export default function ServiceMessagesPage() {
  const { data, setData, error, reload } = useLoad(getServiceMessages);
  const fail = useFail();
  const [title, setTitle] = useState("");
  const [body, setBody] = useState("");
  const [confirm, setConfirm] = useState(false);
  const [busy, setBusy] = useState(false);
  const [sendError, setSendError] = useState("");

  function submit(e: FormEvent) {
    e.preventDefault();
    setSendError("");
    setConfirm(true);
  }
  async function send() {
    setConfirm(false);
    setBusy(true);
    try {
      const sent = await sendServiceMessage({ title, body });
      setData((now) => now && { ...now, messages: [sent, ...now.messages] });
      setTitle("");
      setBody("");
      toast(`학생 ${sent.recipients}명에게 보냈어요`);
    } catch (err) {
      setSendError(fail(err, "지금은 보내지 못했어요. 잠시 뒤 다시 시도해 주세요."));
    } finally {
      setBusy(false);
    }
  }

  if (error) return <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  return (
    <>
      <p className={s.lead}>점검이나 장애처럼 꼭 알려야 하는 소식을 앱 알림으로 보내요. 광고는 보낼 수 없어요.</p>
      <Paper component="form" withBorder p="lg" className={s.form} onSubmit={submit}>
        <TextInput label="제목" placeholder="오늘 밤 점검해요" value={title} maxLength={TITLE_MAX} onChange={(e) => setTitle(e.currentTarget.value)} />
        <Textarea label="내용" placeholder="밤 11시부터 30분 동안 앱을 쓸 수 없어요." description={`${body.length}/${BODY_MAX}자`} inputWrapperOrder={["label", "input", "description", "error"]}
          value={body} maxLength={BODY_MAX} autosize minRows={3} onChange={(e) => setBody(e.currentTarget.value)} />
        {sendError ? <p className={s.bad} role="alert">{sendError}</p> : null}
        <div className={s.acts}>
          <p>지금 보내면 학생 {data.recipients}명이 받아요</p>
          <Button type="submit" loading={busy} disabled={!title.trim() || !body.trim() || !data.recipients}>보내기</Button>
        </div>
      </Paper>
      <h2 className={s.heading}>최근 2주 동안 보낸 앱 알림</h2>
      <NotificationStats />
      <h2 className={s.heading}>보낸 공지</h2>
      {!data.messages.length ? <p>공지를 보내면 여기에 모여요</p> : (
        <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
          <Table.Thead><Table.Tr><Table.Th>공지</Table.Th><Table.Th>받은 학생</Table.Th><Table.Th>보낸 때</Table.Th></Table.Tr></Table.Thead>
          <Table.Tbody>
            {data.messages.map((m) => (
              <Table.Tr key={m.id}>
                <Table.Td><strong>{m.title}</strong><p className={s.meta}>{m.body}</p></Table.Td>
                <Table.Td>학생 {m.recipients}명<p className={s.meta}>푸시를 받은 기기 {m.delivered}대</p></Table.Td>
                <Table.Td>{formatTime(m.createdAt)}<p className={s.meta}>{m.sentBy} 님</p></Table.Td>
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
      )}
      <Dialog open={confirm} onClose={() => setConfirm(false)} title={`학생 ${data.recipients}명에게 보낼까요?`}
        actions={<><Button variant="default" onClick={() => setConfirm(false)}>닫기</Button><Button onClick={() => void send()}>보내기</Button></>}>
        보낸 알림은 되돌릴 수 없어요.
      </Dialog>
    </>
  );
}
