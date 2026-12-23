"use client";

import { useState } from "react";
import { Chip } from "@/components/Chip";
import { Button } from "@/components/Button";
import type { NoticeCorrection, ReviewNotice } from "@/lib/api";
import { INTERESTS, type InterestCode } from "@/lib/interests";
import a from "../admin.module.css";
import s from "./review.module.css";

const FIRST = 6;
const DATES = [["applyStart", "신청 시작일"], ["applyEnd", "신청 마감일"]] as const;

/** 직접 고치기. 고칠 수 있는 값은 분야, 신청 시작일, 마감일뿐이고 세 값을 모두 보낸다. */
export function CorrectionForm({ notice, busy, onSave, onClose }: { notice: ReviewNotice; busy: boolean; onSave: (value: NoticeCorrection) => void; onClose: () => void }) {
  const [value, setValue] = useState<NoticeCorrection>({ category: notice.category, applyStart: notice.applyStart, applyEnd: notice.applyEnd });
  const [more, setMore] = useState(false);
  const [error, setError] = useState("");
  // 지금 분야를 앞에 두고 여섯 개만 먼저 보인다
  const current = notice.category as InterestCode;
  const codes = [...new Set([current, ...INTERESTS.map((i) => i.code)])];
  const shown = INTERESTS.filter((i) => more || codes.slice(0, FIRST).includes(i.code) || i.code === value.category);

  function submit(e: React.FormEvent) {
    e.preventDefault();
    if (value.applyStart && value.applyEnd && value.applyStart > value.applyEnd) return setError("마감일을 시작일 뒤로 골라 주세요.");
    setError("");
    onSave(value);
  }

  return (
    <form className={s.form} onSubmit={submit} aria-label={`${notice.source} 공지 고치기`}>
      <p className={s.formLabel}>분야</p>
      <div className={a.chips}>
        {shown.map((i) => (
          <Chip key={i.code} selected={value.category === i.code} onClick={() => setValue({ ...value, category: i.code })}>{i.label}</Chip>
        ))}
      </div>
      {more ? null : <button type="button" className={a.textButton} onClick={() => setMore(true)}>분야 더 보기</button>}
      <div className={s.dates}>
        {DATES.map(([key, label]) => (
          <div key={key}>
            <label className={s.formLabel}>
              {label}
              <input type="date" className={a.input} value={value[key] ?? ""} onChange={(e) => setValue({ ...value, [key]: e.target.value || null })} />
            </label>
            <button type="button" className={a.textButton} onClick={() => setValue({ ...value, [key]: null })}>비우기</button>
          </div>
        ))}
      </div>
      {error ? <p className={a.bad} role="alert">{error}</p> : null}
      <div className={s.acts}>
        <Button onClick={onClose}>닫기</Button>
        <Button type="submit" variant="main" className={s.primary} disabled={busy}>저장하기</Button>
      </div>
    </form>
  );
}
