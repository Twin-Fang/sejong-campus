import { Button, Table, Textarea, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { adminClubApi, type ClubNotice } from "@/lib/api";
import { toast } from "@/lib/toast";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { PagedList } from "../../members/PagedList";
import { useLoad } from "../../useLoad";
import { useAct } from "../useAct";
import { Form, Names, Panel, Remind, Waiting, type TabProps } from "./parts";

function NoticeForm({ clubId, old, onDone, onClose }: { clubId: string; old?: ClubNotice; onDone: () => void; onClose: () => void }) {
  const [title, setTitle] = useState(old?.title ?? ""), [content, setContent] = useState(old?.content ?? ""), { busy, act } = useAct();
  const body = { title: title.trim(), content: content.trim() };
  const save = () => act(() => (old ? adminClubApi.updateNotice(clubId, old.id, body) : adminClubApi.createNotice(clubId, body)), old ? "공지를 고쳤어요" : "공지를 보냈어요").then((ok) => { if (ok) onDone(); });
  return (
    <Form title={old ? "공지 고치기" : "공지 쓰기"} about={old ? "고쳐도 알림을 다시 보내지 않아요." : "부원과 운영진에게만 보이고 알림이 가요."} submit={old ? "고친 공지 저장하기" : "부원에게 공지 보내기"} busy={busy} ready={!!body.title && !!body.content} onSubmit={() => void save()} onClose={onClose}>
      <TextInput label="제목" required maxLength={60} value={title} onChange={(e) => setTitle(e.target.value)} />
      <Textarea label="내용" required maxLength={2000} autosize minRows={6} value={content} onChange={(e) => setContent(e.target.value)} />
    </Form>
  );
}

function NoticeDetail({ clubId, id, onBack }: { clubId: string; id: string; onBack: () => void }) {
  const { data: notice, error, reload } = useLoad(useCallback(() => adminClubApi.getNotice(clubId, id), [clubId, id])), { busy, act, ask, dialog } = useAct(), [editing, setEditing] = useState(false);
  if (!notice) return <Waiting error={error} onBack={onBack} />;
  if (editing) return <NoticeForm clubId={clubId} old={notice} onClose={() => setEditing(false)} onDone={() => { setEditing(false); void reload(); }} />;
  const drop = () => ask({ title: "이 공지를 지울까요?", desc: "지우면 되돌릴 수 없어요.", label: "지우기", run: async () => { if (await act(() => adminClubApi.deleteNotice(clubId, id), "공지를 지웠어요")) onBack(); } });
  return (
    <>
      <Button variant="default" onClick={onBack}>목록으로</Button>
      <Panel title={notice.title}>
        <p className={s.meta}>{[notice.author, fullTime(notice.createdAt), notice.updatedAt && `${fullTime(notice.updatedAt)}에 고쳤어요`].filter(Boolean).join(" · ")}</p>
        <p style={{ margin: "12px 0", whiteSpace: "pre-line", overflowWrap: "anywhere" }}>{notice.content}</p>
        <strong>{notice.total}명 중 {notice.readCount}명이 읽었어요</strong>
        <Names title="아직 읽지 않은 사람" people={notice.unread ?? []} />
        <div className={s.buttons}>
          <Button variant="default" onClick={() => setEditing(true)}>고치기</Button><Button variant="default" disabled={busy} onClick={drop}>지우기</Button>
          <Remind waiting={notice.unread?.length ?? 0} remindedOn={notice.remindedOn} busy={busy} onRemind={() => void act(async () => { const { reminded } = await adminClubApi.remind(clubId, "notices", id); await reload(); toast(`${reminded}명에게 다시 알렸어요`); })} />
        </div>
      </Panel>
      {dialog}
    </>
  );
}

export function Notices({ club: { club: { id } }, item, open }: TabProps) {
  const [writing, setWriting] = useState(false), load = useCallback((page: number) => adminClubApi.getNotices(id, page), [id]);
  if (item) return <NoticeDetail clubId={id} id={item} onBack={() => open(null)} />;
  if (writing) return <NoticeForm clubId={id} onClose={() => setWriting(false)} onDone={() => setWriting(false)} />;
  return (
    <>
      <div className={s.buttons} style={{ marginBottom: 16 }}><Button onClick={() => setWriting(true)}>공지 쓰기</Button></div>
      <PagedList load={load} unit="개" empty="공지를 보내면 여기에 보여요">
        {(rows) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>제목</Table.Th><Table.Th>쓴 사람</Table.Th><Table.Th>올린 때</Table.Th><Table.Th>읽은 사람</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>{rows.map((it) => <Table.Tr key={it.id}><Table.Td className={s.text}>{it.title}</Table.Td><Table.Td>{it.author ?? "-"}</Table.Td><Table.Td>{fullTime(it.createdAt)}</Table.Td><Table.Td>{it.total}명 중 {it.readCount}명</Table.Td><Table.Td><Button size="compact-md" variant="default" onClick={() => open(it.id)}>열기</Button></Table.Td></Table.Tr>)}</Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
    </>
  );
}
