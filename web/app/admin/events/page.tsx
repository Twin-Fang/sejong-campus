"use client";

import { Button, Group, Modal, Stack, Table, TextInput, Title } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { addEventGroupManager, cancelEventByAdmin, createEventGroup, getAdminEvents, getAdminEventStatus, getEventGroups, removeEventGroupManager, renameEventGroup, type EventGroup, type EventStatus, type EventSummary } from "@/lib/api";
import { stageOf } from "@/lib/event";
import { toast, toastError } from "@/lib/toast";
import { when } from "../kstInput";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { useFail, useLoad } from "../useLoad";

/** 요청을 보내고 알린다. 성공했는지를 돌려준다 */
function useRun() {
  const fail = useFail(), [busy, setBusy] = useState(false);
  async function run(work: () => Promise<unknown>, done: string): Promise<boolean> {
    setBusy(true);
    try {
      await work();
      toast(done);
      return true;
    } catch (err) {
      toastError(fail(err));
      return false;
    } finally {
      setBusy(false);
    }
  }
  return { busy, run };
}

function GroupModal({ group, onClose, onChanged }: { group: EventGroup; onClose: () => void; onChanged: () => void }) {
  const { busy, run } = useRun(), [name, setName] = useState(group.name), [studentId, setStudentId] = useState("");
  async function rename(e: FormEvent) {
    e.preventDefault();
    if (await run(() => renameEventGroup(group.id, name.trim()), "이름을 바꿨어요")) onChanged();
  }
  async function add(e: FormEvent) {
    e.preventDefault();
    if (await run(() => addEventGroupManager(group.id, studentId.trim()), "맡을 사람으로 정했어요")) { setStudentId(""); onChanged(); }
  }
  async function remove(memberId: string) {
    if (await run(() => removeEventGroupManager(group.id, memberId), "맡은 사람에서 뺐어요")) onChanged();
  }
  return (
    <Modal opened onClose={onClose} title={group.name}>
      <Stack>
        <form onSubmit={(e) => void rename(e)}><Group align="end"><TextInput label="단체 이름" required maxLength={50} style={{ flex: 1 }} value={name} onChange={(e) => setName(e.currentTarget.value)} /><Button type="submit" variant="default" disabled={busy || !name.trim() || name.trim() === group.name}>이름 바꾸기</Button></Group></form>
        <strong>맡은 사람 {group.managers.length}명</strong>
        {group.managers.map((it) => (
          <Group key={it.memberId} justify="space-between" wrap="nowrap">
            <span>{it.name} · {it.studentId}{it.major ? ` · ${it.major}` : ""}</span>
            <Button size="compact-md" variant="default" disabled={busy} aria-label={`${it.name} 빼기`} onClick={() => void remove(it.memberId)}>빼기</Button>
          </Group>
        ))}
        {group.managers.length ? null : <p>맡을 사람을 정하면 행사를 올릴 수 있어요</p>}
        <form onSubmit={(e) => void add(e)}><Group align="end"><TextInput label="맡을 사람의 학번" description="세종캠퍼스에 가입한 학생이어야 해요" required style={{ flex: 1 }} value={studentId} onChange={(e) => setStudentId(e.currentTarget.value)} /><Button type="submit" disabled={busy || !studentId.trim()}>맡기기</Button></Group></form>
      </Stack>
    </Modal>
  );
}

function Groups() {
  const { data, error, reload } = useLoad(getEventGroups), { busy, run } = useRun(), [name, setName] = useState(""), [openedId, setOpenedId] = useState<string | null>(null);
  const opened = data?.find((it) => it.id === openedId);
  async function create(e: FormEvent) {
    e.preventDefault();
    if (await run(() => createEventGroup(name.trim()), "단체를 등록했어요")) { setName(""); void reload(); }
  }
  return (
    <Stack component="section">
      <Title order={2} size="h4">행사를 올릴 단체</Title>
      <p>학생회처럼 동아리가 아닌 단체를 등록해요. 동아리는 운영진이 바로 올릴 수 있어요.</p>
      <form onSubmit={(e) => void create(e)}><Group align="end"><TextInput label="새 단체 이름" placeholder="총학생회" required maxLength={50} value={name} onChange={(e) => setName(e.currentTarget.value)} /><Button type="submit" disabled={busy || !name.trim()}>단체 등록하기</Button></Group></form>
      {error ? <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div> : !data ? <p role="status">불러오고 있어요</p> : !data.length ? <p>첫 단체를 등록해 보세요</p> : (
        <Table.ScrollContainer minWidth={480}>
          <Table verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>단체</Table.Th><Table.Th>맡은 사람</Table.Th><Table.Th>관리</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>{data.map((it) => <Table.Tr key={it.id}><Table.Td>{it.name}</Table.Td><Table.Td>{it.managers.map((who) => who.name).join(", ") || "–"}</Table.Td><Table.Td><Button variant="default" size="xs" aria-label={`${it.name} 고치기`} onClick={() => setOpenedId(it.id)}>고치기</Button></Table.Td></Table.Tr>)}</Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      )}
      {opened ? <GroupModal key={opened.id} group={opened} onClose={() => setOpenedId(null)} onChanged={() => void reload()} /> : null}
    </Stack>
  );
}

function EventModal({ status: { event, applied, received, notArrived, waiting, serverTime }, onClose, onCanceled }: { status: EventStatus; onClose: () => void; onCanceled: () => void }) {
  const { busy, run } = useRun(), [asking, setAsking] = useState(false), now = Date.parse(serverTime), over = event.canceled || Date.parse(event.receiveEndsAt) <= now;
  async function cancel() {
    if (await run(() => cancelEventByAdmin(event.id), "행사를 취소했어요")) onCanceled();
  }
  return (
    <Modal opened onClose={onClose} title={event.name}>
      <Stack>
        <p>{event.hostName} · {event.methodLabel} {event.capacity.toLocaleString("ko-KR")}명<br />{stageOf(event, now)}<br />{when(event.receiveStartsAt)} ~ {when(event.receiveEndsAt)} · {event.place}</p>
        <p>신청 {applied}명 · 받음 {received}명 · 아직 안 옴 {notArrived}명 · 다음 순번 {waiting}명</p>
        {over ? null : asking ? (
          <>
            <strong>행사를 취소할까요?</strong>
            <p>신청한 학생에게 알려요. 되돌릴 수 없어요.</p>
            <Group><Button variant="default" onClick={() => setAsking(false)}>닫기</Button><Button loading={busy} onClick={() => void cancel()}>행사 취소하기</Button></Group>
          </>
        ) : <Group><Button variant="default" onClick={() => setAsking(true)}>행사 취소하기</Button></Group>}
      </Stack>
    </Modal>
  );
}

function Events() {
  const fail = useFail(), [status, setStatus] = useState<EventStatus | null>(null), [now] = useState(Date.now);
  const open = (event: EventSummary) => getAdminEventStatus(event.id).then(setStatus, (err) => toastError(fail(err)));
  return (
    <Stack component="section">
      <Title order={2} size="h4">모든 행사</Title>
      <PagedList load={getAdminEvents} unit="개" empty="행사가 올라오면 여기에 보여요">
        {(rows, reload) => (
          <>
            <div className={s.scroll}>
              <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
                <Table.Thead><Table.Tr>{["행사", "올린 곳", "방식", "상태", "여는 때", "관리"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead>
                <Table.Tbody>{rows.map((it) => <Table.Tr key={it.id}><Table.Td className={s.text}>{it.name}</Table.Td><Table.Td>{it.hostName}</Table.Td><Table.Td>{it.methodLabel} {it.capacity.toLocaleString("ko-KR")}명</Table.Td><Table.Td>{stageOf(it, now)}</Table.Td><Table.Td>{when(it.opensAt)}</Table.Td><Table.Td><Button variant="default" size="xs" aria-label={`${it.name} 보기`} onClick={() => void open(it)}>보기</Button></Table.Td></Table.Tr>)}</Table.Tbody>
              </Table>
            </div>
            {status ? <EventModal status={status} onClose={() => setStatus(null)} onCanceled={() => { setStatus(null); reload(); }} /> : null}
          </>
        )}
      </PagedList>
    </Stack>
  );
}

/** 행사를 올릴 단체를 등록하고, 모든 행사를 보고 취소한다 */
export default function AdminEventsPage() {
  return <Stack gap="xl"><Groups /><Events /></Stack>;
}
