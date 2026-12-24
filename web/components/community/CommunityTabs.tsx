import Link from "next/link";
import s from "./CommunityTabs.module.css";

const TABS = [{ href: "/community", label: "게시판" }, { href: "/clubs", label: "동아리" }];

/** 휴대폰의 커뮤니티 위쪽 탭. 앱처럼 게시판과 동아리를 바꿔 본다. 넓은 화면은 머리줄과 전체 메뉴로 간다. */
export function CommunityTabs({ current }: { current: "/community" | "/clubs" }) {
  return (
    <nav className={s.tabs} aria-label="커뮤니티">
      {TABS.map((t) => <Link key={t.href} href={t.href} aria-current={t.href === current ? "page" : undefined}>{t.label}</Link>)}
    </nav>
  );
}
