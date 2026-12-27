"use client";

import Link from "next/link";
import { SHORTCUTS, WIDE_SHORTCUTS, type Feature } from "@/components/features";
import { playHit } from "@/components/Icon";
import { MenuIcon } from "@/components/MenuIcon";
import s from "@/app/(app)/home.module.css";

const List = ({ items, className }: { items: Feature[]; className: string }) => (
  <ul className={className}>
    {items.map((f) => (
      <li key={f.href}><Link href={f.href} className="hit" onClick={(e) => playHit(e.currentTarget)}><MenuIcon name={f.icon} />{f.label}</Link></li>
    ))}
  </ul>
);

/** 바로가기: 메뉴에 없는 기능을 아이콘과 이름으로 보인다. 휴대폰은 아래 메뉴에 든 기능을 뺀다. */
export function Shortcuts() {
  return (
    <section className={s.quick} aria-label="바로가기">
      <List items={WIDE_SHORTCUTS} className={s.wide} />
      <List items={SHORTCUTS} className={s.narrow} />
    </section>
  );
}
