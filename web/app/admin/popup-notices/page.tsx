"use client";

import { Button, Group, Stack, Switch, Table, Textarea, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { getAdminPopupNotices, saveAdminPopupNotice, type AdminPopupNotice, type PopupNoticeInput } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { toInput, toIso, when } from "../kstInput";
import { useFail, useLoad } from "../useLoad";

const BODY_MAX = 300;
const EMPTY: PopupNoticeInput = { title: "", body: "", url: "", startsAt: "", endsAt: "", enabled: true };
const state = (notice: AdminPopupNotice) => {
  const now = Date.now();
  if (!notice.enabled) return "껐어요";
  if (Date.parse(notice.endsAt) <= now) return "끝났어요";
  return Date.parse(notice.startsAt) > now ? "시작 전이에요" : "보이고 있어요";
};

export default function PopupNoticesPage() {
  const { data: notices, error, reload } = useLoad(getAdminPopupNotices);
  const fail = useFail();
  const [editing, setEditing] = useState<{ id: string | null; input: PopupNoticeInput } | null>(null);
  const [busy, setBusy] = useState(false);
  const set = (patch: Partial<PopupNoticeInput>) => setEditing((now) => now && { ...now, input: { ...now.input, ...patch } });

  async function save(id: string | null, input: PopupNoticeInput, done: string) {
    setBusy(true);
    try {
      await saveAdminPopupNotice(id, input);
      toast(done);
      setEditing(null);
      await reload();
    } catch (err) {
      toastError(fail(err, "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요."));
    } finally {
      setBusy(false);
    }
  }
  function submit(e: FormEvent) {
    e.preventDefault();
    if (!editing) return;
    const { id, input } = editing;
    void save(id, { ...input, url: input.url?.trim() ?? "", startsAt: toIso(input.startsAt), endsAt: toIso(input.endsAt) }, "저장했어요");
  }
  const edit = ({ id, ...input }: AdminPopupNotice) =>
    setEditing({ id, input: { ...input, url: input.url ?? "", startsAt: toInput(input.startsAt), endsAt: toInput(input.endsAt) } });
  const toggle = ({ id, ...input }: AdminPopupNotice) =>
    void save(id, { ...input, enabled: !input.enabled }, input.enabled ? "공지를 껐어요" : "공지를 켰어요");

  if (editing) {
    const { input } = editing;
    return (
      <form onSubmit={submit}>
        <Stack maw={520}>
          <TextInput label="제목" required maxLength={40} value={input.title} onChange={(e) => set({ title: e.target.value })} />
          <Textarea label="내용" required maxLength={BODY_MAX} autosize minRows={4} description={`${input.body.length}/${BODY_MAX}자`} inputWrapperOrder={["label", "input", "description", "error"]}
            value={input.body} onChange={(e) => set({ body: e.target.value })} />
          <TextInput label="링크" description="넣으면 자세히 보기 버튼이 생겨요. https:// 주소나 /credit 같은 앱 화면 주소를 적어 주세요" maxLength={500} value={input.url ?? ""} onChange={(e) => set({ url: e.target.value })} />
          <TextInput label="시작하는 때" type="datetime-local" required value={input.startsAt} onChange={(e) => set({ startsAt: e.target.value })} />
          <TextInput label="끝나는 때" type="datetime-local" required value={input.endsAt} onChange={(e) => set({ endsAt: e.target.value })} />
          <Switch color="dark" label="앱에서 보이기" checked={input.enabled} onChange={(e) => set({ enabled: e.currentTarget.checked })} />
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
      <p>앱을 켜면 아래에서 올라오는 공지예요. 푸시는 보내지 않아요. 다시 보지 않기에 체크한 사람에게는 고쳐도 다시 뜨지 않으니, 새 소식은 새로 만들어 주세요.</p>
      <Group><Button onClick={() => setEditing({ id: null, input: EMPTY })}>팝업 공지 만들기</Button></Group>
      {error ? (
        <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>
      ) : !notices ? (
        <p role="status">불러오고 있어요</p>
      ) : !notices.length ? (
        <p>첫 팝업 공지를 만들어 보세요</p>
      ) : (
        <Table.ScrollContainer minWidth={720}>
          <Table verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>제목</Table.Th><Table.Th>기간</Table.Th><Table.Th>상태</Table.Th><Table.Th /></Table.Tr></Table.Thead>
            <Table.Tbody>
              {notices.map((it) => (
                <Table.Tr key={it.id}>
                  <Table.Td>{it.title}</Table.Td>
                  <Table.Td>{when(it.startsAt)} ~ {when(it.endsAt)}</Table.Td>
                  <Table.Td>{state(it)}</Table.Td>
                  <Table.Td>
                    <Group gap="xs" wrap="nowrap">
                      <Button variant="default" size="xs" onClick={() => edit(it)}>고치기</Button>
                      <Button variant="default" size="xs" disabled={busy} onClick={() => toggle(it)}>{it.enabled ? "끄기" : "켜기"}</Button>
                    </Group>
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      )}
    </Stack>
  );
}
