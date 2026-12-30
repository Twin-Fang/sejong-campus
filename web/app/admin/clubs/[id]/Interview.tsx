import { Button, Group, Select, Table, TextInput } from "@mantine/core";
import { useState } from "react";
import { adminClubApi, type RecruitApplication, type RecruitApplications } from "@/lib/api";
import { addWindow, answeredCount, checkInterview, interviewFields, interviewTime, isChangeWaiting, isInterviewee, toInterviewInput, unplacedReason } from "@/lib/interview";
import s from "../../members/members.module.css";
import type { useAct } from "../useAct";
import { Form, Panel } from "./parts";

type Act = ReturnType<typeof useAct>;
type Props = { clubId: string; data: RecruitApplications; busy: boolean; act: Act["act"]; ask: Act["ask"] };

/** 면접 시간 열기와 고치기. fixed면 장소와 답변 마감만 바꾼다 */
function InterviewForm({ clubId, data: { postId, interview }, fixed, busy, act, onClose }: Omit<Props, "ask"> & { fixed: boolean; onClose: () => void }) {
  const [input, setInput] = useState(() => interviewFields(interview)), { problem, count, seats, ready } = checkInterview(input), set = (next: Partial<typeof input>) => setInput({ ...input, ...next });
  const setWindow = (index: number, next: Partial<(typeof input)["windows"][number]>) => set({ windows: input.windows.map((it, i) => (i === index ? { ...it, ...next } : it)) });
  const save = () => act(() => adminClubApi.saveInterview(clubId, postId, toInterviewInput(input)), interview ? "면접 시간을 고쳤어요" : "면접 시간을 열었어요").then((ok) => { if (ok) onClose(); });
  return (
    <Form title={interview ? "면접 시간 고치기" : "면접 시간 열기"} about={fixed ? "이미 시간을 알린 학생이 있어서 장소와 답변 마감만 바꿀 수 있어요." : problem || (count ? `${count}번 열고 ${seats}명까지 볼 수 있어요.` : undefined)} submit={interview ? "고친 시간 저장하기" : "면접 시간 열기"} busy={busy} ready={ready} onSubmit={() => void save()} onClose={onClose}>
      {fixed ? null : (
        <>
          {input.windows.map((it, i) => (
            <Group key={i} align="end">
              <TextInput label="면접하는 날" type="date" required value={it.day} onChange={(e) => setWindow(i, { day: e.target.value })} />
              <TextInput label="시작" type="time" required value={it.startsTime} onChange={(e) => setWindow(i, { startsTime: e.target.value })} />
              <TextInput label="끝" type="time" required value={it.endsTime} onChange={(e) => setWindow(i, { endsTime: e.target.value })} />
              {input.windows.length > 1 ? <Button variant="default" onClick={() => set({ windows: input.windows.filter((_, index) => index !== i) })}>빼기</Button> : null}
            </Group>
          ))}
          <div><Button variant="default" disabled={input.windows.length >= 14} onClick={() => set({ windows: addWindow(input.windows) })}>날짜 더하기</Button></div>
          <TextInput label="한 번에 걸리는 시간(분)" type="number" min={5} max={180} required value={input.minutes} onChange={(e) => set({ minutes: e.target.value })} />
          <TextInput label="같은 시간에 보는 인원" type="number" min={1} max={20} required value={input.capacity} onChange={(e) => set({ capacity: e.target.value })} />
        </>
      )}
      <TextInput label="장소나 온라인 회의 링크" maxLength={300} required value={input.place} onChange={(e) => set({ place: e.target.value })} />
      <TextInput label="언제까지 답을 받을까요?" type="datetime-local" required value={input.until} onChange={(e) => set({ until: e.target.value })} />
    </Form>
  );
}

/** 운영진이 하는 면접 시간 일을 관리자가 대신한다 */
export function Interview({ clubId, data, busy, act, ask }: Props) {
  const { postId, process, applications, interview } = data, [editing, setEditing] = useState(false);
  const people = applications.filter((it) => isInterviewee(process, it)), open = people.filter((it) => !it.interview.sent), waiting = open.filter((it) => !it.interview.available).length, planned = open.filter((it) => it.interview.at).length;
  if (editing) return <Panel title="면접"><InterviewForm clubId={clubId} data={data} fixed={open.length < people.length} busy={busy} act={act} onClose={() => setEditing(false)} /></Panel>;
  const state = ({ interview: it }: RecruitApplication) => (isChangeWaiting(it) ? `바꿔 달라고 했어요: ${it.changeReason}` : it.sent ? "알렸어요" : it.at ? "알리기 전이에요" : unplacedReason(it));
  return (
    <Panel title="면접">
      <p>{interview ? `${interview.place} · ${interviewTime(interview.answerUntil)}까지 답을 받아요. 알리지 않은 ${open.length}명 중 ${answeredCount(open)}명이 답했어요.` : "아직 면접 시간을 열기 전이에요."}</p>
      <div className={s.buttons}>
        <Button variant="default" onClick={() => setEditing(true)}>{interview ? "면접 시간 고치기" : "면접 시간 열기"}</Button>
        {interview?.answerOpen && waiting ? <Button variant="default" disabled={busy} onClick={() => void act(() => adminClubApi.remindInterview(clubId, postId), "답하지 않은 학생에게 알렸어요")}>답 안 한 {waiting}명에게 다시 알리기</Button> : null}
        {interview && answeredCount(open) ? <Button variant="default" disabled={busy} onClick={() => void act(() => adminClubApi.planInterview(clubId, postId), "시간표를 짰어요")}>시간표 짜기</Button> : null}
        {planned ? <Button disabled={busy} onClick={() => ask({ title: `${planned}명에게 면접 시간을 알릴까요?`, desc: "알린 뒤에도 한 명씩 옮길 수 있고, 옮기면 그 학생에게 다시 알려요.", label: "확정하고 알리기", run: () => act(() => adminClubApi.confirmInterview(clubId, postId), "면접 시간을 알렸어요") })}>시간 확정하기</Button> : null}
      </div>
      {interview && people.length ? (
        <div className={s.scroll} style={{ marginTop: 16 }}>
          <Table className={s.table} verticalSpacing="sm">
            <Table.Thead><Table.Tr><Table.Th>이름</Table.Th><Table.Th>면접 시간</Table.Th><Table.Th>상태</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>
              {people.map((it) => (
                <Table.Tr key={it.id}>
                  <Table.Td>{it.name}</Table.Td>
                  <Table.Td><Select aria-label={`${it.name}의 면접 시간`} placeholder="시간 정하기" allowDeselect={false} disabled={busy} data={interview.slots.map((slot) => ({ value: slot, label: `${interviewTime(slot)}${it.interview.available?.includes(slot) ? " · 고른 시간" : ""}` }))} value={it.interview.at} onChange={(next) => { if (next) void act(() => adminClubApi.moveInterview(clubId, postId, it.id, next), it.interview.sent ? "옮기고 학생에게 알렸어요" : "시간을 정했어요"); }} /></Table.Td>
                  <Table.Td className={s.text}>{state(it)}{isChangeWaiting(it.interview) ? <> <Button size="compact-sm" variant="default" disabled={busy} onClick={() => void act(() => adminClubApi.keepInterview(clubId, postId, it.id), "그대로 두고 학생에게 알렸어요")}>그대로 두기</Button></> : null}</Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      ) : null}
    </Panel>
  );
}
