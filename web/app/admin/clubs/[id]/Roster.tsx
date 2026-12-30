import { Badge, Button, Modal, Table, Textarea, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { addAdminClubMembers, adminClubApi, removeAdminClubMember, type ClubMemberAdded, type ClubRosterEntry } from "@/lib/api";
import { addedLines, confirmLabel, GRADE_LABELS, phoneWords, rosterCount, rosterWaiting, seoulToday, studentIdsOf, TRACKS } from "@/lib/club";
import { dashed, PHONE } from "@/lib/phone";
import { searchMatcher } from "@/lib/searchText";
import { toast, toastError } from "@/lib/toast";
import { AdminLink as Link } from "../../AdminLink";
import s from "../../members/members.module.css";
import { useLoad } from "../../useLoad";
import { useAct } from "../useAct";
import { JoinRequests } from "./JoinRequests";
import { Panel, Waiting, type TabProps } from "./parts";

/** 한 사람의 계열과 학과, 전화번호를 고치고, 본인이 보낸 고칠 점을 끝낸다 */
function EntryModal({ entry, busy, onSave, onPhone, onReset, onResolve, onClose }: { entry: ClubRosterEntry; busy: boolean; onSave: (track: string, department: string | null) => void; onPhone: (phone: string | null) => void; onReset: () => void; onResolve: () => void; onClose: () => void }) {
  const [track, setTrack] = useState(entry.track ?? ""), [department, setDepartment] = useState(entry.department ?? ""), [phone, setPhone] = useState(entry.phone ?? "");
  const changed = track.trim() !== (entry.track ?? "") || department.trim() !== (entry.department ?? "");
  function savePhone() {
    const number = dashed(phone);
    if (phone.trim() && !PHONE.test(number)) return toastError("전화번호를 010-0000-0000처럼 적어 주세요.");
    onPhone(number || null);
  }
  return (
    <Modal opened onClose={onClose} title={`${entry.name} 님의 명부`} centered closeButtonProps={{ "aria-label": "닫기" }}>
      <form className={s.form} onSubmit={(e) => { e.preventDefault(); onSave(track.trim(), department.trim() || null); }}>
        {entry.correction ? <div><strong>본인이 보낸 고칠 점</strong><div className={s.answer}>{entry.correction}</div><Button mt={8} variant="default" disabled={busy} onClick={onResolve}>고칠 점 끝내기</Button></div> : null}
        <TextInput label="계열" list="admin-club-tracks" required maxLength={50} autoComplete="off" value={track} onChange={(e) => setTrack(e.target.value)} />
        <datalist id="admin-club-tracks">{TRACKS.map((it) => <option key={it} value={it} />)}</datalist>
        <TextInput label="학과" description="없으면 비워 두세요. 고치면 본인이 다시 확인해야 해요" maxLength={50} autoComplete="off" value={department} onChange={(e) => setDepartment(e.target.value)} />
        <div className={s.confirm}>
          {entry.edited ? <Button variant="default" disabled={busy} onClick={onReset}>학교 정보로 되돌리기</Button> : null}
          <Button variant="default" onClick={onClose}>닫기</Button><Button type="submit" loading={busy} disabled={!changed || !track.trim()}>저장하기</Button>
        </div>
      </form>
      <form className={s.form} style={{ marginTop: 24 }} onSubmit={(e) => { e.preventDefault(); savePhone(); }}>
        <TextInput label="전화번호" description="비우면 지워요. 고쳐도 본인이 다시 확인하지 않아요" type="tel" maxLength={20} autoComplete="off" placeholder="010-0000-0000" value={phone} onChange={(e) => setPhone(e.target.value)} />
        <div className={s.confirm}><Button type="submit" variant="default" loading={busy} disabled={phone.trim() === (entry.phone ?? "")}>전화번호 저장하기</Button></div>
      </form>
    </Modal>
  );
}

/** 부원을 넣고 빼고, 명부를 고치고 내려받는다 */
export function Roster({ club: { club: { id }, managers, members }, reload }: TabProps) {
  const roster = useLoad(useCallback(() => adminClubApi.getRoster(id), [id])), { busy, act, ask, dialog } = useAct();
  const [query, setQuery] = useState(""), [editing, setEditing] = useState<ClubRosterEntry | null>(null), [text, setText] = useState(""), [added, setAdded] = useState<ClubMemberAdded | null>(null);
  if (!roster.data) return <Waiting error={roster.error} />;
  const { summary, entries, excluded, askedOn } = roster.data, matches = searchMatcher(query), waiting = rosterWaiting(roster.data), asked = askedOn === seoulToday();
  const shown = entries.filter((it) => matches(it.name, it.studentId, it.track ?? "", it.department ?? "", ...phoneWords(it.phone))).sort((a, b) => Number(!!b.correction) - Number(!!a.correction));
  const change = (action: () => Promise<unknown>, done?: string) => act(async () => { await action(); await Promise.all([roster.reload(), reload()]); }, done);
  const edit = async (action: () => Promise<unknown>, done: string) => { if (await change(action, done)) setEditing(null); };
  const askAll = () => ask({ title: `${waiting}명에게 확인을 부탁할까요?`, desc: "아직 확인하지 않은 부원에게 알림을 보내요. 하루에 한 번 보낼 수 있어요.", label: "보내기", run: () => change(async () => { const { asked: count } = await adminClubApi.askRoster(id); toast(`${count}명에게 확인을 부탁했어요`); }) });
  const remove = (memberId: string, name: string) => ask({ title: `${name} 님을 부원에서 뺄까요?`, desc: "운영진이 아니면 이 동아리의 채팅방에서도 모두 나가요. 행사에 낸 신청서와 참가비 기록은 남아요. 다시 넣을 수 있어요.", label: "빼기", run: () => change(() => removeAdminClubMember(id, memberId), "부원에서 뺐어요") });
  const table = (rows: ClubRosterEntry[]) => (
    <div className={s.scroll}>
      <Table className={s.table} verticalSpacing="sm" horizontalSpacing="sm" withTableBorder>
        <Table.Thead><Table.Tr><Table.Th>이름</Table.Th><Table.Th>학번</Table.Th><Table.Th>계열</Table.Th><Table.Th>학과</Table.Th><Table.Th>전화번호</Table.Th><Table.Th>확인과 고칠 점</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
        <Table.Tbody>
          {rows.map((it) => {
            // 명부의 id는 명단의 줄이라, 회원 id는 학번으로 찾는다
            const member = members.find((one) => one.studentId === it.studentId), person = member ?? managers.find((one) => one.studentId === it.studentId);
            return (
              <Table.Tr key={it.id}>
                <Table.Td>{person ? <Link href={`/admin/members/${person.memberId}`}>{it.name}</Link> : it.name}{it.grade ? <><br /><Badge color="gray" size="md" miw="max-content">{GRADE_LABELS[it.grade]}</Badge></> : null}</Table.Td>
                <Table.Td>{it.studentId}</Table.Td><Table.Td>{it.track ?? "-"}</Table.Td><Table.Td>{it.department ?? "-"}</Table.Td><Table.Td>{it.phone ?? "-"}</Table.Td>
                <Table.Td className={it.correction ? s.text : undefined}>{it.correction ? `고칠 점: ${it.correction}` : confirmLabel(it)}</Table.Td>
                <Table.Td>
                  <Button size="compact-md" variant="default" mr={8} disabled={busy} onClick={() => setEditing(it)}>명부 고치기</Button>
                  {member ? <Button size="compact-md" variant="default" disabled={busy} onClick={() => remove(member.memberId, it.name)}>부원에서 빼기</Button> : null}
                </Table.Td>
              </Table.Tr>
            );
          })}
        </Table.Tbody>
      </Table>
    </div>
  );
  return (
    <>
      <JoinRequests clubId={id} onApproved={() => Promise.all([roster.reload(), reload()])} />
      <p style={{ marginTop: 24 }}>{rosterCount(summary)}<br />재학 상태는 본인이 확인한 뒤에 보여요.</p>
      <div className={s.buttons}>
        <Button component="a" href={adminClubApi.rosterFileUrl(id)} download>명부 내려받기</Button>
        {waiting ? <Button variant="default" disabled={busy || asked} onClick={askAll}>{asked ? "오늘 확인을 부탁했어요" : "확인 부탁하기"}</Button> : null}
      </div>
      <div className={s.search}><TextInput aria-label="부원 검색" placeholder="이름, 학번, 학과, 전화번호" value={query} onChange={(e) => setQuery(e.target.value)} /></div>
      {shown.length ? table(shown) : <p className={s.empty}>{entries.length ? "다른 낱말로 검색해 보세요" : "부원을 넣으면 여기에 보여요"}</p>}
      {excluded.length ? <details style={{ marginTop: 16 }}><summary>휴학, 졸업, 수료한 사람 {excluded.length}명 · 내려받는 명부에는 넣지 않아요</summary>{table(excluded)}</details> : null}
      <Panel title="부원 넣기">
        <form className={s.form} onSubmit={(e) => { e.preventDefault(); void change(async () => { setAdded(await addAdminClubMembers(id, studentIdsOf(text))); setText(""); }); }}>
          <Textarea label="부원으로 넣을 학번" description="여러 명이면 줄을 바꾸거나 쉼표로 나눠 붙여 넣어 주세요. 승인 없이 바로 부원이 돼요" autosize minRows={2} value={text} onChange={(e) => setText(e.target.value)} />
          {added ? <div role="status">{addedLines(added).map((it) => <div key={it}>{it}</div>)}</div> : null}
          <div><Button type="submit" loading={busy} disabled={!studentIdsOf(text).length}>부원으로 넣기</Button></div>
        </form>
      </Panel>
      {editing ? (
        <EntryModal entry={editing} busy={busy} onClose={() => setEditing(null)} onSave={(track, department) => void edit(() => adminClubApi.editRoster(id, editing.id, { track, department }), "명부를 고쳤어요")}
          onPhone={(phone) => void edit(() => adminClubApi.changeRosterPhone(id, editing.id, phone), phone ? "전화번호를 고쳤어요" : "전화번호를 지웠어요")}
          onReset={() => void edit(() => adminClubApi.resetRoster(id, editing.id), "학교 정보로 되돌렸어요")} onResolve={() => void edit(() => adminClubApi.resolveCorrection(id, editing.id), "고칠 점을 끝냈어요")} />
      ) : null}
      {dialog}
    </>
  );
}
