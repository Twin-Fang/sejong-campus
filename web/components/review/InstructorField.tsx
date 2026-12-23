"use client";

import { useEffect, useEffectEvent, useState } from "react";
import { Chip } from "@/components/Chip";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { getInstructors } from "@/lib/api";

const MANY = 6;

/** 교수 고르기. 그 학기에 열린 분반에서 고르고, 학교에서 받지 못했으면 직접 적는다. */
export function InstructorField({ courseNumber, value, onChange }: { courseNumber: string; value: string; onChange: (value: string) => void }) {
  const [found, setFound] = useState<string[] | null>(null);
  // 고치는 중이면 전에 고른 교수를 바꾸지 않고, 목록에 없어도 고른 채로 보여 준다
  const show = useEffectEvent((names: string[]) => {
    setFound(value && names.length && !names.includes(value) ? [value, ...names] : names);
    if (!value && names.length === 1) onChange(names[0]);
  });
  useEffect(() => {
    let alive = true;
    getInstructors(courseNumber).catch((): string[] => []).then((names) => { if (alive) show(names); });
    return () => { alive = false; };
  }, [courseNumber]);
  if (!found) return <p role="status">교수님을 불러오고 있어요</p>;
  if (!found.length) return <TextField label="교수님" value={value} maxLength={50} onChange={(e) => onChange(e.target.value)} />;
  if (found.length > MANY) {
    return <label className={ui.field}>교수님<select value={value} onChange={(e) => onChange(e.target.value)}><option value="" disabled>골라 주세요</option>{found.map((it) => <option key={it}>{it}</option>)}</select></label>;
  }
  return <fieldset><legend>교수님</legend><p>{found.map((it) => <Chip key={it} selected={value === it} onClick={() => onChange(it)}>{it}</Chip>)}</p></fieldset>;
}
