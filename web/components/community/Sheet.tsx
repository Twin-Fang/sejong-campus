"use client";

import { useEffect, useId, useRef, type CSSProperties, type ReactNode } from "react";
import { Button } from "@/components/Button";
import s from "./community.module.css";

/** 고를 것을 담는 창. 휴대폰에서는 아래에서 올라오고 넓은 화면에서는 가운데에 뜬다. action이 없으면 닫기만 있다. */
export function Sheet({ onClose, title, desc, action, className = "", style, form, children }: { onClose: () => void; title: string; className?: string; style?: CSSProperties; desc?: string; action?: ReactNode; /** 입력칸처럼 누르는 줄이 아닌 것 */ form?: ReactNode; children?: ReactNode }) {
  const ref = useRef<HTMLDialogElement>(null), titleId = useId();
  useEffect(() => { if (!ref.current?.open) ref.current?.showModal(); }, []);
  return (
    <dialog ref={ref} className={`${s.sheet} ${className}`} style={style} aria-labelledby={titleId} onClose={onClose} onClick={(e) => { if (e.target === ref.current) onClose(); }}>
      <h2 id={titleId}>{title}</h2>
      {desc ? <p>{desc}</p> : null}
      {form}
      {children ? <div className={s.items}>{children}</div> : null}
      <div className={s.sheetActs}><Button onClick={onClose}>닫기</Button>{action}</div>
    </dialog>
  );
}
