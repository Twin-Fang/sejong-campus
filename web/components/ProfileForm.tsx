"use client";

import { useState, type FormEvent, type ReactNode } from "react";
import { Chip } from "@/components/Chip";
import type { Profile } from "@/lib/api";
import { checkEntry, toProfile, type Entry, type ProfileField } from "@/lib/profileFields";
import { DepartmentPicker } from "./DepartmentPicker";
import f from "./profile.module.css";

/** 선 아이콘. 칸 없이 선만 그린다. */
export const LineIcon = ({ d }: { d: string }) => <svg className={f.gi} viewBox="0 0 24 24" aria-hidden="true"><path d={d} /></svg>;

/**
 * 내가 적는 값 하나를 묻는 폼: 칩(있으면), 입력 칸, 까닭 줄. 버튼은 부르는 쪽이 children으로 그린다(저장하기는 type="submit").
 * ready는 값이 있고 칩도 골랐다는 뜻이다. 꺼져 있어도 저장하기를 누를 수 있고, 누르면 까닭을 알려 준다.
 */
export function ProfileForm({ field, initial, major, onSave, children }: { field: ProfileField; major?: string; initial: Entry | null; onSave: (patch: Partial<Profile>) => void; children: (ready: boolean) => ReactNode }) {
  const [value, setValue] = useState(initial?.value ?? "");
  const [kind, setKind] = useState(initial?.kind ?? "");
  const [error, setError] = useState("");
  const has = value.trim() !== "";
  const type = (text: string) => { setValue(text); setError(""); };

  function submit(e: FormEvent) {
    e.preventDefault();
    const entry = { value: value.trim(), kind };
    const why = checkEntry(field.key, entry, major);
    if (why) { setError(why); return; }
    onSave(toProfile(field.key, entry));
  }
  return (
    <form onSubmit={submit} noValidate>
      {field.kinds.length > 0 ? (
        <div className={f.kinds} role="group" aria-label={field.combo ? "종류" : "시험"}>
          {field.kinds.map((k) => <Chip key={k} selected={k === kind} onClick={() => { setKind(k); setError(""); }}>{k}</Chip>)}
        </div>
      ) : null}
      {field.combo
        ? <DepartmentPicker value={value} onChange={type} label={field.name} placeholder={field.placeholder} autoFocus />
        : <input className={f.input} aria-label={field.name} placeholder={field.placeholder} inputMode={field.inputMode} maxLength={40} autoComplete="off" autoFocus data-has={has ? "" : undefined} value={value} onChange={(e) => type(e.target.value)} />}
      {field.hint ? <p className={f.hint}>{field.hint}</p> : null}
      <p className={f.err} role="alert">{error}</p>
      {children(has && (field.kinds.length === 0 || kind !== ""))}
    </form>
  );
}
