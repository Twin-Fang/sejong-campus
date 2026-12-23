"use client";

import { useId, useState, type KeyboardEvent } from "react";
import { DEPARTMENTS, findDepartments } from "@/lib/departments";
import f from "./profile.module.css";

/** 학과 고르기. 적으면 아래에 맞는 학과가 뜨고, 위아래 화살표와 Enter나 누르기로 고른다. 목록에 있는 이름인지는 부르는 쪽이 본다. */
export function DepartmentPicker({ value, onChange, label, placeholder, autoFocus }: { value: string; onChange: (text: string) => void; label: string; placeholder?: string; autoFocus?: boolean }) {
  const id = useId();
  const [open, setOpen] = useState(false);
  const [active, setActive] = useState(0);
  // 이미 고른 이름이면 목록을 다시 띄우지 않는다
  const exact = DEPARTMENTS.some((d) => d.name === value);
  const hits = open && !exact ? findDepartments(value) : [];
  const missing = open && !exact && value.trim() !== "" && hits.length === 0;
  const pick = (name: string) => { onChange(name); setOpen(false); };

  function onKeyDown(e: KeyboardEvent<HTMLInputElement>) {
    if (e.nativeEvent.isComposing) return; // 한글을 조합하는 중의 Enter는 글자를 끝내는 것이다
    if (e.key === "ArrowDown" || e.key === "ArrowUp") {
      if (!hits.length) { setOpen(true); return; }
      e.preventDefault();
      setActive((i) => (i + (e.key === "ArrowDown" ? 1 : hits.length - 1)) % hits.length);
    } else if (e.key === "Enter" && hits[active]) {
      e.preventDefault(); // 고르기만 하고 폼은 보내지 않는다
      pick(hits[active].name);
    } else if (e.key === "Escape") setOpen(false);
  }
  return (
    <div className={f.combo}>
      <input className={f.input} role="combobox" aria-label={label} aria-autocomplete="list" aria-controls={`${id}-list`} aria-expanded={hits.length > 0} aria-activedescendant={hits[active] ? `${id}-${active}` : undefined}
        placeholder={placeholder} maxLength={40} autoComplete="off" autoFocus={autoFocus} data-has={value.trim() ? "" : undefined} value={value}
        onChange={(e) => { onChange(e.target.value); setOpen(true); setActive(0); }} onFocus={() => setOpen(true)} onBlur={() => setOpen(false)} onKeyDown={onKeyDown} />
      <div className={f.drop} hidden={!hits.length && !missing}>
        <ul id={`${id}-list`} role="listbox" aria-label={label}>
          {hits.map((d, i) => (
            // 누르는 동안 입력 칸이 초점을 잃으면 목록이 먼저 닫혀서, 누름의 기본 동작을 막는다. 화살표로 옮긴 줄은 보이는 곳으로 끌어온다. 마우스는 움직였을 때만 줄을 바꾼다(가만히 있는 마우스 밑으로 목록이 밀려 와도 화살표로 옮긴 줄이 유지된다)
            <li key={d.name} id={`${id}-${i}`} role="option" aria-selected={i === active} ref={i === active ? (el) => el?.scrollIntoView({ block: "nearest" }) : undefined} onMouseDown={(e) => e.preventDefault()} onMouseMove={() => setActive(i)} onClick={() => pick(d.name)}>
              <b>{d.name}</b><small>{d.college}</small>
            </li>
          ))}
        </ul>
        {missing ? <p role="status">맞는 학과를 찾지 못했어요. 이름을 다시 확인해 주세요.</p> : null}
      </div>
    </div>
  );
}
