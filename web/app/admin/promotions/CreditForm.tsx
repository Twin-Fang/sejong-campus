"use client";

import { Button, Group, NumberInput, Select, Stack, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { saveAdminMissionEvent, type MissionEventInput } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { toInput, toIso } from "../kstInput";
import { useFail } from "../useLoad";

const EMPTY: MissionEventInput = { title: "", description: "", method: "CODE", url: "", code: "", startsAt: "", endsAt: "", reward: 10, claimLimit: 100, enabled: true };

/** 크레딧을 주는 이벤트를 만들고 고친다 */
export function CreditForm({ event, onDone, onClose }: { event: (MissionEventInput & { id: string }) | null; onDone: () => void; onClose: () => void }) {
  const fail = useFail(), [busy, setBusy] = useState(false);
  const [input, setInput] = useState<MissionEventInput>(event ? { ...event, url: event.url ?? "", code: event.code ?? "", startsAt: toInput(event.startsAt), endsAt: toInput(event.endsAt) } : EMPTY);
  const set = (patch: Partial<MissionEventInput>) => setInput((now) => ({ ...now, ...patch }));
  async function save(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    try {
      await saveAdminMissionEvent(event?.id ?? null, { ...input, startsAt: toIso(input.startsAt), endsAt: toIso(input.endsAt) });
      toast(event ? "저장했어요" : "이벤트를 올렸어요");
      onDone();
    } catch (err) {
      toastError(fail(err, "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요."));
      setBusy(false);
    }
  }
  return (
    <form onSubmit={(e) => void save(e)}>
      <Stack maw={620}>
        <TextInput label="이름" required maxLength={40} value={input.title} onChange={(e) => set({ title: e.target.value })} />
        <TextInput label="설명" maxLength={100} value={input.description} onChange={(e) => set({ description: e.target.value })} />
        <Select label="참여 방식" allowDeselect={false} data={[{ value: "CODE", label: "현장 코드 넣기" }, { value: "LINK", label: "링크 열기" }]} value={input.method} onChange={(next) => set({ method: next as MissionEventInput["method"] })} />
        {input.method === "CODE"
          ? <TextInput label="코드" description="4자 이상 20자까지. 대소문자는 가리지 않아요" required minLength={4} maxLength={20} value={input.code ?? ""} onChange={(e) => set({ code: e.target.value })} />
          : <TextInput label="주소" description="링크는 열기만 해도 받을 수 있어 보상을 작게 정해 주세요" type="url" required maxLength={500} value={input.url ?? ""} onChange={(e) => set({ url: e.target.value })} />}
        <Group grow align="start">
          <TextInput label="시작하는 때" type="datetime-local" required value={input.startsAt} onChange={(e) => set({ startsAt: e.target.value })} />
          <TextInput label="끝나는 때" type="datetime-local" required value={input.endsAt} onChange={(e) => set({ endsAt: e.target.value })} />
        </Group>
        <Group grow align="start">
          <NumberInput label="보상 크레딧" min={1} max={100000} allowDecimal={false} value={input.reward} onChange={(next) => set({ reward: Number(next) })} />
          <NumberInput label="지급 한도" description="먼저 받는 학생부터 이 인원까지만 줘요" min={1} max={1000000} allowDecimal={false} value={input.claimLimit} onChange={(next) => set({ claimLimit: Number(next) })} />
        </Group>
        <Group><Button type="submit" loading={busy}>{event ? "저장하기" : "이벤트 올리기"}</Button><Button variant="default" onClick={onClose}>닫기</Button></Group>
      </Stack>
    </form>
  );
}
