"use client";

import { useEffect, type ReactNode, type Ref } from "react";
import { Icon, playHit } from "./Icon";
import s from "./Composer.module.css";

export const composerNote = s.left;

const MAX_HEIGHT = 208;
// 서버 SearchRequest의 @Size(max = 300)과 맞춘다
const MAX_LENGTH = 300;

/** 질문창. Enter나 버튼이 묻기고 Shift+Enter가 줄바꿈이다. 터치 기기는 Shift가 없어 Enter가 줄바꿈이다. 빈 질문과 한도를 넘긴 질문은 보내지 않고 창에 남긴다. */
export function Composer({ value, onChange, onAsk, examples = [], inputRef, variant = "hero", busy = false, children }: {
  value: string; onChange: (value: string) => void; onAsk: (question: string) => void; examples?: string[]; inputRef: React.RefObject<HTMLTextAreaElement | null>;
  /** hero는 홈의 지도 위, thread는 대화 화면 아래에 붙는 모양 */
  variant?: "hero" | "thread";
  /** 답을 기다리는 동안에는 묻기를 막는다 */
  busy?: boolean;
  children?: ReactNode;
}) {
  // 글이 늘면 창도 자란다(여덟 줄까지)
  useEffect(() => {
    const t = inputRef.current;
    if (!t) return;
    t.style.height = "auto";
    t.style.height = `${Math.min(t.scrollHeight, MAX_HEIGHT)}px`;
  }, [value, inputRef]);
  // maxLength는 붙여 넣은 글을 말없이 잘라서 쓰지 않는다
  const length = value.trim().length;
  const over = length > MAX_LENGTH;
  const ask = (text: string) => { const question = text.trim(); if (question && question.length <= MAX_LENGTH && !busy) onAsk(question); };
  return (
    <div className={s.dock} data-map-cover="" data-variant={variant}>
      <label className={s.box}>
        <textarea
          ref={inputRef as Ref<HTMLTextAreaElement>} rows={1} placeholder="교내 정보를 물어보세요" aria-label="질문" aria-invalid={over} aria-describedby="composer-over" value={value}
          onChange={(e) => onChange(e.target.value)}
          onKeyDown={(e) => {
            // 한글 조합 중의 Enter는 글자를 확정할 뿐이라 보내지 않는다
            if (e.key !== "Enter" || e.shiftKey || e.nativeEvent.isComposing || matchMedia("(pointer: coarse)").matches) return;
            e.preventDefault();
            ask(value);
          }}
        />
        <div>
          <span>Enter 묻기 · Shift Enter 줄바꿈</span>
          <button type="button" className={`${s.send} hit`} aria-label="묻기" disabled={busy || over} onClick={(e) => { playHit(e.currentTarget); ask(value); }}><Icon name="arrow" /></button>
        </div>
      </label>
      <p id="composer-over" className={s.over} role="status">{over ? <>질문을 1자 이상 300자 이하로 적어 주세요. <span aria-hidden="true">{length}/{MAX_LENGTH}</span></> : null}</p>
      {examples.length > 0 ? (
        <div className={s.try}>
          {examples.map((q) => <button key={q} type="button" className="hit" onClick={() => ask(q)}><Icon name="arrow" />{q}</button>)}
        </div>
      ) : null}
      {children}
    </div>
  );
}
