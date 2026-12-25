"use client";

import { Button, Modal, NativeSelect, Table, Textarea, TextInput } from "@mantine/core";
import Link from "next/link";
import { useState, type FormEvent } from "react";
import { addAdminClubMembers, adminFileUrl, deleteClubManager, getAdminClub, getClubApplications, getClubs, putClubApplicationStatus, putClubPostHidden, removeAdminClubMember, saveAdminClub, type AdminClub, type ClubApplicationRow, type ClubBasics, type ClubDivision, type ClubKind, type ClubMemberAdded } from "@/lib/api";
import { addedLines, DIVISIONS, divisionLabel, KINDS, kindLabel, studentIdsOf } from "@/lib/club";
import { toast, toastError } from "@/lib/toast";
import { Deleted } from "../members/Deleted";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { refreshPending } from "../AdminNav";
import { useFail, useLoad } from "../useLoad";

const EMPTY: ClubBasics = { name: "", division: "PERFORMANCE", kind: "CENTRAL", activity: "", room: null };
const CLOSE = { "aria-label": "닫기" };

/** 동아리 운영진 승인, 동아리 추가와 고치기, 글 숨기기 */
export default function ClubsAdminPage() {
  const fail = useFail(), applications = useLoad(getClubApplications), clubs = useLoad(getClubs);
  const [busy, setBusy] = useState(false), [query, setQuery] = useState("");
  const [rejecting, setRejecting] = useState<ClubApplicationRow | null>(null), [reason, setReason] = useState("");
  /** id가 null이면 새 동아리다 */
  const [editing, setEditing] = useState<{ id: string | null; basics: ClubBasics } | null>(null), [opened, setOpened] = useState<AdminClub | null>(null);
  const [studentIds, setStudentIds] = useState(""), [added, setAdded] = useState<ClubMemberAdded | null>(null);

  async function act(action: () => Promise<unknown>, done?: string) {
    setBusy(true);
    try {
      await action();
      if (done) toast(done);
      return true;
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
      return false;
    } finally {
      setBusy(false);
    }
  }
  async function handle(row: ClubApplicationRow, rejectReason: string | null) {
    await act(() => putClubApplicationStatus(row.id, { status: rejectReason ? "REJECTED" : "APPROVED", rejectReason }), rejectReason ? "신청을 돌려보냈어요" : "운영진으로 승인했어요");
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
  const open = (id: string) => act(async () => { setStudentIds(""); setAdded(null); setOpened(await getAdminClub(id)); });
  /** 열어 둔 동아리를 바꾸고 다시 읽는다 */
  const changeOpened = (action: () => Promise<unknown>, done?: string) => act(async () => { await action(); if (opened) setOpened(await getAdminClub(opened.club.id)); }, done);
  const change = (next: Partial<ClubBasics>) => setEditing((now) => now && { ...now, basics: { ...now.basics, ...next } });
  const shown = clubs.data?.filter((it) => `${it.name} ${it.activity}`.toLowerCase().includes(query.trim().toLowerCase()));
  return (
    <>
      <h2>운영진 신청</h2>
      {applications.error ? <p role="alert">{applications.error}</p> : !applications.data ? <p role="status">불러오고 있어요</p> : !applications.data.length ? <p className={s.empty}>확인할 신청을 모두 봤어요</p> : (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>동아리</Table.Th><Table.Th>신청한 학생</Table.Th><Table.Th>확인할 내용</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>
              {applications.data.map((row) => (
                <Table.Tr key={row.id}>
                  <Table.Td><strong>{row.clubName}</strong><br />{row.role}</Table.Td>
                  <Table.Td>{row.memberName} · {row.studentId}<br />{row.major}<br />{fullTime(row.createdAt)} 신청</Table.Td>
                  <Table.Td className={s.text} style={{ whiteSpace: "pre-wrap" }}>{row.evidence}</Table.Td>
                  <Table.Td>
                    <Button size="compact-md" mr={8} disabled={busy} onClick={() => void handle(row, null)}>승인하기</Button>
                    <Button size="compact-md" variant="default" disabled={busy} onClick={() => { setReason(""); setRejecting(row); }}>돌려보내기</Button>
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      )}
      <h2 style={{ marginTop: 32 }}>동아리</h2>
      <div className={s.search}>
        <TextInput aria-label="동아리 검색" placeholder="동아리 이름이나 하는 일로 검색해 보세요" value={query} onChange={(e) => setQuery(e.currentTarget.value)} />
        <Button onClick={() => setEditing({ id: null, basics: EMPTY })}>동아리 추가하기</Button>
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
                    <Button size="compact-md" variant="default" mr={8} disabled={busy} onClick={() => setEditing({ id: it.id, basics: { name: it.name, division: it.division, kind: it.kind, activity: it.activity, room: it.room } })}>고치기</Button>
                    <Button size="compact-md" variant="default" disabled={busy} onClick={() => void open(it.id)}>부원과 글 보기</Button>
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      )}
      <Modal opened={!!rejecting} onClose={() => setRejecting(null)} title={`${rejecting?.clubName ?? ""} 운영진 신청을 돌려보낼까요?`} centered closeButtonProps={CLOSE}>
        <Textarea label="돌려보내는 이유" description="신청한 학생에게 그대로 보여요" maxLength={200} autosize minRows={3} value={reason} onChange={(e) => setReason(e.currentTarget.value)} />
        <div className={s.confirm} style={{ marginTop: 16 }}><Button variant="default" onClick={() => setRejecting(null)}>닫기</Button><Button loading={busy} disabled={!reason.trim()} onClick={() => { if (rejecting) void handle(rejecting, reason.trim()); }}>돌려보내기</Button></div>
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
      <Modal opened={!!opened} onClose={() => setOpened(null)} title={opened?.club.name} size="lg" centered closeButtonProps={CLOSE}>
        {opened ? (
          <>
            <strong>운영진</strong>
            <ul className={s.list}>
              {opened.managers.map((it) => <li key={it.id} className={s.row}><span>{it.name} · {it.studentId} · {it.role}</span><Button size="compact-md" variant="default" disabled={busy} onClick={() => void changeOpened(() => deleteClubManager(opened.club.id, it.memberId), "운영진에서 뺐어요")}>운영진에서 빼기</Button></li>)}
              {opened.managers.length ? null : <li>신청을 승인하면 여기에 보여요</li>}
            </ul>
            <strong>부원 {opened.members.length}명</strong>
            <ul className={s.list}>
              {opened.members.map((it) => <li key={it.id} className={s.row}><span><Link href={`/admin/members/${it.memberId}`}>{it.name}</Link> · {it.studentId}{it.major ? ` · ${it.major}` : ""}</span><Button size="compact-md" variant="default" disabled={busy} onClick={() => void changeOpened(() => removeAdminClubMember(opened.club.id, it.memberId), "부원에서 뺐어요")}>부원에서 빼기</Button></li>)}
              {opened.members.length ? null : <li>부원을 넣으면 여기에 보여요</li>}
            </ul>
            <form className={s.form} style={{ marginBottom: 24 }} onSubmit={(e) => { e.preventDefault(); void changeOpened(async () => { setAdded(await addAdminClubMembers(opened.club.id, studentIdsOf(studentIds))); setStudentIds(""); }); }}>
              <Textarea label="부원으로 넣을 학번" description="여러 명이면 줄을 바꾸거나 쉼표로 나눠 붙여 넣어 주세요" autosize minRows={2} value={studentIds} onChange={(e) => setStudentIds(e.currentTarget.value)} />
              {added ? <div role="status">{addedLines(added).map((it) => <div key={it}>{it}</div>)}</div> : null}
              <div className={s.confirm}><Button type="submit" loading={busy} disabled={!studentIdsOf(studentIds).length}>부원으로 넣기</Button></div>
            </form>
            <strong>모집 글과 소식</strong>
            <ul className={s.list}>
              {opened.club.posts.map((it) => <li key={it.id} className={s.row}><span>{it.type === "RECRUIT" ? "모집" : "소식"} · {it.title}<br /><small className={s.answer}>{it.content}</small></span><Button size="compact-md" variant="default" disabled={busy} onClick={() => void changeOpened(() => putClubPostHidden(it.id, !it.hidden), it.hidden ? "글을 다시 보여요" : "글을 숨겼어요")}>{it.hidden ? "다시 보이기" : "숨기기"}</Button></li>)}
              {opened.club.posts.length ? null : <li>운영진이 글을 올리면 여기에 보여요</li>}
            </ul>
            {opened.deletedPosts.length ? <>
              <strong>지운 글 {opened.deletedPosts.length}개</strong>
              <ul className={s.list}>
                {opened.deletedPosts.map(({ post, deletedAt }) => (
                  <li key={post.id}>
                    {post.type === "RECRUIT" ? "모집" : "소식"} · {post.title}<br /><small className={s.answer}>{post.content}</small>
                    {post.image ? <div><a href={adminFileUrl(post.image.url)} target="_blank" rel="noopener noreferrer">이미지 보기</a></div> : null}
                    <p className={s.meta}><Deleted at={deletedAt} /></p>
                  </li>
                ))}
              </ul>
            </> : null}
          </>
        ) : null}
      </Modal>
    </>
  );
}
