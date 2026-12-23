"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useSyncExternalStore } from "react";
import { getNoticeReviews } from "@/lib/api";
import s from "./admin.module.css";

// 미처리 건수는 메뉴와 의심 공지 화면이 같이 쓴다
let openCount: number | null = null;
const listeners = new Set<() => void>();
export function setOpenCount(n: number) {
  openCount = n;
  listeners.forEach((l) => l());
}
const subscribe = (l: () => void) => { listeners.add(l); return () => void listeners.delete(l); };
export const useOpenCount = () => useSyncExternalStore(subscribe, () => openCount, () => null);

const MENU = [{ href: "/admin/notices", label: "의심 공지" }, { href: "/admin/campus", label: "지도 행사" }, { href: "/admin/settings", label: "설정" }];

export function AdminNav() {
  const path = usePathname();
  const count = useOpenCount();
  useEffect(() => {
    // 건수를 못 받아도 메뉴는 쓸 수 있어야 한다. 로그인 만료와 오류는 각 화면이 알린다
    getNoticeReviews("OPEN", 1).then((r) => setOpenCount(r.page.totalElements), () => {});
  }, [path]);
  return (
    <nav className={s.nav} aria-label="관리자 메뉴">
      {MENU.map((m) => (
        <Link key={m.href} href={m.href} aria-current={path === m.href ? "page" : undefined}>
          {m.label}
          {m.href === "/admin/notices" && count ? <span className={s.navCount}>{count}</span> : null}
        </Link>
      ))}
    </nav>
  );
}
