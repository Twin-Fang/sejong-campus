"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { CategoryIcon } from "@/components/CategoryIcon";
import { Chip } from "@/components/Chip";
import { addInterest, ApiError, type Me } from "@/lib/api";
import { INTERESTS } from "@/lib/interests";
import { useMaybeMe, useSetMe } from "@/lib/me";
import { toastError } from "@/lib/toast";
import s from "./interestGuide.module.css";

// "나중에 할게요"를 누르면 새로 고치기 전까지 다시 묻지 않는다
let later = false;

/** 관심 분야가 없는 학생에게 고르게 한다. 고르면 내 정보가 바뀌어 홈이 추천을 다시 부른다. */
export function InterestGuide() {
  const me = useMaybeMe(), setMe = useSetMe();
  const [picked, setPicked] = useState<string[]>([]);
  const [all, setAll] = useState(false), [saving, setSaving] = useState(false), [closed, setClosed] = useState(later);
  if (me?.role !== "STUDENT" || me.interests.length > 0 || closed) return null;

  const toggle = (code: string) => setPicked((now) => (now.includes(code) ? now.filter((c) => c !== code) : [...now, code]));
  async function submit() {
    setSaving(true);
    let next: Me | null = null;
    try {
      // 서버는 한 번에 하나씩 받는다
      for (const code of picked) next = await addInterest(code);
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setSaving(false);
    }
    if (next) setMe(next);
  }

  return (
    <div className={s.guide}>
      <h3>어떤 소식이 궁금해요?</h3>
      <p>고르면 나에게 맞는 공지, 공모전, 대외활동이 늘어나요.</p>
      <div className={s.chips}>
        {(all ? INTERESTS : INTERESTS.slice(0, 6)).map((i) => (
          <Chip key={i.code} selected={picked.includes(i.code)} onClick={() => toggle(i.code)}>
            <span className={s.label}><CategoryIcon code={i.code} className={s.icon} />{i.label}</span>
          </Chip>
        ))}
        {all ? null : <Chip onClick={() => setAll(true)}>더 보기</Chip>}
      </div>
      <div className={s.foot}>
        <Button variant="main" className={s.submit} disabled={saving || picked.length === 0} onClick={submit}>
          {saving ? "저장하고 있어요" : picked.length ? `${picked.length}개 골랐어요 · 추천 받기` : "관심 분야를 골라 보세요"}
        </Button>
        <Button variant="link" onClick={() => { later = true; setClosed(true); }}>나중에 할게요</Button>
      </div>
    </div>
  );
}
