"use client";

import { Badge, Button, Group, SegmentedControl, Stack, Table } from "@mantine/core";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { getAdminPromotions, saveAdminMissionEvent, stopPromotion, type AdminPromotionSummary, type PromotionKind } from "@/lib/api";
import { KIND_LABEL } from "@/lib/promotion";
import { useAdmin } from "../adminMe";
import { AdminLink as Link } from "../AdminLink";
import { useAct } from "../clubs/useAct";
import { when } from "../kstInput";
import { useLoad } from "../useLoad";
import { CreditForm } from "./CreditForm";
import { PromotionForm } from "./PromotionForm";
import { stateOf } from "./state";

const KINDS: PromotionKind[] = ["RAFFLE", "FIRST_COME", "CREDIT"];
const count = (n: number) => n.toLocaleString("ko-KR");
const joined = (it: AdminPromotionSummary) =>
  it.kind === "CREDIT" ? `${count(it.participants)} / ${count(it.limit)}명` : it.stage === "SOON" ? `여는 알림 ${count(it.alarms)}명` : it.kind === "RAFFLE" ? `${count(it.participants)}명 응모` : `${count(it.participants)}명이 눌렀어요`;

/** 세종캠퍼스가 여는 이벤트를 만들고 멈춘다. 크레딧 이벤트도 여기에 있다 */
export default function AdminPromotionsPage() {
  const router = useRouter(), { can } = useAdmin(), allowed = (kind: PromotionKind) => can(kind === "CREDIT" ? "MISSION" : "PROMOTION"), kinds = KINDS.filter(allowed);
  const { data: all, error, reload } = useLoad(getAdminPromotions), data = all?.filter((it) => allowed(it.kind)), { busy, act, ask, dialog } = useAct();
  const [editing, setEditing] = useState<{ kind: PromotionKind; credit: AdminPromotionSummary["credit"] } | null>(null);

  if (editing) {
    const close = () => setEditing(null);
    return (
      <Stack>
        {editing.credit ? null : <SegmentedControl aria-label="주는 방법" style={{ alignSelf: "start" }} value={editing.kind} onChange={(kind) => setEditing({ kind: kind as PromotionKind, credit: null })} data={kinds.map((value) => ({ value, label: KIND_LABEL[value] }))} />}
        {editing.kind === "CREDIT" ? <CreditForm event={editing.credit} onClose={close} onDone={() => { close(); void reload(); }} />
          : <PromotionForm key={editing.kind} kind={editing.kind} saved={null} onClose={close} onDone={(id) => router.push(`/admin/promotions/${id}`)} />}
      </Stack>
    );
  }
  const setStopped = (it: AdminPromotionSummary, stopped: boolean) => async () => {
    const done = await act(() => (it.credit ? saveAdminMissionEvent(it.id, { ...it.credit, enabled: !stopped }) : stopPromotion(it.id, stopped)), stopped ? "이벤트를 멈췄어요" : "이벤트를 다시 열었어요");
    if (done) await reload();
  };
  return (
    <Stack>
      <p>세종캠퍼스가 여는 이벤트예요. 학생회와 동아리의 행사는 행사 신청에서 봐요.</p>
      <Group><Button onClick={() => setEditing({ kind: kinds[0], credit: null })}>이벤트 만들기</Button></Group>
      {error ? <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>
        : !data ? <p role="status">불러오고 있어요</p>
        : !data.length ? <p>첫 이벤트를 만들어 보세요</p>
        : (
          <Table.ScrollContainer minWidth={820}>
            <Table verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>이름</Table.Th><Table.Th>종류</Table.Th><Table.Th>기간</Table.Th><Table.Th>상태</Table.Th><Table.Th>참여</Table.Th><Table.Th aria-label="할 일" /></Table.Tr></Table.Thead>
              <Table.Tbody>
                {data.map((it) => (
                  <Table.Tr key={it.id}>
                    <Table.Td>{it.title}</Table.Td>
                    <Table.Td>{KIND_LABEL[it.kind]}{it.credit ? ` · ${it.credit.method === "CODE" ? "현장 코드" : "링크"}` : ""}</Table.Td>
                    <Table.Td>{when(it.startsAt)}<br />~ {when(it.endsAt)}</Table.Td>
                    <Table.Td>{stateOf(it)}{it.missing && !(it.kind === "FIRST_COME" && it.stage === "ENDED") ? <><br /><Badge color="orange" miw="max-content">기프티콘 {count(it.missing)}개 모자라요</Badge></> : null}</Table.Td>
                    <Table.Td>{joined(it)}</Table.Td>
                    <Table.Td>
                      <Group gap="xs" wrap="nowrap" justify="end">
                        {it.credit ? <Button variant="default" size="xs" onClick={() => setEditing({ kind: "CREDIT", credit: it.credit })}>고치기</Button>
                          : <Button component={Link} href={`/admin/promotions/${it.id}`} variant="default" size="xs">자세히 보기</Button>}
                        {it.stopped ? <Button variant="default" size="xs" disabled={busy} onClick={() => void setStopped(it, false)()}>다시 열기</Button>
                          : it.stage === "ENDED" && it.kind !== "RAFFLE" || it.drawn ? null
                          : <Button variant="default" size="xs" disabled={busy} onClick={() => ask({ title: "이벤트를 멈출까요?", desc: `${it.title}에 더 참여할 수 없어요. ${it.kind === "RAFFLE" ? "멈춘 동안에는 뽑지도 않아요. " : ""}이미 참여한 학생의 기록은 그대로 남고, 다시 열 수 있어요.`, label: "멈추기", run: setStopped(it, true) })}>멈추기</Button>}
                      </Group>
                    </Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </Table.ScrollContainer>
        )}
      {dialog}
    </Stack>
  );
}
