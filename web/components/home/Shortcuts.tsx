"use client";

import Link from "next/link";
import { useRef, useState } from "react";
import { flushSync } from "react-dom";
import { SHORTCUTS } from "@/components/features";
import { Icon, playHit } from "@/components/Icon";
import s from "@/app/(app)/home.module.css";

const FIRST = 6;
// 한 번 펼치면 새로 고칠 때까지 펼쳐 둔다. 다녀왔을 때 홈의 길이가 같아야 보던 자리로 돌아온다
let opened = false;

/** 바로가기: 머리줄에 없는 기능을 아이콘과 이름으로 보인다. 휴대폰은 6개만 먼저 보이고 "더 보기"로 편다. */
export function Shortcuts() {
  const [all, setAll] = useState(opened);
  const list = useRef<HTMLUListElement>(null);
  function more() {
    flushSync(() => setAll(true));
    opened = true;
    // 누른 버튼이 사라지므로 초점을 새로 나온 첫 바로가기로 옮긴다
    list.current?.children[FIRST].querySelector("a")?.focus({ preventScroll: true });
  }
  return (
    <section className={s.quick} aria-label="바로가기">
      <ul ref={list} data-all={all ? "" : undefined}>
        {SHORTCUTS.map((f) => (
          <li key={f.href}><Link href={f.href} className="hit" onClick={(e) => playHit(e.currentTarget)}><Icon name={f.icon} size={28} />{f.label}</Link></li>
        ))}
      </ul>
      {all ? null : <button type="button" onClick={more}>더 보기<Icon name="down" size={18} /></button>}
    </section>
  );
}
