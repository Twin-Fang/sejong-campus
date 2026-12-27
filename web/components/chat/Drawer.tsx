"use client";

import { useEffect, useRef, type ReactNode } from "react";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import s from "./chat.module.css";

/** 오른쪽에서 나오는 서랍. foot은 맨 아래 줄이다 */
export function Drawer({ title, foot, onClose, children }: { title: string; foot: ReactNode; onClose: () => void; children: ReactNode }) {
  const ref = useRef<HTMLDialogElement>(null), close = () => ref.current?.close();
  useEffect(() => { if (!ref.current?.open) ref.current?.showModal(); }, []);
  return (
    <dialog ref={ref} className={s.drawer} aria-label={`${title} 채팅방 서랍`} onClose={onClose} onClick={(e) => { if (e.target === ref.current) close(); }}>
      <header><h2>{title}</h2><button type="button" className={c.iconButton} aria-label="서랍 닫기" onClick={close}><Icon name="no" size={20} /></button></header>
      <div>{children}</div>
      <footer>{foot}</footer>
    </dialog>
  );
}
