import { Button, Checkbox, MultiSelect, SegmentedControl, Select, Table, Textarea, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { adminClubApi, getClubs, type ClubAttendee, type ClubEvent } from "@/lib/api";
import { checkEvent, EVENT_MODES, EVENT_STATUS_LABELS, eventFields, eventTime, toEventInput, toQuestionInputs, type EventFields, type EventMode } from "@/lib/club";
import { won } from "@/lib/eventForm";
import { toast } from "@/lib/toast";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { PagedList } from "../../members/PagedList";
import { useLoad } from "../../useLoad";
import { useAct } from "../useAct";
import { Applicants } from "./Applicants";
import { Form, Names, Panel, Remind, Waiting, type TabProps } from "./parts";
import { Questions } from "./Questions";

const WHEN = [{ value: "next", label: "다가오는 행사" }, { value: "past", label: "지난 행사" }];

/** 신청서의 질문과 참가비. locked면 이미 신청한 사람이 있어 질문과 금액을 바꿀 수 없다 */
function FormFields({ clubId, input, set, locked }: { clubId: string; input: EventFields; set: (next: Partial<EventFields>) => void; locked: boolean }) {
  const { data: past } = useLoad(useCallback(() => adminClubApi.getPastForms(clubId), [clubId])), { badAccount, badAmount } = checkEvent(input);
  return (
    <>
      <p>{locked ? "이미 신청한 사람이 있어서 질문과 참가비 금액은 바꿀 수 없어요. 계좌와 기한은 바꿀 수 있어요." : "이름, 학번, 학과, 학년은 따로 묻지 않아도 함께 받아요. 질문 없이 참가비만 받을 수도 있어요."}</p>
      {past?.length && !locked ? <Select label="지난 신청서 불러오기" description="지금 적은 질문 대신 넣어요" placeholder="지난 행사를 골라 주세요" value={null} data={past.map((it) => ({ value: it.eventId, label: `${it.name} · 질문 ${it.questions.length}개` }))} onChange={(id) => { const found = past.find((it) => it.eventId === id); if (found) set({ questions: toQuestionInputs(found.questions) }); }} /> : null}
      <Questions event questions={input.questions} disabled={locked} onChange={(questions) => set({ questions })} />
      <Checkbox label="참가비 받기" checked={input.paid} disabled={locked} onChange={(e) => set({ paid: e.target.checked })} />
      {input.paid ? (
        <>
          <TextInput label="금액 (원)" inputMode="numeric" required maxLength={9} disabled={locked} error={badAmount ? "참가비는 100만 원까지 적을 수 있어요." : null} value={input.amount} onChange={(e) => set({ amount: e.target.value.replace(/\D/g, "") })} />
          <TextInput label="은행" required autoComplete="off" maxLength={20} value={input.bank} onChange={(e) => set({ bank: e.target.value })} />
          <TextInput label="계좌번호" required inputMode="numeric" autoComplete="off" maxLength={30} error={badAccount ? "계좌번호는 숫자와 -로 적어 주세요." : null} value={input.accountNumber} onChange={(e) => set({ accountNumber: e.target.value })} />
          <TextInput label="예금주" required autoComplete="off" maxLength={20} value={input.accountHolder} onChange={(e) => set({ accountHolder: e.target.value })} />
          <TextInput label="언제까지 보낼까요?" type="datetime-local" required value={input.feeUntil} onChange={(e) => set({ feeUntil: e.target.value })} />
          <Checkbox label="송금 캡처 받기" description="신청서에 캡처를 올리는 칸이 생겨요" checked={input.receipt} onChange={(e) => set({ receipt: e.target.checked })} />
        </>
      ) : null}
    </>
  );
}

function EventForm({ clubId, old, onDone, onClose }: { clubId: string; old?: ClubEvent; onDone: () => void; onClose: () => void }) {
  const [input, setInput] = useState(() => eventFields(old)), { busy, act } = useAct(), { badEnd, badUntil, ready, questionsReady, feeReady } = checkEvent(input), locked = !!old?.review?.locked, form = input.mode === "FORM";
  const set = (next: Partial<typeof input>) => setInput({ ...input, ...next });
  const save = () => act(() => (old ? adminClubApi.updateEvent(clubId, old.id, toEventInput(input, old)) : adminClubApi.createEvent(clubId, toEventInput(input))), old ? "행사를 고쳤어요" : "행사를 만들었어요").then((ok) => { if (ok) onDone(); });
  return (
    <Form title={old ? "행사 고치기" : "행사 만들기"} about={old ? "시간이나 장소를 바꾸면 부원에게 알려요." : "부원과 운영진에게 보이고 알림이 가요. 만든 뒤에 다른 동아리를 초대할 수 있어요."} submit={old ? "고친 행사 저장하기" : "행사 만들기"} busy={busy} ready={ready && (!form || (questionsReady && feeReady))} onSubmit={() => void save()} onClose={onClose}>
      <TextInput label="행사 이름" required maxLength={60} value={input.name} onChange={(e) => set({ name: e.target.value })} />
      <TextInput label="시작하는 때" type="datetime-local" required value={input.startsAt} onChange={(e) => set({ startsAt: e.target.value })} />
      <TextInput label="끝나는 때" description="없으면 비워 두세요" type="datetime-local" min={input.startsAt} error={badEnd ? "끝나는 때를 시작하는 때보다 늦게 골라 주세요." : null} value={input.endsAt} onChange={(e) => set({ endsAt: e.target.value })} />
      <TextInput label="장소" description="없으면 비워 두세요" maxLength={100} value={input.place} onChange={(e) => set({ place: e.target.value })} />
      <Textarea label="설명" description="없으면 비워 두세요" maxLength={1000} autosize minRows={4} value={input.description} onChange={(e) => set({ description: e.target.value })} />
      <Select label="참석을 어떻게 받을까요?" description={EVENT_MODES.find((it) => it.value === input.mode)!.about} allowDeselect={false} disabled={locked} data={EVENT_MODES.map(({ value, label }) => ({ value, label }))} value={input.mode} onChange={(mode) => set({ mode: mode as EventMode })} />
      {input.mode !== "NONE" ? <TextInput label="언제까지 답을 받을까요?" description="비워 두면 시작할 때까지 받아요" type="datetime-local" max={input.startsAt} error={badUntil ? "답을 받는 마감은 시작하기 전으로 골라 주세요." : null} value={input.answerUntil} onChange={(e) => set({ answerUntil: e.target.value })} /> : null}
      {form ? <FormFields clubId={clubId} input={input} set={set} locked={locked} /> : null}
    </Form>
  );
}

/** 함께 열 동아리를 골라 초대한다 */
function InviteClubs({ event, busy, onInvite }: { event: ClubEvent; busy: boolean; onInvite: (clubIds: string[]) => Promise<boolean> }) {
  const { data: clubs, error } = useLoad(getClubs), [picked, setPicked] = useState<string[]>([]);
  if (!clubs) return <Waiting error={error} />;
  const open = clubs.filter((it) => !event.clubs.some((one) => one.clubId === it.id && one.status !== "DECLINED"));
  return (
    <form className={s.search} onSubmit={(e) => { e.preventDefault(); void onInvite(picked).then((ok) => { if (ok) setPicked([]); }); }}>
      <MultiSelect aria-label="초대할 동아리" placeholder={picked.length ? undefined : "초대할 동아리"} searchable hidePickedOptions limit={20} nothingFoundMessage="다른 낱말로 찾아보세요" data={open.map((it) => ({ value: it.id, label: it.name }))} value={picked} onChange={setPicked} />
      <Button type="submit" disabled={busy || !picked.length}>초대하기</Button>
    </form>
  );
}

function EventDetail({ clubId, id, onBack }: { clubId: string; id: string; onBack: () => void }) {
  const { data: event, error, reload } = useLoad(useCallback(() => adminClubApi.getEvent(clubId, id), [clubId, id])), { busy, act, ask, dialog } = useAct(), [editing, setEditing] = useState(false), [viewing, setViewing] = useState(false), [now] = useState(() => Date.now());
  if (!event) return <Waiting error={error} onBack={onBack} />;
  if (editing) return <EventForm clubId={clubId} old={event} onClose={() => setEditing(false)} onDone={() => { setEditing(false); void reload(); }} />;
  if (viewing) return <Applicants clubId={clubId} eventId={id} onBack={() => { setViewing(false); void reload(); }} />;
  const { counts, people, status, canceled, clubs, form, review } = event, over = Date.parse(event.endsAt ?? event.startsAt) <= now, hosting = status === "HOST", ongoing = !canceled && !over;
  const together = clubs.filter((it) => it.status === "HOST" || it.status === "ACCEPTED").length > 1;
  const change = (action: () => Promise<unknown>, done?: string) => act(async () => { await action(); await reload(); }, done);
  const leave = async (action: () => Promise<unknown>, done: string) => { if (await act(action, done)) onBack(); };
  const names = (list: ClubAttendee[]) => list.map((it) => ({ ...it.person, about: together ? it.clubName : undefined }));
  const cancel = () => ask({ title: "행사를 취소할까요?", desc: `함께하는 모든 동아리의 부원에게 취소했다고 알려요. 되돌릴 수 없어요.${review?.locked ? " 신청서와 참가비 기록은 남아요." : ""}`, label: "행사 취소하기", run: () => change(() => adminClubApi.cancelEvent(clubId, id), "행사를 취소했어요") });
  const drop = () => {
    const remove = { desc: "지우면 되돌릴 수 없어요.", label: "지우기", run: () => leave(() => adminClubApi.deleteEvent(clubId, id), "행사를 지웠어요") };
    ask(review?.locked ? { title: "신청서도 함께 지울까요?", desc: `신청서 ${review.applied}개${form?.fee ? "와 송금 캡처, 참가비 기록" : ""}도 함께 지워요. 필요하면 먼저 엑셀로 받아 두세요.`, label: "모두 지우기", next: { ...remove, title: "정말 지울까요?" } } : { ...remove, title: "이 행사를 지울까요?" });
  };
  const lost = form ? "볼 수 없어요. 이미 낸 신청서와 참가비 기록은 여는 동아리에 남아요." : "볼 수 없고 참석 답도 지워요.";
  const quit = () => ask({ title: "함께하지 않을까요?", desc: `이 동아리의 부원은 행사를 ${lost}`, label: "함께하지 않기", run: () => leave(() => adminClubApi.answerInvitation(clubId, id, false), "함께하지 않는다고 알렸어요") });
  const remove = ({ clubId: invited, name }: ClubEvent["clubs"][number]) => ask({ title: `${name} 초대를 취소할까요?`, desc: `그 동아리의 부원은 이 행사를 ${lost}`, label: "빼기", run: () => change(() => adminClubApi.removeEventClub(clubId, id, invited), "행사에서 뺐어요") });
  return (
    <>
      <Button variant="default" onClick={onBack}>목록으로</Button>
      <Panel title={event.name}>
        <dl className={s.facts}>
          {([["언제", eventTime(event)], ["어디서", event.place], ["여는 곳", hosting ? null : clubs[0].name], ["답하는 기한", event.answerable && event.answerUntil ? `${fullTime(event.answerUntil)}까지` : null], ["참가비", form?.fee ? `${won(form.fee.amount)} · ${form.fee.bank} ${form.fee.accountNumber} ${form.fee.accountHolder} · ${fullTime(form.fee.until)}까지${form.fee.receipt ? " · 송금 캡처를 받아요" : ""}` : null], ["상태", canceled ? "취소한 행사예요" : over ? "끝난 행사예요" : null]] as const).map(([name, value]) => value ? <div key={name}><dt>{name}</dt><dd>{value}</dd></div> : null)}
        </dl>
        {event.description ? <p style={{ marginTop: 12, whiteSpace: "pre-line", overflowWrap: "anywhere" }}>{event.description}</p> : null}
        <div className={s.buttons}>
          {hosting ? ongoing ? <><Button variant="default" onClick={() => setEditing(true)}>고치기</Button><Button variant="default" disabled={busy} onClick={cancel}>행사 취소하기</Button></> : <Button variant="default" disabled={busy} onClick={drop}>지우기</Button> : null}
          {!hosting && ongoing && status === "PENDING" ? <Button disabled={busy} onClick={() => void change(() => adminClubApi.answerInvitation(clubId, id, true), "함께한다고 알렸어요")}>함께하기</Button> : null}
          {!hosting && ongoing ? <Button variant="default" disabled={busy} onClick={quit}>함께하지 않기</Button> : null}
        </div>
      </Panel>
      {counts ? (
        <Panel title={`${counts.attending}명이 ${form ? "신청했어요" : "참석해요"}`}>
          <p>참석하지 않는 사람 {counts.absent}명 · 답하지 않은 사람 {counts.total - counts.attending - counts.absent}명</p>
          {review?.waiting ? <p>참가비 확인 전 {review.waiting}명</p> : null}
          {review?.locked ? <div className={s.buttons}><Button onClick={() => setViewing(true)}>신청한 사람 보기</Button></div> : null}
          {people ? <><Names title={form ? "신청한 사람" : "참석하는 사람"} people={names(people.attending)} /><Names title="참석하지 않는 사람" people={names(people.absent)} /><Names title="답하지 않은 사람" people={names(people.unanswered)} /></> : null}
          {event.answerOpen ? <div className={s.buttons}><Remind waiting={people?.unanswered.length ?? 0} remindedOn={event.remindedOn} busy={busy} onRemind={() => void change(async () => { const { reminded } = await adminClubApi.remind(clubId, "events", id); toast(`${reminded}명에게 다시 알렸어요`); })} /></div> : null}
        </Panel>
      ) : null}
      {hosting || clubs.length > 1 ? (
        <Panel title="함께하는 동아리">
          <ul className={s.list}>
            {clubs.map((it) => <li key={it.clubId} className={s.row}><span>{[it.name, EVENT_STATUS_LABELS[it.status], it.attending === null ? "" : `${it.attending}명 참석`].filter(Boolean).join(" · ")}</span>{hosting && ongoing && (it.status === "PENDING" || it.status === "ACCEPTED") ? <Button size="compact-md" variant="default" disabled={busy} aria-label={`${it.name} 빼기`} onClick={() => remove(it)}>빼기</Button> : null}</li>)}
          </ul>
          {hosting && ongoing ? <InviteClubs event={event} busy={busy} onInvite={(clubIds) => change(() => adminClubApi.inviteClubs(clubId, id, clubIds), "초대했어요. 운영진에게 알렸어요.")} /> : null}
        </Panel>
      ) : null}
      {dialog}
    </>
  );
}

const stateOf = ({ canceled, status }: ClubEvent) => (canceled ? "취소한 행사예요" : status === "PENDING" ? "초대받았어요" : "-");

export function Events({ club: { club: { id } }, item, open }: TabProps) {
  const [writing, setWriting] = useState(false), [when, setWhen] = useState("next"), load = useCallback((page: number) => adminClubApi.getEvents(id, when === "past", page), [id, when]);
  if (item) return <EventDetail clubId={id} id={item} onBack={() => open(null)} />;
  if (writing) return <EventForm clubId={id} onClose={() => setWriting(false)} onDone={() => setWriting(false)} />;
  return (
    <>
      <div className={s.buttons} style={{ marginBottom: 16 }}><Button onClick={() => setWriting(true)}>행사 만들기</Button><SegmentedControl aria-label="행사 기간" data={WHEN} value={when} onChange={setWhen} /></div>
      <PagedList key={when} load={load} unit="개" empty={when === "past" ? "끝난 행사가 여기에 모여요" : "행사를 만들면 여기에 보여요"}>
        {(rows) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>이름</Table.Th><Table.Th>언제</Table.Th><Table.Th>어디서</Table.Th><Table.Th>여는 곳</Table.Th><Table.Th>참석</Table.Th><Table.Th>상태</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>{rows.map((it) => <Table.Tr key={it.id}><Table.Td className={s.text}>{it.name}</Table.Td><Table.Td>{eventTime(it)}</Table.Td><Table.Td>{it.place ?? "-"}</Table.Td><Table.Td>{it.clubs[0].name}</Table.Td><Table.Td>{it.counts ? `${it.counts.total}명 중 ${it.counts.attending}명` : "-"}</Table.Td><Table.Td>{stateOf(it)}</Table.Td><Table.Td><Button size="compact-md" variant="default" onClick={() => open(it.id)}>열기</Button></Table.Td></Table.Tr>)}</Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
    </>
  );
}
