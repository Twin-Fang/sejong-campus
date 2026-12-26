import { Button, Checkbox, Progress, Table, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { adminClubApi, type ClubPoll } from "@/lib/api";
import { areOptionsReady, pollEnd, pollFields, toPollInput } from "@/lib/club";
import { toast } from "@/lib/toast";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { PagedList } from "../../members/PagedList";
import { useLoad } from "../../useLoad";
import { useAct } from "../useAct";
import { OptionInputs } from "./OptionInputs";
import { Form, Names, Panel, Remind, Waiting, type TabProps } from "./parts";

/** 누가 고른 뒤에는 마감만 바꾼다 */
function PollForm({ clubId, old, onDone, onClose }: { clubId: string; old?: ClubPoll; onDone: () => void; onClose: () => void }) {
  const [input, setInput] = useState(() => pollFields(old)), { busy, act } = useAct(), started = !!old?.answered;
  const set = (next: Partial<typeof input>) => setInput({ ...input, ...next });
  const save = () => act(() => (old ? adminClubApi.updatePoll(clubId, old.id, toPollInput(input, old)) : adminClubApi.createPoll(clubId, toPollInput(input))), old ? "투표를 고쳤어요" : "투표를 시작했어요").then((ok) => { if (ok) onDone(); });
  return (
    <Form title={old ? "투표 고치기" : "투표 만들기"} about={started ? "이미 고른 사람이 있어서 마감 시간만 바꿀 수 있어요." : "부원과 운영진에게만 보이고 알림이 가요."} submit={old ? "고친 투표 저장하기" : "투표 시작하기"} busy={busy} ready={!!input.question.trim() && areOptionsReady(input.options)} onSubmit={() => void save()} onClose={onClose}>
      <TextInput label="질문" required maxLength={100} disabled={started} value={input.question} onChange={(e) => set({ question: e.target.value })} />
      <OptionInputs options={input.options} disabled={started} onChange={(options) => set({ options })} />
      <Checkbox label="여러 개 고를 수 있어요" disabled={started} checked={input.multiple} onChange={(e) => set({ multiple: e.target.checked })} />
      <Checkbox label="익명으로 받을게요" description="누가 골랐는지는 운영진과 관리자도 볼 수 없어요" disabled={started} checked={input.anonymous} onChange={(e) => set({ anonymous: e.target.checked })} />
      <TextInput label="마감하는 때" description="없으면 비워 두세요" type="datetime-local" value={input.closesAt} onChange={(e) => set({ closesAt: e.target.value })} />
    </Form>
  );
}

function PollDetail({ clubId, id, onBack }: { clubId: string; id: string; onBack: () => void }) {
  const { data: poll, error, reload } = useLoad(useCallback(() => adminClubApi.getPoll(clubId, id), [clubId, id])), { busy, act, ask, dialog } = useAct(), [editing, setEditing] = useState(false);
  if (!poll) return <Waiting error={error} onBack={onBack} />;
  if (editing) return <PollForm clubId={clubId} old={poll} onClose={() => setEditing(false)} onDone={() => { setEditing(false); void reload(); }} />;
  const change = (action: () => Promise<unknown>, done?: string) => act(async () => { await action(); await reload(); }, done);
  const close = () => ask({ title: "투표를 마감할까요?", desc: "더 고르거나 바꿀 수 없고 부원 모두 결과를 볼 수 있어요.", label: "마감하기", run: () => change(() => adminClubApi.closePoll(clubId, id), "투표를 마감했어요") });
  const drop = () => ask({ title: "이 투표를 지울까요?", desc: "고른 답도 함께 지우고 되돌릴 수 없어요.", label: "지우기", run: async () => { if (await act(() => adminClubApi.deletePoll(clubId, id), "투표를 지웠어요")) onBack(); } });
  return (
    <>
      <Button variant="default" onClick={onBack}>목록으로</Button>
      <Panel title={poll.question}>
        <p>{[pollEnd(poll), `${poll.total}명 중 ${poll.answered}명이 답했어요`, poll.multiple && "여러 개 고를 수 있어요", poll.anonymous && "익명 투표예요"].filter(Boolean).join(" · ")}</p>
        <ul className={s.list}>
          {poll.options.map((it) => (
            <li key={it.id}>
              <div className={s.row}><span>{it.content}</span>{it.count === null ? null : <strong>{it.count}명</strong>}</div>
              {it.count === null ? null : <Progress mt={6} aria-label={`${it.content}을 고른 비율`} value={poll.answered ? (it.count / poll.answered) * 100 : 0} />}
              <Names title="고른 사람" people={it.voters ?? []} />
            </li>
          ))}
        </ul>
        <Names title="답하지 않은 사람" people={poll.people?.unanswered ?? []} />
        <div className={s.buttons}>
          {poll.closed ? null : <><Button variant="default" onClick={() => setEditing(true)}>고치기</Button><Button variant="default" disabled={busy} onClick={close}>지금 마감하기</Button></>}
          <Button variant="default" disabled={busy} onClick={drop}>지우기</Button>
          {poll.closed ? null : <Remind waiting={poll.total - poll.answered} remindedOn={poll.remindedOn} busy={busy} onRemind={() => void change(async () => { const { reminded } = await adminClubApi.remind(clubId, "polls", id); toast(`${reminded}명에게 다시 알렸어요`); })} />}
        </div>
      </Panel>
      {dialog}
    </>
  );
}

export function Polls({ club: { club: { id } }, item, open }: TabProps) {
  const [writing, setWriting] = useState(false), load = useCallback((page: number) => adminClubApi.getPolls(id, page), [id]);
  if (item) return <PollDetail clubId={id} id={item} onBack={() => open(null)} />;
  if (writing) return <PollForm clubId={id} onClose={() => setWriting(false)} onDone={() => setWriting(false)} />;
  return (
    <>
      <div className={s.buttons} style={{ marginBottom: 16 }}><Button onClick={() => setWriting(true)}>투표 만들기</Button></div>
      <PagedList load={load} unit="개" empty="투표를 시작하면 여기에 보여요">
        {(rows) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>질문</Table.Th><Table.Th>시작한 때</Table.Th><Table.Th>마감</Table.Th><Table.Th>답한 사람</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>{rows.map((it) => <Table.Tr key={it.id}><Table.Td className={s.text}>{it.question}</Table.Td><Table.Td>{fullTime(it.createdAt)}</Table.Td><Table.Td>{pollEnd(it)}</Table.Td><Table.Td>{it.total}명 중 {it.answered}명</Table.Td><Table.Td><Button size="compact-md" variant="default" onClick={() => open(it.id)}>열기</Button></Table.Td></Table.Tr>)}</Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
    </>
  );
}
