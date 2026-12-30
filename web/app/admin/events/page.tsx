"use client";

import { Button, Group, Modal, Stack, Table, Title } from "@mantine/core";
import { useState } from "react";
import { cancelEventByAdmin, getAdminEvents, getAdminEventStatus, type EventStatus, type EventSummary } from "@/lib/api";
import { stageOf } from "@/lib/event";
import { toast, toastError } from "@/lib/toast";
import { AdminLink as Link } from "../AdminLink";
import { when } from "../kstInput";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { useFail } from "../useLoad";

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

/** 모든 행사를 보고 취소한다. 행사를 올릴 단체는 공식 계정에서 만든다 */
export default function AdminEventsPage() {
  return <Stack gap="xl"><p>행사는 동아리와 공식 계정이 올려요. 학생회 같은 단체는 <Link href="/admin/accounts">공식 계정</Link>에서 만들고 맡을 학생을 정해요.</p><Events /></Stack>;
}
