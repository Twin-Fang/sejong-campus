"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useRef, useState, useSyncExternalStore } from "react";
import { currentFeature, FEATURE_GROUPS } from "./features";
import { Icon } from "./Icon";
import s from "./AllMenu.module.css";

// 새 기능 안내. 없으면 말풍선과 표시, "closed"면 표시만, "seen"이면 아무것도 없다
const KEY = "new-menu", CHANGED = "new-menu-change";
const subscribe = (on: () => void) => {
  addEventListener(CHANGED, on);
  addEventListener("storage", on);
  return () => { removeEventListener(CHANGED, on); removeEventListener("storage", on); };
};
const mark = (value: "closed" | "seen") => { localStorage.setItem(KEY, value); dispatchEvent(new Event(CHANGED)); };

/** 전체 메뉴: 머리줄 끝의 버튼과 모든 기능의 목록. 넓은 화면은 머리줄 아래로 펼치고 휴대폰은 화면 전체를 덮는다. Esc, 초점 가두기, 초점 돌려주기는 dialog가 한다. */
export function AllMenu() {
  const path = usePathname(), current = currentFeature(path);
  const ref = useRef<HTMLDialogElement>(null);
  const [open, setOpen] = useState(false);
  const close = () => ref.current?.close();
  const show = () => { ref.current?.showModal(); setOpen(true); };
  // 서버에서 그릴 때는 저장값을 몰라 안내를 빼고 그린다
  const news = useSyncExternalStore(subscribe, () => localStorage.getItem(KEY), () => "seen");
  // 뒤로 가기로 화면이 바뀌어도 닫는다
  useEffect(close, [path]);
  return (
    <>
      <button type="button" className={s.open} aria-label="전체 메뉴" aria-haspopup="dialog" aria-expanded={open} onClick={show}>
        <Icon name="list" /><span>전체 메뉴</span>
      </button>
      {path === "/" && news === null && !open ? (
        <div className={s.tip}>
          <button type="button" onClick={show}>새 기능이 나왔어요</button>
          <button type="button" aria-label="새 기능 안내 닫기" onClick={() => mark("closed")}><Icon name="no" size={16} /></button>
        </div>
      ) : null}
      {/* 메뉴 밖이나 링크를 누르면 닫는다 */}
      <dialog ref={ref} className={s.menu} aria-label="전체 메뉴" onClose={() => { setOpen(false); mark("seen"); }} onClick={(e) => { if (e.target === ref.current || (e.target as Element).closest("a")) close(); }}>
        <div className={s.head}><h2>전체 메뉴</h2><button type="button" aria-label="닫기" onClick={close}><Icon name="no" /></button></div>
        <nav className={s.groups} aria-label="모든 기능">
          {FEATURE_GROUPS.map((g) => (
            <section key={g.title}>
              <h3>{g.title}</h3>
              <ul>
                {g.items.map((f) => (
                  <li key={f.href}><Link href={f.href} className="hit" aria-current={f.href === current ? "page" : undefined}><Icon name={f.icon} />{f.isNew && news !== "seen" ? <span className={s.fresh}>{f.label}<em className={s.badge}>새로 나왔어요</em></span> : f.label}</Link></li>
                ))}
              </ul>
            </section>
          ))}
        </nav>
      </dialog>
    </>
  );
}
