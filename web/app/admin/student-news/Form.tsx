"use client";

import { Button, Group, Paper, Select, Stack, Textarea, TextInput } from "@mantine/core";
import { useRouter } from "next/navigation";
import { useState, type FormEvent } from "react";
import { linkError, periodError, toInput, type Draft } from "@/components/studentNews/draft";
import { PosterPicker } from "@/components/studentNews/PosterPicker";
import { createAdminStudentNews, getAdminOfficials, getClubs, putAdminStudentNews, uploadAdminStudentNewsPoster, type StudentNewsHost, type StudentNewsKind } from "@/lib/api";
import { KINDS } from "@/lib/studentNews";
import { AdminLink as Link } from "../AdminLink";
import { useAct } from "../clubs/useAct";
import m from "../members/members.module.css";
import { useLoad } from "../useLoad";
import { HOME } from "./parts";
import s from "./studentNews.module.css";

const SELF = "SELF";
/** 올린 그림은 붙이기 전까지 볼 주소가 없어 고른 파일을 그대로 보인다 */
const upload = async (file: File) => ({ id: (await uploadAdminStudentNewsPoster(file)).id, url: URL.createObjectURL(file) });

/** 소식을 만들거나 고친다. 확인을 거치지 않고 바로 바뀐다. self는 동아리나 단체를 고르지 않았을 때의 이름이고, group은 지금 올린 단체다. applicant는 동아리나 단체 이름 뒤에 가려진 학생이다 */
export function StudentNewsAdminForm({ id, first, self, group, applicant }: { id?: string; first: Draft; self: string; group?: StudentNewsHost["group"]; applicant?: string }) {
  const router = useRouter(), { busy, act, ask, dialog } = useAct(), { data: clubs } = useLoad(getClubs), { data: accounts } = useLoad(getAdminOfficials), [draft, setDraft] = useState(first), set = (next: Partial<Draft>) => setDraft((now) => ({ ...now, ...next })); // 포스터가 올라가는 동안에도 적을 수 있어 지금 값에 더한다
  // 멈춘 동아리나 단체의 이름은 새로 고를 수 없지만 지금 올린 이름이면 그대로 둘 수 있다
  const closed = new Set((accounts ?? []).filter((it) => it.stoppedAt || it.deletedAt).map((it) => it.id)), openClubs = (clubs ?? []).filter((it) => it.id === first.clubId || !closed.has(it.id));
  const groups = (accounts ?? []).filter((it) => it.type === "GROUP" && (it.id === group?.id || !closed.has(it.id)));
  // 이미 끝난 소식의 글자도 고칠 수 있게 지난 때는 막지 않는다
  const badPeriod = periodError(draft, 0), badLink = linkError(draft), ready = draft.kind && draft.title.trim() && draft.posters.length && draft.startsAt && draft.endsAt && !badPeriod && !badLink && draft.description.trim();
  async function save() {
    let made = id;
    if (await act(async () => { if (id) await putAdminStudentNews(id, toInput(draft)); else made = (await createAdminStudentNews(toInput(draft))).id; }, id ? "고쳤어요" : "올렸어요")) router.replace(`${HOME}/${made}`);
  }
  function submit(e: FormEvent) {
    e.preventDefault();
    if (applicant && !draft.clubId && !draft.groupId) return ask({ title: `${applicant} 학생의 이름으로 바꿀까요?`, desc: `지금은 누가 올렸는지 다른 학생에게 보이지 않아요. 저장하면 소식을 보는 모두에게 ${applicant} 학생의 입학 연도와 학과, 이름이 보여요.`, label: "이름이 보이게 저장하기", run: save });
    void save();
  }
  return (
    <form onSubmit={submit}>
      <Link href={id ? `${HOME}/${id}` : HOME} className={m.back}>{id ? "소식으로" : "학생 소식 목록으로"}</Link>
      <div className={s.cols}>
        <Paper withBorder component="section" className={m.panel}>
          <h2>{id ? "소식 고치기" : "소식 만들기"}</h2>
          <Stack>
            <Group grow align="start">
              <Select label="올린 이름" searchable allowDeselect={false} data={[{ value: SELF, label: self }, ...openClubs.map((it) => ({ value: it.id, label: it.name })), ...groups.map((it) => ({ value: it.id, label: it.name }))]} value={draft.clubId ?? draft.groupId ?? SELF}
                onChange={(next) => { const grouped = groups.some((it) => it.id === next); set({ clubId: next === SELF || grouped ? null : next, groupId: grouped ? next : null }); }} />
              <Select label="종류" allowDeselect={false} placeholder="종류를 골라 주세요" data={KINDS} value={draft.kind} onChange={(next) => set({ kind: next as StudentNewsKind })} />
            </Group>
            <TextInput label="제목" maxLength={60} value={draft.title} onChange={(e) => set({ title: e.target.value })} />
            <Group grow align="start">
              <TextInput label="시작하는 때" type="datetime-local" value={draft.startsAt} onChange={(e) => set({ startsAt: e.target.value })} />
              <TextInput label="끝나는 때" type="datetime-local" min={draft.startsAt} value={draft.endsAt} error={badPeriod} onChange={(e) => set({ endsAt: e.target.value })} />
            </Group>
            <TextInput label="장소 (없어도 돼요)" maxLength={100} value={draft.place} onChange={(e) => set({ place: e.target.value })} />
            <Textarea label="내용" maxLength={1000} autosize minRows={5} value={draft.description} onChange={(e) => set({ description: e.target.value })} />
            <TextInput label="링크 (없어도 돼요)" maxLength={500} placeholder="https://" value={draft.linkUrl} error={badLink} onChange={(e) => set({ linkUrl: e.target.value })} />
            <div className={m.confirm}><Button component={Link} href={id ? `${HOME}/${id}` : HOME} variant="default">닫기</Button><Button type="submit" loading={busy} disabled={!ready}>{id ? "고친 내용 저장하기" : "바로 올리기"}</Button></div>
          </Stack>
        </Paper>
        <Paper withBorder component="section" className={m.panel}><h2>포스터</h2><PosterPicker posters={draft.posters} upload={upload} onChange={(posters) => set({ posters })} /></Paper>
      </div>
      {dialog}
    </form>
  );
}
