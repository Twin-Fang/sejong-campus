import Link from "next/link";
import s from "./CommunityTabs.module.css";

const TABS = [{ href: "/community/boards", label: "게시판" }, { href: "/market", label: "책 장터" }];

/** 휴대폰의 책 장터 위쪽 탭. 앱처럼 게시판과 책 장터를 바꿔 본다. 넓은 화면은 머리줄과 전체 메뉴로 간다. */
export function CommunityTabs({ current }: { current: "/market" }) {
  return (
    <nav className={s.tabs} aria-label="커뮤니티">
      {TABS.map((t) => <Link key={t.href} href={t.href} aria-current={t.href === current ? "page" : undefined}>{t.label}</Link>)}
    </nav>
  );
}
