"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { currentFeature, FEATURE_GROUPS } from "./features";
import { Icon } from "./Icon";
import s from "./AllMenu.module.css";

/** 전체 메뉴: 머리줄 끝의 버튼과 모든 기능의 목록. 넓은 화면은 머리줄 아래로 펼치고 휴대폰은 화면 전체를 덮는다. Esc, 초점 가두기, 초점 돌려주기는 dialog가 한다. */
export function AllMenu() {
  const path = usePathname(), current = currentFeature(path);
  const ref = useRef<HTMLDialogElement>(null);
  const [open, setOpen] = useState(false);
  const close = () => ref.current?.close();
  // 뒤로 가기로 화면이 바뀌어도 닫는다
  useEffect(close, [path]);
  return (
    <>
      <button type="button" className={s.open} aria-label="전체 메뉴" aria-haspopup="dialog" aria-expanded={open} onClick={() => { ref.current?.showModal(); setOpen(true); }}>
        <Icon name="list" /><span>전체 메뉴</span>
      </button>
      {/* 메뉴 밖이나 링크를 누르면 닫는다 */}
      <dialog ref={ref} className={s.menu} aria-label="전체 메뉴" onClose={() => setOpen(false)} onClick={(e) => { if (e.target === ref.current || (e.target as Element).closest("a")) close(); }}>
        <div className={s.head}><h2>전체 메뉴</h2><button type="button" aria-label="닫기" onClick={close}><Icon name="no" /></button></div>
        <nav className={s.groups} aria-label="모든 기능">
          {FEATURE_GROUPS.map((g) => (
            <section key={g.title}>
              <h3>{g.title}</h3>
              <ul>
                {g.items.map((f) => (
                  <li key={f.href}><Link href={f.href} className="hit" aria-current={f.href === current ? "page" : undefined}><Icon name={f.icon} />{f.label}</Link></li>
                ))}
              </ul>
            </section>
          ))}
        </nav>
      </dialog>
    </>
  );
}
