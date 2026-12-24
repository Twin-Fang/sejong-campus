"use client";

import { Button, Group, NumberInput, Select, Stack, Switch, Table, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { getAdminMissionEvents, saveAdminMissionEvent, type AdminMissionEvent, type MissionEventInput } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { useFail, useLoad } from "../useLoad";

const KST = 9 * 60 * 60 * 1000;
// 입력 칸의 시각은 한국 시간이다
const toInput = (iso: string) => (iso ? new Date(Date.parse(iso) + KST).toISOString().slice(0, 16) : "");
const toIso = (value: string) => new Date(`${value}:00+09:00`).toISOString();
const when = (iso: string) => new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", month: "long", day: "numeric", hour: "2-digit", minute: "2-digit" }).format(new Date(iso));
const EMPTY: MissionEventInput = { title: "", description: "", method: "CODE", url: "", code: "", startsAt: "", endsAt: "", reward: 10, claimLimit: 100, enabled: true };
const state = ({ event, paid }: AdminMissionEvent) => {
  const now = Date.now();
  if (!event.enabled) return "껐어요";
  if (Date.parse(event.endsAt) <= now) return "끝났어요";
  if (Date.parse(event.startsAt) > now) return "시작 전이에요";
  return paid / event.reward >= event.claimLimit ? "마감됐어요" : "진행 중이에요";
};

export default function MissionEventsPage() {
  const { data: events, error, reload } = useLoad(getAdminMissionEvents);
  const fail = useFail();
  const [editing, setEditing] = useState<{ id: string | null; input: MissionEventInput } | null>(null);
  const [busy, setBusy] = useState(false);
  const set = (patch: Partial<MissionEventInput>) => setEditing((now) => now && { ...now, input: { ...now.input, ...patch } });

  async function save(e: FormEvent) {
    e.preventDefault();
    if (!editing) return;
    const { id, input } = editing;
    if (!input.startsAt || !input.endsAt) return toastError("시작하는 때와 끝나는 때를 골라 주세요.");
    setBusy(true);
    try {
      await saveAdminMissionEvent(id, { ...input, startsAt: toIso(input.startsAt), endsAt: toIso(input.endsAt) });
      toast("저장했어요");
      setEditing(null);
      await reload();
    } catch (err) {
      toastError(fail(err, "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요."));
    } finally {
      setBusy(false);
    }
  }
  const edit = ({ event: { id, ...input } }: AdminMissionEvent) =>
    setEditing({ id, input: { ...input, url: input.url ?? "", code: input.code ?? "", startsAt: toInput(input.startsAt), endsAt: toInput(input.endsAt) } });

  if (editing) {
    const { input } = editing;
    return (
      <form onSubmit={(e) => void save(e)}>
        <Stack maw={520}>
          <TextInput label="이름" required maxLength={40} value={input.title} onChange={(e) => set({ title: e.target.value })} />
          <TextInput label="설명" maxLength={100} value={input.description} onChange={(e) => set({ description: e.target.value })} />
          <Select label="참여 방식" allowDeselect={false} data={[{ value: "CODE", label: "현장 코드 넣기" }, { value: "LINK", label: "링크 열기" }]} value={input.method} onChange={(next) => set({ method: next as MissionEventInput["method"] })} />
          {input.method === "CODE"
            ? <TextInput label="코드" description="4자 이상 20자까지. 대소문자는 가리지 않아요" required minLength={4} maxLength={20} value={input.code ?? ""} onChange={(e) => set({ code: e.target.value })} />
            : <TextInput label="주소" description="링크는 열기만 해도 받을 수 있어 보상을 작게 정해 주세요" type="url" required maxLength={500} value={input.url ?? ""} onChange={(e) => set({ url: e.target.value })} />}
          <TextInput label="시작하는 때" type="datetime-local" required value={input.startsAt} onChange={(e) => set({ startsAt: e.target.value })} />
          <TextInput label="끝나는 때" type="datetime-local" required value={input.endsAt} onChange={(e) => set({ endsAt: e.target.value })} />
          <NumberInput label="보상 크레딧" min={1} max={100000} allowDecimal={false} value={input.reward} onChange={(next) => set({ reward: Number(next) })} />
          <NumberInput label="지급 한도" description="먼저 받는 학생부터 이 인원까지만 줘요" min={1} max={1000000} allowDecimal={false} value={input.claimLimit} onChange={(next) => set({ claimLimit: Number(next) })} />
          <Switch color="dark" label="학생에게 보이기" checked={input.enabled} onChange={(e) => set({ enabled: e.currentTarget.checked })} />
          <Group>
            <Button type="submit" loading={busy}>저장하기</Button>
            <Button variant="default" onClick={() => setEditing(null)}>닫기</Button>
          </Group>
        </Stack>
      </form>
    );
  }
  return (
    <Stack>
      <p>학생의 크레딧 화면에 뜨는 이벤트를 만들어요. 저장하면 바로 반영돼요.</p>
      <Group><Button onClick={() => setEditing({ id: null, input: EMPTY })}>이벤트 만들기</Button></Group>
      {error ? (
        <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>
      ) : !events ? (
        <p role="status">불러오고 있어요</p>
      ) : !events.length ? (
        <p>첫 이벤트를 만들어 보세요</p>
      ) : (
        <Table.ScrollContainer minWidth={720}>
          <Table verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>이름</Table.Th><Table.Th>기간</Table.Th><Table.Th>상태</Table.Th><Table.Th>보상</Table.Th><Table.Th>받은 학생</Table.Th><Table.Th>지급한 크레딧</Table.Th><Table.Th /></Table.Tr></Table.Thead>
            <Table.Tbody>
              {events.map((it) => (
                <Table.Tr key={it.event.id}>
                  <Table.Td>{it.event.title}</Table.Td>
                  <Table.Td>{when(it.event.startsAt)} ~ {when(it.event.endsAt)}</Table.Td>
                  <Table.Td>{state(it)}</Table.Td>
                  <Table.Td>{it.event.reward.toLocaleString("ko-KR")}</Table.Td>
                  <Table.Td>{it.participants.toLocaleString("ko-KR")} / {it.event.claimLimit.toLocaleString("ko-KR")}</Table.Td>
                  <Table.Td>{it.paid.toLocaleString("ko-KR")}</Table.Td>
                  <Table.Td><Button variant="default" size="xs" onClick={() => edit(it)}>고치기</Button></Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      )}
    </Stack>
  );
}
