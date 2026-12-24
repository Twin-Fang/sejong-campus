"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { Icon, playHit, type IconName } from "./Icon";
import { drawn, revealFrom } from "@/lib/reveal";
import s from "./Nav.module.css";

/** 넓은 화면의 위쪽 메뉴와 바닥 메뉴 */
export const PLACES: { href: string; label: string; icon: IconName }[] = [
  { href: "/search", label: "질문", icon: "search" },
  { href: "/map", label: "지도", icon: "map" },
  { href: "/community", label: "커뮤니티", icon: "chat" },
  { href: "/knowledge", label: "내 브레인", icon: "knowledge" },
  { href: "/me", label: "내 정보", icon: "person" },
];

/** 아래 탭. 앱의 하단 탭과 순서와 이름이 같고, 이름이 없는 것은 가운데 큰 돋보기다. 커뮤니티는 홈에서, 저장한 공지는 내 정보에서 들어간다 */
const TABS: { href: string; label?: string; icon: IconName }[] = [
  { href: "/", label: "홈", icon: "home" },
  { href: "/map", label: "지도", icon: "map" },
  { href: "/search", icon: "search" },
  { href: "/knowledge", label: "내 브레인", icon: "knowledge" },
  { href: "/me", label: "내 정보", icon: "person" },
];

/** 그 화면 안의 자세한 화면도 같은 자리로 본다 */
export const isPlace = (path: string, href: string) => path === href || path.startsWith(`${href}/`);
// 글을 읽고 쓰는 화면은 댓글 칸과 올리기 버튼이 아래에 붙는다
const WRITING = /^\/(community|market|graduate\/recruits)\/(?!notifications$)./;

/** 휴대폰(760px 이하)의 아래 탭. */
export function TabBar() {
  const current = usePathname(), router = useRouter();
  if (WRITING.test(current)) return null;
  return (
    <nav className={s.tabs} aria-label="주요 화면">
      {TABS.map((t) => (
        <Link key={t.href} href={t.href} className={t.label ? "hit" : `hit ${s.ask}`} aria-label={t.label ? undefined : "물어보기"} aria-current={isPlace(current, t.href) ? "page" : undefined}
          onClick={(e) => {
            playHit(e.currentTarget);
            if (t.label || isPlace(current, t.href)) return;
            // 돋보기에서 질문 화면이 원으로 퍼진다
            e.preventDefault();
            revealFrom(e.currentTarget, () => { router.push(t.href); return drawn(t.href); });
          }}>
          <Icon name={t.icon} size={t.label ? 24 : 28} />{t.label}
        </Link>
      ))}
    </nav>
  );
}

export const pageClass = s.page;
