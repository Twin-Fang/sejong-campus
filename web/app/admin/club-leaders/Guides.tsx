import { Button, Table, Textarea, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { clubLeaderApi } from "@/lib/api";
import { toast } from "@/lib/toast";
import { Form, Names, Panel, Remind, Waiting } from "../clubs/[id]/parts";
import { useAct } from "../clubs/useAct";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { useLoad } from "../useLoad";
import { Audience, audienceLabel, EVERYONE, useAudienceCount } from "./Audience";

function GuideForm({ onDone, onClose }: { onDone: () => void; onClose: () => void }) {
  const [title, setTitle] = useState(""), [content, setContent] = useState(""), [audience, setAudience] = useState(EVERYONE), count = useAudienceCount(audience), { busy, act, ask, dialog } = useAct();
  const body = { title: title.trim(), content: content.trim(), audience };
  const send = () => ask({
    title: `회장단 ${count!.memberCount}명에게 안내를 보낼까요?`, desc: `동아리 ${count!.clubCount}곳에 바로 알림이 가요. 보낸 안내는 고칠 수 없어요.`, label: "안내 보내기",
    run: async () => { if (await act(() => clubLeaderApi.sendGuide(body), "안내를 보냈어요")) onDone(); },
  });
  return (
    <>
      <Form title="안내 쓰기" about="세종캠퍼스 이름으로 보내고 알림이 가요." submit={count?.memberCount ? `${count.memberCount}명에게 보내기` : "보내기"} busy={busy} ready={!!body.title && !!body.content && !!count?.memberCount} onSubmit={send} onClose={onClose}>
        <TextInput label="제목" required maxLength={60} value={title} onChange={(e) => setTitle(e.target.value)} />
        <Textarea label="내용" required maxLength={2000} autosize minRows={6} value={content} onChange={(e) => setContent(e.target.value)} />
        <Audience value={audience} count={count} onChange={setAudience} />
      </Form>
      {dialog}
    </>
  );
}

function GuideDetail({ id, onBack }: { id: string; onBack: () => void }) {
  const { data: guide, error, reload } = useLoad(useCallback(() => clubLeaderApi.getGuide(id), [id])), { busy, act, ask, dialog } = useAct();
  if (!guide) return <Waiting error={error} onBack={onBack} />;
  const unread = guide.unread ?? [];
  const drop = () => ask({ title: "이 안내를 지울까요?", desc: "회장단도 더 볼 수 없고, 지우면 되돌릴 수 없어요.", label: "지우기", run: async () => { if (await act(() => clubLeaderApi.deleteGuide(id), "안내를 지웠어요")) onBack(); } });
  return (
    <>
      <Button variant="default" onClick={onBack}>목록으로</Button>
      <Panel title={guide.title}>
        <p className={s.meta}>{fullTime(guide.createdAt)} · {guide.sentBy} 님이 보냄 · {audienceLabel(guide)}</p>
        <p style={{ margin: "12px 0", whiteSpace: "pre-line", overflowWrap: "anywhere" }}>{guide.content}</p>
        <strong>지금 회장단 {guide.total}명 중 {guide.readCount}명이 읽었어요</strong>
        <Names title="아직 읽지 않은 사람" people={unread.map((it) => ({ name: it.name, about: it.clubs }))} />
        <div className={s.buttons}>
          <Button variant="default" disabled={busy} onClick={drop}>지우기</Button>
          <Remind waiting={unread.length} remindedOn={guide.remindedOn} busy={busy} onRemind={() => void act(async () => { const { reminded } = await clubLeaderApi.remindGuide(id); await reload(); toast(`${reminded}명에게 다시 알렸어요`); })} />
        </div>
      </Panel>
      {dialog}
    </>
  );
}

/** 회장단에게 보낸 안내 */
export function Guides({ item, open }: { item: string | null; open: (item: string | null) => void }) {
  const [writing, setWriting] = useState(false);
  if (item) return <GuideDetail id={item} onBack={() => open(null)} />;
  if (writing) return <GuideForm onClose={() => setWriting(false)} onDone={() => setWriting(false)} />;
  return (
    <>
      <div className={s.buttons} style={{ marginBottom: 16 }}><Button onClick={() => setWriting(true)}>안내 쓰기</Button></div>
      <PagedList load={clubLeaderApi.getGuides} unit="개" empty="안내를 보내면 여기에 보여요">
        {(rows) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr>{["제목", "받는 사람", "보낸 때", "읽은 사람", "처리"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead>
              <Table.Tbody>{rows.map((it) => <Table.Tr key={it.id}><Table.Td className={s.text}>{it.title}</Table.Td><Table.Td className={s.text}>{audienceLabel(it)}</Table.Td><Table.Td>{fullTime(it.createdAt)}</Table.Td><Table.Td>{it.total}명 중 {it.readCount}명</Table.Td><Table.Td><Button size="compact-md" variant="default" onClick={() => open(it.id)}>열기</Button></Table.Td></Table.Tr>)}</Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
    </>
  );
}
