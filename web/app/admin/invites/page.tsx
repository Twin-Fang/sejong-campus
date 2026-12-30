"use client";

import { Button, Modal, Table, TextInput } from "@mantine/core";
import { useCallback, useState, type FormEvent } from "react";
import { getAdminInvites, takeBackInvite, type AdminInvite } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { AdminLink as Link } from "../AdminLink";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { useFail } from "../useLoad";

const number = (n: number) => n.toLocaleString("ko-KR");

/** 누가 누구를 초대했는지 보고, 부정한 초대면 준 크레딧을 회수한다. */
export default function InvitesPage() {
  const fail = useFail();
  const [query, setQuery] = useState(""), [asked, setAsked] = useState("");
  const [asking, setAsking] = useState<{ invite: AdminInvite; reload: () => void } | null>(null);
  const [reason, setReason] = useState(""), [busy, setBusy] = useState(false);
  const load = useCallback((page: number) => getAdminInvites(asked, page), [asked]);

  async function takeBack(e: FormEvent) {
    e.preventDefault();
    if (!asking) return;
    setBusy(true);
    try {
      await takeBackInvite(asking.invite.id, reason.trim());
      toast("크레딧을 회수했어요");
      setAsking(null);
    } catch (err) {
      const message = fail(err, "지금은 회수하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      asking.reload();
      setBusy(false);
    }
  }
  return (
    <>
      <p>주는 크레딧은 <Link href="/admin/settings">설정</Link>의 크레딧 받기에서 바꿔요. 0이면 주지 않아요.</p>
      <form className={s.search} onSubmit={(e) => { e.preventDefault(); setAsked(query.trim()); }}>
        <TextInput aria-label="학번이나 이름" placeholder="학번이나 이름" value={query} onChange={(e) => setQuery(e.currentTarget.value)} />
        <Button type="submit">찾기</Button>
      </form>
      <PagedList key={asked} load={load} unit="건" empty={asked ? "찾지 못했어요. 학번이나 이름의 앞부분을 확인해 주세요." : "초대받은 학생이 가입하면 여기에 쌓여요"}>
        {(rows, reload) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>가입한 때</Table.Th><Table.Th>초대한 학생</Table.Th><Table.Th>초대받은 학생</Table.Th><Table.Th>회수</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((x) => (
                  <Table.Tr key={x.id}>
                    <Table.Td>{fullTime(x.createdAt)}</Table.Td>
                    <Table.Td><Student id={x.inviterId} name={x.inviterName} studentId={x.inviterStudentId} amount={x.inviterAmount} /></Table.Td>
                    <Table.Td><Student id={x.inviteeId} name={x.inviteeName} studentId={x.inviteeStudentId} amount={x.inviteeAmount} /></Table.Td>
                    <Table.Td className={s.text}>
                      {x.takenAt ? <>초대한 학생 {number(x.inviterTaken)}, 초대받은 학생 {number(x.inviteeTaken)} 회수<br />{fullTime(x.takenAt)} · {x.takenReason}</>
                        : <Button size="compact-md" variant="default" onClick={() => { setReason(""); setAsking({ invite: x, reload }); }}>회수하기</Button>}
                    </Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
      <Modal opened={!!asking} onClose={() => setAsking(null)} title="이 초대의 크레딧을 회수할까요?" centered closeButtonProps={{ "aria-label": "닫기" }}>
        <form className={s.form} onSubmit={(e) => void takeBack(e)}>
          <span>두 학생에게 준 크레딧을 남은 만큼만 회수해요. 산 크레딧은 그대로 두고, 되돌릴 수 없어요.</span>
          <TextInput label="사유 (학생에게도 보여요)" value={reason} onChange={(e) => setReason(e.currentTarget.value)} maxLength={100} required />
          <div className={s.confirm}>
            <Button variant="default" onClick={() => setAsking(null)}>닫기</Button>
            <Button type="submit" loading={busy} disabled={!reason.trim()}>회수하기</Button>
          </div>
        </form>
      </Modal>
    </>
  );
}

function Student({ id, name, studentId, amount }: { id: string | null; name: string | null; studentId: string | null; amount: number }) {
  return <>{id ? <Link href={`/admin/members/${id}`}>{name} · {studentId}</Link> : "탈퇴한 학생"}<br />{amount ? `${number(amount)}크레딧` : "주지 않음"}</>;
}
