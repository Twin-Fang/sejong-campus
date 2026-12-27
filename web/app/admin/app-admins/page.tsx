"use client";

import { Button, Modal, Paper, Table, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { addAppAdmin, findAppAdminCandidate, getAppAdmins, removeAppAdmin, type AppAdmin, type AppAdminCandidate } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { useFail, useLoad } from "../useLoad";

const CLOSE = { "aria-label": "닫기" };

/** 앱에서 급한 설정과 신고를 처리할 학생을 정한다 */
export default function AppAdminsPage() {
  const fail = useFail(), { data, error, reload } = useLoad(getAppAdmins);
  const [busy, setBusy] = useState(false);
  const [adding, setAdding] = useState(false), [studentId, setStudentId] = useState("");
  const [found, setFound] = useState<AppAdminCandidate | null>(null), [invalid, setInvalid] = useState("");
  const [removing, setRemoving] = useState<AppAdmin | null>(null);

  function type(next: string) {
    setStudentId(next);
    setFound(null);
    setInvalid("");
  }
  async function act(action: () => Promise<unknown>, onError: (message: string) => void) {
    setBusy(true);
    try {
      await action();
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) onError(message);
    } finally {
      setBusy(false);
    }
  }
  function submit(e: FormEvent) {
    e.preventDefault();
    void act(async () => {
      if (!found) { setFound(await findAppAdminCandidate(studentId)); return; }
      await addAppAdmin(found.memberId);
      setAdding(false);
      toast("관리자로 등록했어요");
      void reload();
    }, setInvalid);
  }
  const remove = (it: AppAdmin) => act(async () => {
    await removeAppAdmin(it.memberId);
    setRemoving(null);
    toast("관리자에서 뺐어요");
    void reload();
  }, toastError);

  return (
    <>
      <p className={s.meta} style={{ maxWidth: 720 }}>여기 있는 학번으로 로그인하면 앱의 내 정보에 관리가 보여요. 문의, 신고, 신청을 처리하고 앱 점검 같은 급한 설정을 바꿀 수 있어요. 알림을 받을 사람은 관리자 알림에서 따로 정해요.</p>
      <div className={s.buttons} style={{ marginBottom: 16 }}><Button onClick={() => { type(""); setAdding(true); }}>관리자 등록하기</Button></div>
      {error ? <p role="alert">{error}</p> : !data ? <p role="status">불러오고 있어요</p> : !data.length ? <p className={s.empty}>앱에서 급한 일을 처리할 사람을 등록해 보세요</p> : (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>학생</Table.Th><Table.Th>등록한 때</Table.Th><Table.Th>마지막으로 관리 화면을 연 때</Table.Th><Table.Th>관리</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>
              {data.map((it) => (
                <Table.Tr key={it.memberId}>
                  <Table.Td><strong>{it.name}</strong><p className={s.meta}>{[it.studentId, it.major].filter(Boolean).join(" · ")}</p></Table.Td>
                  <Table.Td>{fullTime(it.registeredAt)}<p className={s.meta}>{it.registeredBy} 님이 등록했어요</p></Table.Td>
                  <Table.Td>{it.lastOpenedAt ? fullTime(it.lastOpenedAt) : "아직 열지 않았어요"}</Table.Td>
                  <Table.Td><Button size="compact-md" variant="default" disabled={busy} onClick={() => setRemoving(it)}>빼기</Button></Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      )}
      <Modal opened={adding} onClose={() => setAdding(false)} title="관리자 등록하기" centered closeButtonProps={CLOSE}>
        <form className={s.form} onSubmit={submit}>
          <TextInput label="학번" inputMode="numeric" autoComplete="off" maxLength={20} data-autofocus value={studentId} error={invalid} onChange={(e) => type(e.currentTarget.value)} />
          {found ? <Paper role="status" bg="var(--seed-color-bg-neutral-weak)" px={16} py={14}><strong>{found.name}</strong><p className={s.meta}>{[found.major, "이 학생이 맞으면 등록해 주세요"].filter(Boolean).join(" · ")}</p></Paper> : null}
          <div className={s.confirm}><Button variant="default" onClick={() => setAdding(false)}>닫기</Button><Button type="submit" loading={busy} disabled={!studentId.trim()}>{found ? "등록하기" : "학생 찾기"}</Button></div>
        </form>
      </Modal>
      <Modal opened={!!removing} onClose={() => setRemoving(null)} title={`${removing?.name ?? ""} 님을 관리자에서 뺄까요?`} centered closeButtonProps={CLOSE}>
        <div className={s.form}>
          <span>바로 앱의 관리 화면을 쓸 수 없어요. 학생으로는 그대로 쓸 수 있고, 언제든 다시 등록할 수 있어요.</span>
          {data?.length === 1 ? <span><strong>마지막 관리자예요.</strong> 빼면 앱에서 점검을 끌 사람이 없어요. 웹에서는 계속 할 수 있어요.</span> : null}
          <div className={s.confirm}><Button variant="default" onClick={() => setRemoving(null)}>닫기</Button><Button loading={busy} onClick={() => { if (removing) void remove(removing); }}>빼기</Button></div>
        </div>
      </Modal>
    </>
  );
}
