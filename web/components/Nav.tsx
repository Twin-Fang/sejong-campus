"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { Icon, playHit, type IconName } from "./Icon";
import s from "./Nav.module.css";

export const PLACES: { href: string; label: string; icon: IconName }[] = [
  { href: "/", label: "질문", icon: "search" },
  { href: "/map", label: "관심 지도", icon: "map" },
  { href: "/knowledge", label: "내 지식", icon: "knowledge" },
  { href: "/saved", label: "저장", icon: "bookmark" },
  { href: "/me", label: "내 정보", icon: "person" },
];

// 답을 보는 화면(/search)에서도 "질문"이 지금 화면이다
export function useCurrent() {
  const path = usePathname();
  return path.startsWith("/search") ? "/" : path;
}

/** 휴대폰(760px 이하)의 아래 탭. */
export function TabBar() {
  const current = useCurrent();
  return (
    <nav className={s.tabs} aria-label="주요 화면">
      {PLACES.map((p) => (
        <Link key={p.href} href={p.href} className="hit" aria-current={current === p.href ? "page" : undefined} onClick={(e) => playHit(e.currentTarget)}>
          <Icon name={p.icon} />{p.label}
        </Link>
      ))}
    </nav>
  );
}

export const pageClass = s.page;
