"use client";

import { useState, type FormEvent } from "react";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { DepartmentPicker } from "@/components/DepartmentPicker";
import { Icon } from "@/components/Icon";
import { useAskLeave } from "@/components/meet/useAskLeave";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import type { EventHost, EventInput, EventMethod } from "@/lib/api";
import { attempt } from "@/lib/community";
import { DEPARTMENTS } from "@/lib/departments";
import { methodNote } from "@/lib/event";
import { useKept } from "@/lib/kept";
import { seoulTime } from "@/lib/when";
import s from "./event.module.css";

const LATE = [10, 20, 30, 60], MAX_CAPACITY = 10_000;
const TIMES = ["opensAt", "closesAt", "receiveStartsAt", "receiveEndsAt"] as const;
const toIso = (value: string) => new Date(`${value}:00+09:00`).toISOString();

type Draft = Omit<EventInput, "capacity" | "description"> & { capacity: string; description: string };
type Props = {
  title: string; submit: string; home: string; hosts: EventHost[]; methods: EventMethod[]; /** 고칠 때만 있다 */ initial?: EventInput;
  /** 신청이 열렸으면 방식과 여는 시각을 못 바꾸고 수량은 늘리기만 한다. 마감했으면 마감 시각도 못 바꾼다 */
  opened?: boolean; closed?: boolean; onSubmit: (body: EventInput) => Promise<unknown>;
};

/** 행사 올리기와 고치기. 시각은 한국 시간으로 적는다 */
export function EventForm({ title, submit, home, hosts, methods, initial, opened, closed, onSubmit }: Props) {
  const goBack = useGoBack(home), [busy, setBusy] = useState(false), [department, setDepartment] = useState("");
  const [first] = useState<Draft>(() => initial
    ? { ...initial, description: initial.description ?? "", capacity: String(initial.capacity), ...Object.fromEntries(TIMES.map((it) => [it, seoulTime(initial[it])])) }
    : { hostType: hosts[0].type, hostId: hosts[0].id, name: "", description: "", place: "", capacity: "", method: methods[0].code, opensAt: "", closesAt: "", receiveStartsAt: "", receiveEndsAt: "", lateMinutes: 20, leaveAllowed: false, departments: [] });
  const [draft, setDraft] = useKept("event", first), [narrow, setNarrow] = useState(draft.departments.length > 0);
  const set = (patch: Partial<Draft>) => setDraft((it) => ({ ...it, ...patch }));
  const { ask, dialog } = useAskLeave(!busy && JSON.stringify(draft) !== JSON.stringify(first), initial ? "저장하지 않고 나갈까요?" : "올리지 않고 나갈까요?", initial ? "고친 내용이 사라져요." : "적은 내용이 사라져요.");
  const { hostId, name, place, capacity, method, lateMinutes, leaveAllowed, departments, description } = draft, least = opened ? initial!.capacity : 1;
  const missing = !name.trim() ? "행사 이름을 적어 주세요" : !draft.opensAt || !draft.closesAt ? "신청받는 때를 골라 주세요" : !(Number(capacity) >= least) ? (opened ? `${least}명보다 줄일 수는 없어요` : "몇 명인지 적어 주세요")
    : !draft.receiveStartsAt || !draft.receiveEndsAt ? "나눠 주는 때를 골라 주세요" : !place.trim() ? "받는 곳을 적어 주세요" : "";
  function pick(text: string) {
    const found = DEPARTMENTS.some((it) => it.name === text);
    setDepartment(found ? "" : text);
    if (found && !departments.includes(text)) set({ departments: [...departments, text] });
  }
  async function send(e: FormEvent) {
    e.preventDefault();
    if (busy || missing) return;
    setBusy(true);
    // 입력칸은 분까지만 담는다. 고치지 않은 시각은 받은 값을 그대로 보내야 서버가 바꾼 것으로 보지 않는다
    const [opensAt, closesAt, receiveStartsAt, receiveEndsAt] = TIMES.map((it) => (initial && draft[it] === first[it] ? initial[it] : toIso(draft[it])));
    const body = { ...draft, name: name.trim(), place: place.trim(), description: description.trim() || null, capacity: Number(capacity), departments: narrow ? departments : [], opensAt, closesAt, receiveStartsAt, receiveEndsAt };
    if (!await attempt(() => onSubmit(body))) setBusy(false);
  }
  const time = (key: (typeof TIMES)[number], label: string, min?: string, disabled?: boolean) =>
    <TextField label={label} type="datetime-local" min={min || undefined} max="9999-12-31T23:59" disabled={disabled} value={draft[key]} onChange={(e) => set({ [key]: e.target.value })} />;
  return (
    <form className={s.page} onSubmit={(e) => void send(e)}>
      <button type="button" className={`${c.back} hit`} onClick={() => ask(goBack)}><Icon name="arrow" />뒤로</button>
      <h1>{title}</h1>
      <div className={s.form}>
        <div>
          {initial ? null : (
            <label className={ui.field}>올리는 곳
              <select value={hostId} onChange={(e) => { const host = hosts.find((it) => it.id === e.target.value)!; set({ hostId: host.id, hostType: host.type }); }}>{hosts.map((it) => <option key={it.id} value={it.id}>{it.name}</option>)}</select>
            </label>
          )}
          <TextField label="행사 이름" placeholder="기말고사 간식 나눔" maxLength={60} autoComplete="off" value={name} onChange={(e) => set({ name: e.target.value })} />
          <fieldset disabled={opened}>
            <legend>어떻게 정할까요?</legend>
            <div className={s.methods}>{methods.map((it) => <button key={it.code} type="button" aria-pressed={it.code === method} onClick={() => set({ method: it.code })}><strong>{it.label}</strong><small>{methodNote(it.code, it.immediate)}</small></button>)}</div>
          </fieldset>
          <div className={s.two}>{time("opensAt", "신청을 여는 때", undefined, opened)}{time("closesAt", "신청을 마감하는 때", draft.opensAt, closed)}</div>
          {opened ? <p className={s.fixed}>이미 신청이 열려서 정하는 방식과 여는 때는 그대로예요. 몇 명인지는 늘릴 수 있어요.</p> : null}
          <div className={s.two}>
            <TextField label="몇 명" type="number" inputMode="numeric" min={least} max={MAX_CAPACITY} step={1} placeholder="300" value={capacity} onChange={(e) => set({ capacity: e.target.value })} />
            <label className={ui.field}>늦으면 넘기기
              <select value={lateMinutes ?? ""} onChange={(e) => set({ lateMinutes: Number(e.target.value) || null })}>
                <option value="">넘기지 않기</option>
                {[...new Set([...LATE, ...(first.lateMinutes ? [first.lateMinutes] : [])])].sort((a, b) => a - b).map((it) => <option key={it} value={it}>{it}분 뒤</option>)}
              </select>
            </label>
          </div>
        </div>
        <div>
          <div className={s.two}>{time("receiveStartsAt", "나눠 주기 시작하는 때")}{time("receiveEndsAt", "나눠 주기 끝나는 때", draft.receiveStartsAt)}</div>
          <TextField label="받는 곳" placeholder="대양홀 앞 운동장" maxLength={100} autoComplete="off" value={place} onChange={(e) => set({ place: e.target.value })} />
          <fieldset>
            <legend>신청할 수 있는 사람</legend>
            <div className={s.chips}>
              <Chip selected={!leaveAllowed} onClick={() => set({ leaveAllowed: false })}>재학생</Chip>
              <Chip selected={leaveAllowed} onClick={() => set({ leaveAllowed: true })}>휴학생도</Chip>
              <Chip selected={narrow} onClick={() => setNarrow(!narrow)}>학과 고르기</Chip>
            </div>
            {narrow ? (
              <>
                <DepartmentPicker label="신청할 수 있는 학과" placeholder="학과 이름을 적어 주세요" value={department} onChange={pick} />
                {departments.length ? <div className={s.chips}>{departments.map((it) => <Chip key={it} aria-label={`${it} 빼기`} onClick={() => set({ departments: departments.filter((name) => name !== it) })}>{it} ✕</Chip>)}</div> : <p className={s.note}>학과를 고르지 않으면 모든 학과가 신청할 수 있어요.</p>}
              </>
            ) : null}
          </fieldset>
          <label className={s.area}>안내 (없어도 돼요)<textarea maxLength={1000} placeholder="줄 서는 곳, 가져올 것을 적어 주세요" value={description} onChange={(e) => set({ description: e.target.value })} /></label>
        </div>
        <div className={s.submit}><Button type="submit" variant="main" disabled={busy || !!missing}>{missing || submit}</Button></div>
      </div>
      {dialog}
    </form>
  );
}
