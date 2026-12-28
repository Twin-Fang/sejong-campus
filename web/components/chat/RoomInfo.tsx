"use client";

import { useEffect, useRef, type ReactNode } from "react";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import s from "./chat.module.css";

/** 휴대폰 폭의 방 정보. 화면을 다 덮는다. tool은 오른쪽 위의 버튼이고, 안에는 카드를 넣는다 */
export function RoomInfo({ face, title, about, tool, onClose, children }: { face: ReactNode; title: string; about: string | null; tool: ReactNode; onClose: () => void; children: ReactNode }) {
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => { if (!ref.current?.open) ref.current?.showModal(); }, []);
  return (
    <dialog ref={ref} className={s.info} aria-label={`${title} 채팅방 정보`} onClose={onClose}>
      <header><button type="button" className={c.iconButton} aria-label="대화로 돌아가기" onClick={onClose}><Icon name="left" /></button>{tool}</header>
      <div className={s.about}>{face}<h2>{title}</h2>{about ? <p>{about}</p> : null}</div>
      {children}
    </dialog>
  );
}
