import { Button, Group, Modal, Paper, Stack, Table, Text, TextInput } from "@mantine/core";
import { useState } from "react";
import { getPrizeReceiver, markPrizeSent, redrawWinner, type AdminPromotion, type AdminWinner, type PrizeReceiver } from "@/lib/api";
import { useAct } from "../../clubs/useAct";
import { toInput, toIso, when } from "../../kstInput";

const REDRAW_DAYS = 7, DAY_MS = 86_400_000;
const personOf = ({ studentId, name }: AdminWinner) => (studentId ? `${studentId} ${name}` : "탈퇴했거나 오래된 기록이에요");
function stateOf(it: AdminWinner) {
  if (it.canceledAt) return "취소했어요";
  if (it.sentAt) return "보냈어요";
  if (it.claimedAt) return it.delivery === "SHIPPING" ? "받을 곳을 알려 줬어요" : it.usedAt ? "받고 썼어요" : "받았어요";
  return Date.parse(it.claimBy) <= Date.now() ? "기한이 지났어요" : "아직 받지 않았어요";
}
type Redraw = { winner: AdminWinner; reason: string; claimBy: string };

/** 당첨했거나 선착순으로 받은 학생. 추첨에서 아직 받지 않은 당첨만 취소하고 다시 뽑을 수 있다 */
export function Winners({ data: { promotion, winners }, reload }: { data: AdminPromotion; reload: () => Promise<void> }) {
  const { busy, act, ask, dialog } = useAct(), [redraw, setRedraw] = useState<Redraw | null>(null), [receiver, setReceiver] = useState<{ winner: AdminWinner; value: PrizeReceiver } | null>(null);
  const raffle = promotion.kind === "RAFFLE", id = promotion.id;
  if (!winners.length) return null;
  const open = (winner: AdminWinner) => setRedraw({ winner, reason: "", claimBy: toInput(new Date(Math.max(Date.parse(promotion.claimBy), Date.now() + REDRAW_DAYS * DAY_MS)).toISOString()) });
  async function send() {
    if (!redraw) return;
    if (await act(() => redrawWinner(id, redraw.winner.id, { reason: redraw.reason.trim(), claimBy: toIso(redraw.claimBy) }), "다시 뽑았어요")) setRedraw(null);
    await reload();
  }
  return (
    <Paper withBorder p="lg">
      <h3 style={{ margin: 0 }}>{raffle ? "당첨한" : "받은"} 학생 {winners.filter((it) => !it.canceledAt).length}명</h3>
      <Table.ScrollContainer minWidth={760}>
        <Table verticalSpacing="sm">
          <Table.Thead><Table.Tr>{raffle ? null : <Table.Th>순서</Table.Th>}<Table.Th>학생</Table.Th><Table.Th>경품</Table.Th><Table.Th>{raffle ? "뽑은 때" : "누른 때"}</Table.Th><Table.Th>기프티콘</Table.Th><Table.Th>상태</Table.Th><Table.Th aria-label="할 일" /></Table.Tr></Table.Thead>
          <Table.Tbody>
            {winners.map((it) => (
              <Table.Tr key={it.id}>
                {raffle ? null : <Table.Td>{it.number}번째</Table.Td>}<Table.Td>{personOf(it)}</Table.Td><Table.Td>{it.prizeName}</Table.Td><Table.Td>{when(it.wonAt)}</Table.Td>
                <Table.Td>{it.image === null ? "–" : it.lastFour ? `•••• ${it.lastFour}` : "이미지"}</Table.Td><Table.Td>{stateOf(it)}</Table.Td>
                <Table.Td>
                  <Group gap="xs" justify="end" wrap="nowrap">
                    {it.receiver ? <Button size="xs" variant="default" disabled={busy} onClick={() => void act(async () => setReceiver({ winner: it, value: await getPrizeReceiver(id, it.id) }))}>받을 곳 보기</Button> : null}
                    {it.receiver ? <Button size="xs" variant="default" disabled={busy} onClick={() => ask({ title: "경품을 보냈다고 표시할까요?", desc: "학생에게 보냈다고 알리고, 적어 준 연락처와 주소를 바로 지워요. 지운 정보는 되돌릴 수 없어요.", label: "보냈다고 표시하기", run: async () => { await act(() => markPrizeSent(id, it.id), "보냈다고 표시했어요"); await reload(); } })}>보냈다고 표시하기</Button> : null}
                    {raffle && !it.canceledAt && !it.claimedAt ? <Button size="xs" variant="default" onClick={() => open(it)}>취소하고 다시 뽑기</Button> : null}
                  </Group>
                </Table.Td>
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
      </Table.ScrollContainer>
      <Modal opened={redraw !== null} onClose={() => setRedraw(null)} title="당첨을 취소하고 다시 뽑을까요?" centered closeButtonProps={{ "aria-label": "닫기" }}>
        {redraw ? (
          <form onSubmit={(e) => { e.preventDefault(); void send(); }}>
            <Stack>
              <Text>{personOf(redraw.winner)} 학생은 {redraw.winner.prizeName}을 받을 수 없어요. 남은 응모자 가운데 서버가 한 명을 무작위로 뽑고, 두 학생에게 알려요.</Text>
              <TextInput label="까닭" required maxLength={100} placeholder="예: 기한 안에 받지 않았어요" description="경품, 인원, 까닭은 이벤트 화면에서 모든 학생에게 보여요. 학생의 이름은 적지 말아 주세요. 고칠 수 없어요" inputWrapperOrder={["label", "input", "description", "error"]} value={redraw.reason} onChange={(e) => setRedraw({ ...redraw, reason: e.target.value })} />
              <TextInput label="새로 뽑힌 학생이 받는 기한" type="datetime-local" required value={redraw.claimBy} onChange={(e) => setRedraw({ ...redraw, claimBy: e.target.value })} />
              <Group justify="end"><Button variant="default" onClick={() => setRedraw(null)}>닫기</Button><Button type="submit" loading={busy} disabled={!redraw.reason.trim()}>취소하고 다시 뽑기</Button></Group>
            </Stack>
          </form>
        ) : null}
      </Modal>
      <Modal opened={receiver !== null} onClose={() => setReceiver(null)} title="받을 곳" centered closeButtonProps={{ "aria-label": "닫기" }}>
        {receiver ? <Stack gap="xs"><Text>{receiver.winner.prizeName}</Text><Text>{receiver.value.name} · {receiver.value.phone}</Text><Text>{receiver.value.address}</Text><Text c="dimmed">본 기록은 관리 기록에 남아요.</Text></Stack> : null}
      </Modal>
      {dialog}
    </Paper>
  );
}
