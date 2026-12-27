import { Badge, Button, Group, Paper, Table, Textarea } from "@mantine/core";
import { useState } from "react";
import { addGifticonCodes, addGifticonImage, removeGifticon, type AdminGifticon, type AdminPrize } from "@/lib/api";
import { toast } from "@/lib/toast";
import { useAct } from "../../clubs/useAct";
import { when } from "../../kstInput";
import { FilePick } from "./FilePick";

const FIRST = 5;

/** 경품 하나의 기프티콘. 번호는 올린 뒤 관리자에게도 끝 네 자리만 보인다 */
export function Gifticons({ promotionId, prize, gifticons, locked, reload }: { promotionId: string; prize: AdminPrize; gifticons: AdminGifticon[]; locked: boolean; reload: () => Promise<void> }) {
  const { busy, act, ask, dialog } = useAct(), [text, setText] = useState(""), [all, setAll] = useState(false);
  const codes = text.split("\n").map((it) => it.trim()).filter(Boolean), enough = prize.uploaded >= prize.quantity;
  async function addCodes() {
    if (await act(() => addGifticonCodes(promotionId, prize.id, codes), `번호 ${codes.length}개를 올렸어요`)) setText("");
    await reload();
  }
  async function addImages(files: File[]) {
    let done = 0;
    // 한 장이 거절되면 거기서 멈추고 까닭을 알린다. 앞에 올린 것은 남는다
    for (const file of files) { if (!(await act(() => addGifticonImage(promotionId, prize.id, file)))) break; done++; }
    if (done) toast(`이미지 ${done}개를 올렸어요`);
    await reload();
  }
  return (
    <Paper withBorder p="lg">
      <Group><h3 style={{ margin: 0 }}>{prize.name} {prize.quantity}명</h3><Badge color={enough ? "green" : "orange"}>{prize.uploaded} / {prize.quantity}개 올렸어요</Badge></Group>
      {locked ? <p>선착순은 열린 뒤에 기프티콘을 바꿀 수 없어요.</p> : (
        <Group align="end" mt="sm">
          <Textarea label="번호로 올리기" placeholder="한 줄에 하나씩 붙여 넣어 주세요" autosize minRows={3} maxRows={8} w={320} autoComplete="off" spellCheck={false} value={text} onChange={(e) => setText(e.target.value)} />
          <Button disabled={!codes.length} loading={busy} onClick={() => void addCodes()}>{codes.length ? `번호 ${codes.length}개 올리기` : "번호 올리기"}</Button>
          <FilePick label="이미지 올리기" busy={busy} multiple onPick={addImages} />
        </Group>
      )}
      {gifticons.length ? (
        <Table mt="md" verticalSpacing="xs">
          <Table.Thead><Table.Tr><Table.Th>번호</Table.Th><Table.Th>올린 때</Table.Th><Table.Th>상태</Table.Th><Table.Th aria-label="할 일" /></Table.Tr></Table.Thead>
          <Table.Tbody>
            {(all ? gifticons : gifticons.slice(0, FIRST)).map((it) => (
              <Table.Tr key={it.id}>
                <Table.Td>{it.lastFour ? `•••• ${it.lastFour}` : "이미지"}</Table.Td><Table.Td>{when(it.createdAt)}</Table.Td><Table.Td>{it.given ? "학생이 받았어요" : "남아 있어요"}</Table.Td>
                <Table.Td ta="right">{it.given || locked ? null : <Button variant="subtle" size="xs" onClick={() => ask({ title: "기프티콘을 뺄까요?", desc: "뺀 기프티콘은 되돌릴 수 없어요. 다시 쓰려면 새로 올려 주세요.", label: "빼기", run: async () => { await act(() => removeGifticon(promotionId, it.id), "기프티콘을 뺐어요"); await reload(); } })}>빼기</Button>}</Table.Td>
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
      ) : null}
      {gifticons.length > FIRST && !all ? <Button variant="subtle" onClick={() => setAll(true)}>{gifticons.length}개 모두 보기</Button> : null}
      <p>번호와 이미지는 받은 학생에게만 모두 보여요. 여기에는 끝 네 자리만 보여요.</p>
      {dialog}
    </Paper>
  );
}
