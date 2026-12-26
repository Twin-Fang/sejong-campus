import { Button, Modal, Select, Table, TextInput } from "@mantine/core";
import Link from "next/link";
import { useCallback, useState } from "react";
import { copyInvite } from "@/components/meet/copyInvite";
import { adminClubApi, deleteClubManager, type AdminClub, type ClubGrade } from "@/lib/api";
import { GRADE_ABOUT, GRADE_LABELS } from "@/lib/club";
import s from "../../members/members.module.css";
import { useLoad } from "../../useLoad";
import { useAct } from "../useAct";
import { Panel, Waiting, type TabProps } from "./parts";

type Manager = AdminClub["managers"][number];
const GRADES: ClubGrade[] = ["PRESIDENT", "VICE_PRESIDENT", "STAFF"];

/** 권한과 직책을 정한다. manager가 없으면 부원에서 새로 고른다 */
function GradeModal({ club: { managers, members }, manager, busy, onSave, onClose }: { club: AdminClub; manager: Manager | null; busy: boolean; onSave: (memberId: string, body: { grade: ClubGrade; role: string }) => void; onClose: () => void }) {
  const president = managers.find((it) => it.grade === "PRESIDENT"), [memberId, setMemberId] = useState<string | null>(manager?.memberId ?? null);
  const [grade, setGrade] = useState<ClubGrade>(manager?.grade ?? (president ? "STAFF" : "PRESIDENT")), [role, setRole] = useState(manager && manager.role !== GRADE_LABELS[manager.grade] ? manager.role : "");
  const others = members.filter((it) => !managers.some((one) => one.memberId === it.memberId));
  const effect = grade === "PRESIDENT" && president && president.memberId !== memberId ? `지금 회장인 ${president.name} 님은 운영진이 돼요.` : manager?.grade === "PRESIDENT" && grade !== "PRESIDENT" ? "회장이 없는 동아리가 돼요. 다른 사람을 회장으로 정해 주세요." : "";
  return (
    <Modal opened onClose={onClose} title={manager ? `${manager.name} 님의 권한` : "운영진 정하기"} centered closeButtonProps={{ "aria-label": "닫기" }}>
      <form className={s.form} onSubmit={(e) => { e.preventDefault(); if (memberId) onSave(memberId, { grade, role: role.trim() || GRADE_LABELS[grade] }); }}>
        {manager ? null : <Select label="부원" description="부원을 먼저 넣으면 고를 수 있어요" placeholder="이름이나 학번" searchable required nothingFoundMessage="다른 낱말로 찾아보세요" data={others.map((it) => ({ value: it.memberId, label: `${it.name} · ${it.studentId}` }))} value={memberId} onChange={setMemberId} />}
        <Select label="권한" description={GRADE_ABOUT[grade]} allowDeselect={false} data={GRADES.map((it) => ({ value: it, label: GRADE_LABELS[it] }))} value={grade} onChange={(next) => setGrade(next as ClubGrade)} />
        <TextInput label="직책 이름" description="비우면 권한 이름으로 보여요" placeholder="총무" maxLength={20} autoComplete="off" value={role} onChange={(e) => setRole(e.target.value)} />
        {effect ? <p className={s.meta} role="status">{effect}</p> : null}
        <div className={s.confirm}><Button variant="default" onClick={onClose}>닫기</Button><Button type="submit" loading={busy} disabled={!memberId}>저장하기</Button></div>
      </form>
    </Modal>
  );
}

function Invite({ clubId }: { clubId: string }) {
  const { data, error, reload } = useLoad(useCallback(() => adminClubApi.getInvite(clubId), [clubId])), { busy, act, ask, dialog } = useAct();
  if (!data) return <Waiting error={error} />;
  const { path } = data, change = (action: () => Promise<unknown>, done: string) => act(async () => { await action(); await reload(); }, done);
  const renew = () => ask({ title: "링크를 새로 만들까요?", desc: "지금 링크로는 더 들어올 수 없어요. 새 링크를 다시 보내 주세요.", label: "새로 만들기", run: () => change(() => adminClubApi.createInvite(clubId), "새 링크를 만들었어요") });
  const turnOff = () => ask({ title: "초대 링크를 끌까요?", desc: "지금 링크로는 더 들어올 수 없어요. 이미 들어온 부원은 그대로예요.", label: "끄기", run: () => change(() => adminClubApi.deleteInvite(clubId), "초대 링크를 껐어요") });
  return (
    <>
      <p>링크를 연 학생은 로그인하고 바로 부원이 돼요.</p>
      {path ? <p style={{ marginTop: 8, overflowWrap: "anywhere" }}><strong>{location.origin + path}</strong></p> : null}
      <div className={s.buttons}>
        {path ? <><Button onClick={() => copyInvite({ invitePath: path })}>링크 복사하기</Button><Button variant="default" disabled={busy} onClick={renew}>새로 만들기</Button><Button variant="default" disabled={busy} onClick={turnOff}>끄기</Button></>
          : <Button loading={busy} onClick={() => void change(() => adminClubApi.createInvite(clubId), "초대 링크를 켰어요")}>초대 링크 켜기</Button>}
      </div>
      {dialog}
    </>
  );
}

/** 운영진의 권한과 초대 링크 */
export function Managers({ club, reload }: TabProps) {
  const { club: { id }, managers } = club, { busy, act, ask, dialog } = useAct(), [editing, setEditing] = useState<{ manager: Manager | null } | null>(null);
  const change = (action: () => Promise<unknown>, done: string) => act(async () => { await action(); await reload(); }, done);
  const remove = ({ memberId, name }: Manager) => ask({ title: `${name} 님을 운영진에서 뺄까요?`, desc: "부원이면 부원으로 남아요. 부원이 아니면 동아리에서 나가요.", label: "빼기", run: () => change(() => deleteClubManager(id, memberId), "운영진에서 뺐어요") });
  return (
    <>
      <div className={s.buttons} style={{ marginBottom: 16 }}><Button onClick={() => setEditing({ manager: null })}>운영진 정하기</Button></div>
      {managers.length ? (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>이름</Table.Th><Table.Th>학번</Table.Th><Table.Th>권한</Table.Th><Table.Th>직책</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>
              {managers.map((it) => (
                <Table.Tr key={it.id}>
                  <Table.Td><Link href={`/admin/members/${it.memberId}`}>{it.name}</Link></Table.Td><Table.Td>{it.studentId}</Table.Td><Table.Td>{GRADE_LABELS[it.grade]}</Table.Td><Table.Td>{it.role}</Table.Td>
                  <Table.Td><Button size="compact-md" variant="default" mr={8} disabled={busy} onClick={() => setEditing({ manager: it })}>권한 바꾸기</Button><Button size="compact-md" variant="default" disabled={busy} onClick={() => remove(it)}>운영진에서 빼기</Button></Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      ) : <p className={s.empty}>운영진을 정하거나 신청을 승인하면 여기에 보여요</p>}
      <Panel title="초대 링크"><Invite clubId={id} /></Panel>
      {editing ? <GradeModal club={club} manager={editing.manager} busy={busy} onClose={() => setEditing(null)} onSave={(memberId, body) => void change(() => adminClubApi.changeManager(id, memberId, body), "권한을 정했어요").then((ok) => { if (ok) setEditing(null); })} /> : null}
      {dialog}
    </>
  );
}
