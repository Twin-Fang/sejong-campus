"use client";

import Link from "next/link";
import { useRef, type RefObject } from "react";
import { Icon } from "@/components/Icon";
import s from "./menu.module.css";

export type MenuGroup = { name: string; items: { key: string; href: string; title: string }[] };

function Groups({ groups, current, onPick }: { groups: MenuGroup[]; current: string; onPick?: () => void }) {
  return groups.map(({ name, items }) => (
    <div key={name}>
      <h2>{name}</h2>
      <ul>
        {items.map(({ key, href, title }) => {
          const here = key === current ? "page" as const : undefined;
          return (
            <li key={key}>
              {/* next/link는 #만 바뀌면 hashchange를 내지 않아 a를 쓴다 */}
              {href.startsWith("#") ? <a href={href} aria-current={here} onClick={onPick}>{title}</a> : <Link href={href} aria-current={here} onClick={onPick}>{title}</Link>}
            </li>
          );
        })}
      </ul>
    </div>
  ));
}

/** 넓은 화면의 왼쪽 메뉴. 좁은 화면에서는 숨고 MenuSheet가 대신한다. */
export function SideMenu({ groups, current }: { groups: MenuGroup[]; current: string }) {
  return <nav className={s.side} aria-label="내 정보 메뉴"><Groups groups={groups} current={current} /></nav>;
}

/** 좁은 화면에서 지금 화면의 이름을 누르면 아래에서 올라오는 메뉴. titleRef를 주면 화면의 제목(h1)을 겸하고, 넓은 화면에서는 제목만 보인다. */
export function MenuSheet({ groups, current, title, titleRef }: { groups: MenuGroup[]; current: string; title: string; titleRef?: RefObject<HTMLHeadingElement | null> }) {
  const sheet = useRef<HTMLDialogElement>(null);
  const close = () => sheet.current?.close();
  const opener = <button type="button" className={s.opener} aria-haspopup="dialog" onClick={() => sheet.current?.showModal()}>{title}<Icon name="down" size={24} /></button>;
  return (
    <>
      {titleRef ? <h1 ref={titleRef} tabIndex={-1}><span className={s.wide}>{title}</span>{opener}</h1> : <p className={s.small}>{opener}</p>}
      <dialog ref={sheet} className={s.sheet} aria-label="내 정보 메뉴" onClick={(e) => { if (e.target === sheet.current) close(); }}>
        <nav><Groups groups={groups} current={current} onPick={close} /></nav>
      </dialog>
    </>
  );
}
