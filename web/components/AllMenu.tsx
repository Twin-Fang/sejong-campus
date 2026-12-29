"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useRef, useState, useSyncExternalStore } from "react";
import { setDraftQuestion } from "@/lib/ask";
import { searchMatcher } from "@/lib/searchText";
import { currentFeature, FEATURE_GROUPS } from "./features";
import { Icon } from "./Icon";
import { MenuIcon } from "./MenuIcon";
import s from "./AllMenu.module.css";
import ui from "./ui.module.css";

// 새 기능 안내. 새 기능을 올리면 KEY의 숫자를 올려 다시 보이게 한다. 없으면 말풍선과 표시, "closed"면 표시만, "seen"이면 아무것도 없다
const KEY = "new-menu-4", CHANGED = "new-menu-change";
const subscribe = (on: () => void) => {
  addEventListener(CHANGED, on);
  addEventListener("storage", on);
  return () => { removeEventListener(CHANGED, on); removeEventListener("storage", on); };
};
const mark = (value: "closed" | "seen") => { localStorage.setItem(KEY, value); dispatchEvent(new Event(CHANGED)); };

/** 전체 메뉴: 머리줄 끝의 버튼과 모든 기능의 목록. 위의 칸에 적으면 이름, 설명, 찾는 말로 거른다. 넓은 화면은 머리줄 아래로 펼치고 휴대폰은 화면 전체를 덮는다. Esc, 초점 가두기, 초점 돌려주기는 dialog가 한다. */
export function AllMenu() {
  const path = usePathname(), current = currentFeature(path);
  const ref = useRef<HTMLDialogElement>(null);
  const [open, setOpen] = useState(false), [query, setQuery] = useState("");
  const matches = searchMatcher(query);
  const groups = FEATURE_GROUPS.map((g) => ({ ...g, items: g.items.filter((f) => matches(f.label, f.about, f.keywords)) })).filter((g) => g.items.length);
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
      <dialog ref={ref} className={s.menu} aria-label="전체 메뉴" onClose={() => { setOpen(false); setQuery(""); mark("seen"); }} onClick={(e) => { if (e.target === ref.current || (e.target as Element).closest("a")) close(); }}>
        <div className={s.head}><h2>전체 메뉴</h2><button type="button" aria-label="닫기" onClick={close}><Icon name="no" /></button></div>
        <div className={s.search} role="search"><Icon name="search" size={22} /><input type="search" aria-label="기능 찾기" placeholder="하고 싶은 일을 적어 보세요" value={query} onChange={(e) => setQuery(e.target.value)} /></div>
        {groups.length ? null : (
          <div className={s.none} role="status">
            <h3>맞는 기능을 찾지 못했어요</h3>
            <p>다른 낱말로 찾거나 질문해 보세요. 기능 안내만 받으면 크레딧을 돌려드려요.</p>
            <Link href="/search" className={ui.btn} onClick={() => setDraftQuestion(query.trim())}>적은 말로 질문하기</Link>
          </div>
        )}
        <nav className={s.groups} aria-label="모든 기능">
          {groups.map((g) => (
            <section key={g.title}>
              <h3>{g.title}</h3>
              <ul>
                {g.items.map((f) => (
                  <li key={f.href}><Link href={f.href} className="hit" aria-current={f.href === current ? "page" : undefined}><MenuIcon name={f.icon} /><span><span className={s.name}>{f.label}{f.isNew && news !== "seen" ? <em className={s.badge}>새로 나왔어요</em> : null}</span><small>{f.about}</small></span></Link></li>
                ))}
              </ul>
            </section>
          ))}
        </nav>
      </dialog>
    </>
  );
}
