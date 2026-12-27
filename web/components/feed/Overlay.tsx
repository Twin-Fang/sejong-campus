"use client";

import { useLayoutEffect, useRef, type ReactNode } from "react";
import s from "./feed.module.css";

/** 보던 화면 위에 여는 큰 창. Esc나 창 밖을 누르면 닫고, 닫으면 초점이 누른 자리로 돌아간다. onAsk를 주면 바로 닫지 않고 부른다. 브라우저가 묻지 않고 닫아도 다시 열고 부른다. */
export function Overlay({ label, className, onClose, onAsk, children }: { label: string; className: string; onClose: () => void; onAsk?: () => void; children: ReactNode }) {
  const ref = useRef<HTMLDialogElement>(null), left = useRef(false);
  useLayoutEffect(() => {
    const el = ref.current!;
    left.current = false;
    if (!el.open) el.showModal();
    el.focus();
    // 뒤로 가기로 사라질 때도 초점을 돌려준다
    return () => { left.current = true; el.close(); };
  }, []);
  const ask = () => (onAsk ? onAsk() : ref.current?.close());
  return (
    <dialog ref={ref} tabIndex={-1} className={`${s.over} ${s.tone} ${className}`} aria-label={label}
      onCancel={(e) => { if (onAsk && e.target === ref.current) { e.preventDefault(); onAsk(); } }}
      onClose={(e) => { if (e.target === ref.current && !ref.current.open && !left.current) { if (onAsk) { ref.current.showModal(); onAsk(); } else onClose(); } }}
      onClick={(e) => { if (e.target === ref.current) ask(); }}>
      {children}
    </dialog>
  );
}
