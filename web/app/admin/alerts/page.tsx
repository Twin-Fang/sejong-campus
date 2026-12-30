"use client";

import { Button, Checkbox, Modal, Table, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { deleteAlertContact, getAlertContacts, saveAlertContact, testAlertContact, type AlertContact, type AlertContactInput, type AlertDelivery } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { AdminLink as Link } from "../AdminLink";
import s from "../members/members.module.css";
import { useFail, useLoad } from "../useLoad";

const EMPTY: AlertContactInput = { name: "", email: "", studentId: "", mailEnabled: true, pushEnabled: true };
const CLOSE = { "aria-label": "닫기" };
const MAIL: Record<AlertDelivery["mail"], string> = {
  SENT: "메일을 보냈어요", OFF: "메일은 꺼 뒀어요", NOT_READY: "설정에 보내는 Gmail 계정을 먼저 넣어 주세요",
  WRONG_ACCOUNT: "Gmail 주소나 앱 비밀번호가 달라요. 설정에서 확인해 주세요", FAILED: "메일을 보내지 못했어요. 받는 주소를 확인해 주세요",
};

function pushState({ pushEnabled, studentId, devices }: AlertContact) {
  if (!pushEnabled) return "꺼 뒀어요";
  return `${studentId} · ${devices === null ? "앱에서 가입하면 받을 수 있어요" : devices ? `기기 ${devices}대` : "앱에서 로그인하면 받을 수 있어요"}`;
}

/** 오류와 처리할 일을 메일과 앱 푸시로 받을 관리자를 정한다 */
export default function AlertContactsPage() {
  const fail = useFail(), { data, error, reload } = useLoad(getAlertContacts);
  const [busy, setBusy] = useState(false), [result, setResult] = useState("");
  /** id가 null이면 새 사람이다 */
  const [editing, setEditing] = useState<{ id: string | null; input: AlertContactInput } | null>(null);
  const [removing, setRemoving] = useState<AlertContact | null>(null);
  const change = (next: Partial<AlertContactInput>) => setEditing((now) => now && { ...now, input: { ...now.input, ...next } });

  async function act(action: () => Promise<unknown>, done?: string) {
    setBusy(true);
    try {
      await action();
      if (done) toast(done);
      setEditing(null);
      setRemoving(null);
      void reload();
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }
  function save(e: FormEvent) {
    e.preventDefault();
    if (editing) void act(() => saveAlertContact(editing.id, editing.input), "저장했어요");
  }
  const test = (it: AlertContact) => act(async () => {
    setResult("");
    const { mail, pushed } = await testAlertContact(it.id);
    setResult(`${it.name} 님: ${MAIL[mail]} · ${!it.pushEnabled ? "푸시는 꺼 뒀어요" : pushed ? `푸시를 기기 ${pushed}대에 보냈어요` : "푸시를 받을 기기를 찾지 못했어요"}`);
  });

  return (
    <>
      <p className={s.meta}>서버 오류와 오류 제보는 바로, 처리할 일과 챙길 설정은 아침 9시에 모아서 보내요.</p>
      {data && !data.mailReady ? <p role="status">메일을 보내려면 <Link href="/admin/settings">설정</Link>의 관리자 메일에 Gmail 주소와 앱 비밀번호를 넣어 주세요.</p> : null}
      <div className={s.buttons} style={{ marginBottom: 16 }}><Button onClick={() => setEditing({ id: null, input: EMPTY })}>받는 사람 추가하기</Button></div>
      {error ? <p role="alert">{error}</p> : !data ? <p role="status">불러오고 있어요</p> : !data.contacts.length ? <p className={s.empty}>알림을 받을 관리자를 추가해 보세요</p> : (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>이름</Table.Th><Table.Th>메일</Table.Th><Table.Th>앱 푸시</Table.Th><Table.Th>관리</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>
              {data.contacts.map((it) => (
                <Table.Tr key={it.id}>
                  <Table.Td><strong>{it.name}</strong></Table.Td>
                  <Table.Td>{it.mailEnabled ? it.email : "꺼 뒀어요"}</Table.Td>
                  <Table.Td>{pushState(it)}</Table.Td>
                  <Table.Td>
                    <Button size="compact-md" mr={8} disabled={busy} onClick={() => void test(it)}>시험 발송하기</Button>
                    <Button size="compact-md" variant="default" mr={8} disabled={busy} onClick={() => setEditing({ id: it.id, input: { name: it.name, email: it.email, studentId: it.studentId, mailEnabled: it.mailEnabled, pushEnabled: it.pushEnabled } })}>고치기</Button>
                    <Button size="compact-md" variant="default" disabled={busy} onClick={() => setRemoving(it)}>빼기</Button>
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      )}
      <p role="status">{result}</p>
      <Modal opened={!!editing} onClose={() => setEditing(null)} title={editing?.id ? "받는 사람 고치기" : "받는 사람 추가하기"} centered closeButtonProps={CLOSE}>
        {editing ? (
          <form className={s.form} onSubmit={save}>
            <TextInput label="이름" required maxLength={30} value={editing.input.name} onChange={(e) => change({ name: e.currentTarget.value })} />
            <Checkbox label="메일로 받기" checked={editing.input.mailEnabled} onChange={(e) => change({ mailEnabled: e.currentTarget.checked })} />
            <TextInput label="메일 주소" description="Gmail이 아니어도 돼요" type="email" required={editing.input.mailEnabled} maxLength={255} value={editing.input.email} onChange={(e) => change({ email: e.currentTarget.value })} />
            <Checkbox label="앱 푸시로 받기" checked={editing.input.pushEnabled} onChange={(e) => change({ pushEnabled: e.currentTarget.checked })} />
            <TextInput label="학번" description="이 학번으로 로그인한 앱에 보내요" required={editing.input.pushEnabled} maxLength={20} value={editing.input.studentId} onChange={(e) => change({ studentId: e.currentTarget.value })} />
            <div className={s.confirm}><Button variant="default" onClick={() => setEditing(null)}>닫기</Button><Button type="submit" loading={busy}>저장하기</Button></div>
          </form>
        ) : null}
      </Modal>
      <Modal opened={!!removing} onClose={() => setRemoving(null)} title={`${removing?.name ?? ""} 님을 뺄까요?`} centered closeButtonProps={CLOSE}>
        <div className={s.form}>
          <span>이제 관리자 알림을 받지 않아요. 언제든 다시 추가할 수 있어요.</span>
          <div className={s.confirm}><Button variant="default" onClick={() => setRemoving(null)}>닫기</Button><Button loading={busy} onClick={() => { if (removing) void act(() => deleteAlertContact(removing.id), "받는 사람에서 뺐어요"); }}>빼기</Button></div>
        </div>
      </Modal>
    </>
  );
}
