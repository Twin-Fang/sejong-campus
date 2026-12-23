"use client";

import { useEffect, useId, useRef, type ReactNode } from "react";
import s from "./ui.module.css";

/** 확인 창. 창 밖을 누르거나 Esc를 누르면 닫힌다. 버튼은 actions로 받는다(왼쪽은 "닫기"). */
export function Dialog({ open, onClose, title, children, actions }: { open: boolean; onClose: () => void; title: string; children?: ReactNode; actions: ReactNode }) {
  const ref = useRef<HTMLDialogElement>(null);
  const titleId = useId();
  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (open && !el.open) el.showModal();
    if (!open && el.open) el.close();
  }, [open]);
  return (
    <dialog ref={ref} className={s.dialog} aria-labelledby={titleId} onClose={onClose} onClick={(e) => { if (e.target === ref.current) onClose(); }}>
      <h2 id={titleId}>{title}</h2>
      {children ? <p>{children}</p> : null}
      <div className={s.dialogActions}>{actions}</div>
    </dialog>
  );
}
