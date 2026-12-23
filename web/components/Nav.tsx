"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { Icon, playHit, type IconName } from "./Icon";
import s from "./Nav.module.css";

export const PLACES: { href: string; label: string; icon: IconName }[] = [
  { href: "/search", label: "질문", icon: "search" },
  { href: "/map", label: "관심 지도", icon: "map" },
  { href: "/community", label: "커뮤니티", icon: "chat" },
  { href: "/knowledge", label: "내 지식", icon: "knowledge" },
  { href: "/me", label: "내 정보", icon: "person" },
];

/** 그 화면 안의 자세한 화면도 같은 자리로 본다 */
export const isPlace = (path: string, href: string) => path === href || path.startsWith(`${href}/`);
// 글을 읽고 쓰는 화면은 댓글 칸과 올리기 버튼이 아래에 붙는다
const WRITING = /^\/(community|market)\/(?!notifications$)./;

/** 휴대폰(760px 이하)의 아래 탭. */
export function TabBar() {
  const current = usePathname();
  if (WRITING.test(current)) return null;
  return (
    <nav className={s.tabs} aria-label="주요 화면">
      {PLACES.map((p) => (
        <Link key={p.href} href={p.href} className="hit" aria-current={isPlace(current, p.href) ? "page" : undefined} onClick={(e) => playHit(e.currentTarget)}>
          <Icon name={p.icon} />{p.label}
        </Link>
      ))}
    </nav>
  );
}

export const pageClass = s.page;
