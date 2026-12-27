"use client";

import Link from "next/link";
import { useEffect, useRef, useState, type CSSProperties } from "react";
import { Icon } from "@/components/Icon";
import { TYPES } from "@/lib/market";
import n from "./item.module.css";

/** 글쓰기 단추와 종류를 고르는 메뉴. 휴대폰에서는 화면에 떠 있고, 내리면 동그랗게 줄었다가 맨 위에서 다시 펴진다. */
export function WriteMenu() {
  const button = useRef<HTMLButtonElement>(null), menu = useRef<HTMLDialogElement>(null);
  const [small, setSmall] = useState(false), [place, setPlace] = useState<CSSProperties>();
  useEffect(() => {
    const look = () => setSmall(window.scrollY > 4);
    look();
    window.addEventListener("scroll", look, { passive: true });
    return () => window.removeEventListener("scroll", look);
  }, []);
  function open() {
    // 넓은 화면에서는 단추 바로 아래에 펼친다
    const { bottom, right } = button.current!.getBoundingClientRect();
    setPlace({ "--top": `${bottom + 8}px`, "--right": `${document.documentElement.clientWidth - right}px` } as CSSProperties);
    menu.current?.showModal();
  }
  return (
    <>
      <button ref={button} type="button" className={n.write} data-small={small ? "" : undefined} aria-label="글쓰기" aria-haspopup="dialog" onClick={open}><Icon name="plus" size={20} /><span>글쓰기</span></button>
      <dialog ref={menu} className={n.menu} style={place} aria-label="어떤 글을 쓸까요?" onClick={(e) => { if (e.target === menu.current) menu.current.close(); }}>
        <ul>{TYPES.map((it) => <li key={it.value}><Link href={`/market/write?type=${it.value}`}><Icon name={it.icon} size={20} />{it.label}</Link></li>)}</ul>
        <button type="button" aria-label="닫기" onClick={() => menu.current?.close()}><Icon name="plus" size={26} /></button>
      </dialog>
    </>
  );
}
