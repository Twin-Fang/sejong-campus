"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Sheet } from "@/components/community/Sheet";
import type { Term, Timetable } from "@/lib/api";
import { OPEN_TERMS } from "@/lib/timetable";
import s from "./timetable.module.css";

/** 학기와 시간표를 함께 고르는 창. 지난 학기는 접어 두어 학기가 쌓여도 길어지지 않는다. */
export function TimetablePicker({ terms, all, term, picked, importing, onPick, onCreate, onImport, onClose }: { terms: Term[]; all: Timetable[]; term: Term; picked: Timetable | null; importing: boolean; onPick: (term: Term, id: string | null) => void; onCreate: (term: Term) => void; onImport: () => void; onClose: () => void }) {
  const [showsPast, setShowsPast] = useState(terms.indexOf(term) >= OPEN_TERMS);
  const past = terms.length - OPEN_TERMS;
  return (
    <Sheet title="시간표 고르기" onClose={onClose}>
      <ul className={s.terms}>
        {(showsPast ? terms : terms.slice(0, OPEN_TERMS)).map((it, i) => {
          const mine = all.filter((row) => row.year === it.year && row.termCode === it.code);
          return (
            <li key={`${it.year}-${it.code}`}>
              <h3>{it.year}년 {it.name}</h3>
              <p className={s.chips}>
                {mine.map((row) => <Chip key={row.id} selected={row === picked} onClick={() => onPick(it, row.id)}>{row.name}{row.main ? " · 대표" : ""}</Chip>)}
                {i >= OPEN_TERMS ? null : mine.length ? <Chip onClick={() => onCreate(it)}>새 시간표</Chip> : <Chip selected={it === term} onClick={() => onPick(it, null)}>이 학기로 짜기</Chip>}
              </p>
            </li>
          );
        })}
      </ul>
      {past > 0 && !showsPast ? <Button className={s.wide} onClick={() => setShowsPast(true)}>지난 학기 {past}개 보기</Button> : null}
      <Button className={s.wide} disabled={importing} onClick={onImport}>{importing ? "가져오고 있어요" : "지난 시간표 가져오기"}</Button>
    </Sheet>
  );
}
