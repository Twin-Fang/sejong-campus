"use client";

import { Badge, NavLink } from "@mantine/core";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useSyncExternalStore } from "react";
import { Icon, type IconName } from "@/components/Icon";
import { getAnswerReports, getChatReports, getCommunityReports, getNoticeReviews, getProfileReports } from "@/lib/api";
import s from "./admin.module.css";

const NOTICES = "/admin/notices";
export const REPORTS = "/admin/reports";
export const ANSWER_REPORTS = "/admin/reports#answers";
export const CHAT_REPORTS = "/admin/reports#chat";
export const PROFILES = "/admin/profiles";

// 미처리 건수는 메뉴와 그 메뉴의 화면이 같이 쓴다
const openCounts = new Map<string, number>();
const listeners = new Set<() => void>();
export function setOpenCount(n: number, href = NOTICES) {
  openCounts.set(href, n);
  listeners.forEach((l) => l());
}
const subscribe = (l: () => void) => { listeners.add(l); return () => void listeners.delete(l); };
export const useOpenCount = (href = NOTICES) => useSyncExternalStore(subscribe, () => openCounts.get(href) ?? null, () => null);

export const MENU: { group: string; items: { href: string; label: string; icon: IconName }[] }[] = [
  { group: "개요", items: [{ href: "/admin", label: "대시보드", icon: "grid" }] },
  { group: "회원", items: [{ href: "/admin/members", label: "회원", icon: "person" }, { href: "/admin/activity", label: "활동", icon: "chat" }, { href: "/admin/actions", label: "관리 기록", icon: "list" }] },
  { group: "콘텐츠", items: [{ href: NOTICES, label: "의심 공지", icon: "alert" }, { href: "/admin/campus", label: "지도 행사", icon: "map" }, { href: "/admin/course-reviews", label: "강의평 신고", icon: "flag" }, { href: "/admin/exams", label: "족보 신고", icon: "flag" }, { href: "/admin/services", label: "세종 앱 모음", icon: "grid" }, { href: "/admin/curriculum", label: "수강편람", icon: "list" }, { href: "/admin/clubs", label: "동아리", icon: "flag" }] },
  { group: "커뮤니티", items: [{ href: "/admin/community", label: "게시판", icon: "list" }, { href: "/admin/market", label: "장터", icon: "tag" }, { href: "/admin/chats", label: "채팅", icon: "chat" }, { href: REPORTS, label: "신고", icon: "flag" }, { href: PROFILES, label: "프로필 신고", icon: "person" }] },
  { group: "운영", items: [{ href: "/admin/messages", label: "서비스 공지", icon: "bell" }, { href: "/admin/answer-feedback", label: "답변 평가", icon: "bars" }, { href: "/admin/credits", label: "크레딧", icon: "coin" }, { href: "/admin/payments", label: "결제", icon: "list" }, { href: "/admin/missions", label: "미션 이벤트", icon: "star" }, { href: "/admin/login-unlock", label: "로그인 제한 풀기", icon: "clock" }, { href: "/admin/logs", label: "로그", icon: "list" }, { href: "/admin/settings", label: "설정", icon: "sliders" }] },
];

// 회원 상세처럼 메뉴 아래에 딸린 화면도 그 메뉴로 본다
export const isCurrent = (href: string, path: string) => path === href || (href !== "/admin" && path.startsWith(`${href}/`));

function CountBadge({ href }: { href: string }) {
  const own = useOpenCount(href), answers = useOpenCount(ANSWER_REPORTS), chats = useOpenCount(CHAT_REPORTS);
  const count = (own ?? 0) + (href === REPORTS ? (answers ?? 0) + (chats ?? 0) : 0);
  return count ? <Badge size="md">{count}</Badge> : null;
}

export function AdminNav({ onMove }: { onMove: () => void }) {
  const path = usePathname();
  useEffect(() => {
    // 건수를 못 받아도 메뉴는 쓸 수 있어야 한다. 로그인 만료와 오류는 각 화면이 알린다
    getNoticeReviews("OPEN", 1).then((r) => setOpenCount(r.page.totalElements), () => {});
    getCommunityReports(true, 1).then((r) => setOpenCount(r.page.totalElements, REPORTS), () => {});
    getChatReports(true, 1).then((r) => setOpenCount(r.page.totalElements, CHAT_REPORTS), () => {});
    getAnswerReports(true, 0, 1).then((r) => setOpenCount(r.page.totalElements, ANSWER_REPORTS), () => {});
    getProfileReports(true, 1).then((r) => setOpenCount(r.page.totalElements, PROFILES), () => {});
  }, [path]);
  return (
    <nav aria-label="관리자 메뉴">
      {MENU.map(({ group, items }) => (
        <div key={group} className={s.navGroup}>
          <p>{group}</p>
          {items.map((m) => (
            <NavLink key={m.href} component={Link} href={m.href} label={m.label} active={isCurrent(m.href, path)} onClick={onMove}
              aria-current={isCurrent(m.href, path) ? "page" : undefined} leftSection={<Icon name={m.icon} size={20} />}
              rightSection={<CountBadge href={m.href} />} />
          ))}
        </div>
      ))}
    </nav>
  );
}
