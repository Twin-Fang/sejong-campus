"use client";

import { Button, Modal, NativeSelect, Table, Textarea, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { getClubApplications, getClubs, putClubApplicationStatus, saveAdminClub, type ClubApplicationRow, type ClubBasics, type ClubDivision, type ClubGrade, type ClubKind } from "@/lib/api";
import { DIVISIONS, divisionLabel, GRADE_LABELS, GRADES, KINDS, kindLabel } from "@/lib/club";
import { useAdmin } from "../adminMe";
import { AdminLink as Link } from "../AdminLink";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { refreshPending } from "../AdminNav";
import { useLoad } from "../useLoad";
import { useAct } from "./useAct";

const EMPTY: ClubBasics = { name: "", division: "PERFORMANCE", kind: "CENTRAL", activity: "", room: null };
const CLOSE = { "aria-label": "닫기" };

/** 운영진 신청 한 줄. 신청한 권한을 바꿔 승인할 수 있고, 회장이 이미 있으면 회장으로 승인하지 못한다 */
function ApplicationRow({ row, busy, onApprove, onReject }: { row: ClubApplicationRow; busy: boolean; onApprove: (grade: ClubGrade) => void; onReject: () => void }) {
  const [grade, setGrade] = useState<ClubGrade | null>(row.grade), taken = grade === "PRESIDENT" && !!row.presidentName;
  return (
    <Table.Tr>
      <Table.Td><strong>{row.clubName}</strong><br />{row.role} 신청</Table.Td>
      <Table.Td>{row.memberName} · {row.studentId}<br />{row.major}<br />{fullTime(row.createdAt)} 신청</Table.Td>
      <Table.Td className={s.text} style={{ whiteSpace: "pre-wrap" }}>{row.evidence}</Table.Td>
      <Table.Td style={{ minWidth: 240, whiteSpace: "normal" }}>
        <NativeSelect aria-label={`${row.memberName} 님의 권한`} value={grade ?? ""} onChange={(e) => setGrade(e.currentTarget.value as ClubGrade)}>
          {row.grade ? null : <option value="" disabled>골라 주세요</option>}
          {GRADES.map((it) => <option key={it} value={it}>{GRADE_LABELS[it]}</option>)}
        </NativeSelect>
        {taken || (row.grade === "PRESIDENT" && row.presidentName) ? <p className={s.meta} role="status">이미 {row.presidentName} 님이 회장이에요. 회장으로 승인하려면 <Link href={`/admin/clubs/${row.clubId}?tab=managers`}>운영진 화면</Link>에서 회장을 먼저 바꿔 주세요.</p> : null}
      </Table.Td>
      <Table.Td>
        <Button size="compact-md" mr={8} disabled={busy || !grade || taken} onClick={() => { if (grade) onApprove(grade); }}>승인하기</Button>
        <Button size="compact-md" variant="default" disabled={busy} onClick={onReject}>돌려보내기</Button>
      </Table.Td>
    </Table.Tr>
  );
}

const noApplications = async (): Promise<ClubApplicationRow[]> => [];

/** 동아리 운영진 승인, 동아리 추가와 고치기 */
export default function ClubsAdminPage() {
  const { busy, act } = useAct(), { can } = useAdmin(), editable = can("CLUB"), applications = useLoad(editable ? getClubApplications : noApplications), clubs = useLoad(getClubs);
  const [query, setQuery] = useState("");
  const [rejecting, setRejecting] = useState<ClubApplicationRow | null>(null), [reason, setReason] = useState("");
  /** id가 null이면 새 동아리다 */
  const [editing, setEditing] = useState<{ id: string | null; basics: ClubBasics } | null>(null);

  async function handle(row: ClubApplicationRow, grade: ClubGrade | null, rejectReason: string | null) {
    await act(() => putClubApplicationStatus(row.id, { status: grade ? "APPROVED" : "REJECTED", grade, rejectReason }), grade ? `${GRADE_LABELS[grade]}으로 승인했어요` : "신청을 돌려보냈어요");
    setRejecting(null);
    void applications.reload();
    refreshPending();
  }
  async function save(e: FormEvent) {
    e.preventDefault();
    if (!editing) return;
    const { id, basics } = editing;
    if (await act(() => saveAdminClub(id, { ...basics, room: basics.room?.trim() || null }), id ? "동아리를 고쳤어요" : "동아리를 추가했어요")) {
      setEditing(null);
      void clubs.reload();
    }
  }
  const change = (next: Partial<ClubBasics>) => setEditing((now) => now && { ...now, basics: { ...now.basics, ...next } });
  const shown = clubs.data?.filter((it) => `${it.name} ${it.activity}`.toLowerCase().includes(query.trim().toLowerCase()));
  return (
    <>
      {editable ? <h2>운영진 신청</h2> : null}
      {!editable ? null : applications.error ? <p role="alert">{applications.error}</p> : !applications.data ? <p role="status">불러오고 있어요</p> : !applications.data.length ? <p className={s.empty}>확인할 신청을 모두 봤어요</p> : (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>동아리</Table.Th><Table.Th>신청한 학생</Table.Th><Table.Th>확인할 내용</Table.Th><Table.Th>권한</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>
              {applications.data.map((row) => <ApplicationRow key={row.id} row={row} busy={busy} onApprove={(grade) => void handle(row, grade, null)} onReject={() => { setReason(""); setRejecting(row); }} />)}
            </Table.Tbody>
          </Table>
        </div>
      )}
      <h2 style={{ marginTop: editable ? 32 : 0 }}>동아리</h2>
      <div className={s.search}>
        <TextInput aria-label="동아리 검색" placeholder="동아리 이름이나 하는 일로 검색해 보세요" value={query} onChange={(e) => setQuery(e.currentTarget.value)} />
        {editable ? <Button onClick={() => setEditing({ id: null, basics: EMPTY })}>동아리 추가하기</Button> : null}
      </div>
      {clubs.error ? <p role="alert">{clubs.error}</p> : !shown ? <p role="status">불러오고 있어요</p> : !shown.length ? <p className={s.empty}>다른 낱말로 검색해 보세요</p> : (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>이름</Table.Th><Table.Th>분과와 구분</Table.Th><Table.Th>하는 일</Table.Th><Table.Th>방</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>
              {shown.map((it) => (
                <Table.Tr key={it.id}>
                  <Table.Td><Link href={`/clubs/${it.id}`}>{it.name}</Link></Table.Td><Table.Td>{divisionLabel(it.division)} · {kindLabel(it.kind)}</Table.Td><Table.Td>{it.activity}</Table.Td><Table.Td>{it.room ?? "-"}</Table.Td>
                  <Table.Td>
                    {editable ? <Button size="compact-md" variant="default" mr={8} disabled={busy} onClick={() => setEditing({ id: it.id, basics: { name: it.name, division: it.division, kind: it.kind, activity: it.activity, room: it.room } })}>고치기</Button> : null}
                    {can("CLUB_RUN") ? <Button component={Link} href={`/admin/clubs/${it.id}`} size="compact-md" variant="default">관리하기</Button> : null}
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      )}
      <Modal opened={!!rejecting} onClose={() => setRejecting(null)} title={`${rejecting?.clubName ?? ""} 운영진 신청을 돌려보낼까요?`} centered closeButtonProps={CLOSE}>
        <Textarea label="돌려보내는 이유" description="신청한 학생에게 그대로 보여요" maxLength={200} autosize minRows={3} value={reason} onChange={(e) => setReason(e.currentTarget.value)} />
        <div className={s.confirm} style={{ marginTop: 16 }}><Button variant="default" onClick={() => setRejecting(null)}>닫기</Button><Button loading={busy} disabled={!reason.trim()} onClick={() => { if (rejecting) void handle(rejecting, null, reason.trim()); }}>돌려보내기</Button></div>
      </Modal>
      <Modal opened={!!editing} onClose={() => setEditing(null)} title={editing?.id ? "동아리 고치기" : "동아리 추가하기"} centered closeButtonProps={CLOSE}>
        {editing ? (
          <form onSubmit={save}>
            <TextInput label="이름" required maxLength={30} value={editing.basics.name} onChange={(e) => change({ name: e.currentTarget.value })} />
            <NativeSelect label="분과" mt="sm" data={DIVISIONS} value={editing.basics.division} onChange={(e) => change({ division: e.currentTarget.value as ClubDivision })} />
            <NativeSelect label="구분" mt="sm" data={KINDS} value={editing.basics.kind} onChange={(e) => change({ kind: e.currentTarget.value as ClubKind })} />
            <TextInput label="하는 일" required mt="sm" maxLength={30} value={editing.basics.activity} onChange={(e) => change({ activity: e.currentTarget.value })} />
            <TextInput label="동아리방" description="없으면 비워 두세요" mt="sm" maxLength={30} value={editing.basics.room ?? ""} onChange={(e) => change({ room: e.currentTarget.value })} />
            <div className={s.confirm} style={{ marginTop: 16 }}><Button variant="default" onClick={() => setEditing(null)}>닫기</Button><Button type="submit" loading={busy}>저장하기</Button></div>
          </form>
        ) : null}
      </Modal>
    </>
  );
}
