"use client";

import { Badge, NavLink } from "@mantine/core";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useSyncExternalStore } from "react";
import { Icon, type IconName } from "@/components/Icon";
import { getAdminPending, type AdminPending } from "@/lib/api";
import s from "./admin.module.css";

// 처리할 일의 건수는 메뉴, 대시보드, 각 화면이 같이 쓴다
let pending: AdminPending | null = null, lastRequest = 0;
const listeners = new Set<() => void>();
const subscribe = (l: () => void) => { listeners.add(l); return () => void listeners.delete(l); };
export const usePending = () => useSyncExternalStore(subscribe, () => pending, () => null);
/** 건수를 못 받아도 화면은 쓸 수 있어야 한다. 로그인 만료와 오류는 각 화면이 알린다 */
export function refreshPending() {
  const turn = ++lastRequest;
  getAdminPending().then((next) => {
    if (turn !== lastRequest) return; // 처리하기 전에 물은 건수가 늦게 와서 덮지 않게 한다
    pending = next;
    listeners.forEach((l) => l());
  }, () => {});
}

type MenuItem = { href: string; label: string; icon: IconName; /** 메뉴에 보일 건수. 여럿이면 더한다 */ pending?: (keyof AdminPending)[] };
export const MENU: { group: string; items: MenuItem[] }[] = [
  { group: "개요", items: [{ href: "/admin", label: "대시보드", icon: "grid" }, { href: "/admin/usage", label: "이용 현황", icon: "bars" }] },
  { group: "처리할 일", items: [
    { href: "/admin/inquiries", label: "문의", icon: "chat", pending: ["inquiries"] },
    { href: "/admin/support", label: "학생 메시지", icon: "talk", pending: ["supportReplies"] },
    { href: "/admin/reports", label: "신고", icon: "flag", pending: ["communityReports", "chatReports", "feedReports", "answerReports", "studentNewsReports"] },
    { href: "/admin/course-reviews", label: "강의평 신고", icon: "flag", pending: ["courseReviewReports"] },
    { href: "/admin/exams", label: "족보 신고와 환불", icon: "flag", pending: ["examReports", "examRefunds"] },
    { href: "/admin/profiles", label: "프로필 신고", icon: "person", pending: ["profileReports"] },
    { href: "/admin/notices", label: "의심 공지", icon: "alert", pending: ["noticeReviews"] },
    { href: "/admin/student-news", label: "학생 소식", icon: "tack", pending: ["studentNewsApplications"] },
  ] },
  { group: "회원", items: [
    { href: "/admin/members", label: "회원", icon: "person" },
    { href: "/admin/activity", label: "활동", icon: "chat" },
    { href: "/admin/actions", label: "관리 기록", icon: "list" },
    { href: "/admin/login-unlock", label: "로그인 제한 풀기", icon: "clock" },
  ] },
  { group: "서비스", items: [
    { href: "/admin/community", label: "커뮤니티 게시판", icon: "list" },
    { href: "/admin/accounts", label: "공식 계정", icon: "check", pending: ["officialReports"] },
    { href: "/admin/gather", label: "같이 하기", icon: "people", pending: ["gatherReports"] },
    { href: "/admin/shops", label: "학교 주변", icon: "pin", pending: ["shopReports"] },
    { href: "/admin/games", label: "미니게임", icon: "wheel", pending: ["gameReports"] },
    { href: "/admin/quizzes", label: "퀴즈", icon: "todo", pending: ["quizReports"] },
    { href: "/admin/study-timer", label: "공부 타이머", icon: "clock" },
    { href: "/admin/ai-connections", label: "AI 연결", icon: "link" },
    { href: "/admin/market", label: "장터", icon: "tag" },
    { href: "/admin/chats", label: "채팅", icon: "chat" },
    { href: "/admin/emoticons", label: "이모티콘", icon: "smile", pending: ["emoticonApplications"] },
    { href: "/admin/clubs", label: "동아리", icon: "flag", pending: ["clubApplications"] },
    { href: "/admin/club-leaders", label: "동아리 회장단", icon: "people", pending: ["clubLeaderMessages"] },
    { href: "/admin/services", label: "세종 앱 모음", icon: "grid", pending: ["showcaseApplications"] },
    { href: "/admin/events", label: "행사 신청", icon: "ticket" },
    { href: "/admin/campus", label: "지도 행사", icon: "map", pending: ["eventsWithoutBuilding"] },
    { href: "/admin/curriculum", label: "수강편람", icon: "list" },
    { href: "/admin/course-aliases", label: "과목 별칭", icon: "tag" },
  ] },
  { group: "운영", items: [
    { href: "/admin/messages", label: "서비스 공지", icon: "bell" },
    { href: "/admin/popup-notices", label: "팝업 공지", icon: "flag" },
    { href: "/admin/promotions", label: "이벤트", icon: "gift" },
    { href: "/admin/banners", label: "배너", icon: "photo" },
    { href: "/admin/alerts", label: "관리자 알림", icon: "alert" },
    { href: "/admin/app-admins", label: "앱 관리자", icon: "person" },
    { href: "/admin/answer-feedback", label: "답변 평가", icon: "bars" },
    { href: "/admin/credits", label: "크레딧", icon: "coin" },
    { href: "/admin/invites", label: "친구 초대", icon: "people" },
    { href: "/admin/payments", label: "결제", icon: "list" },
    { href: "/admin/logs", label: "로그", icon: "list" },
    { href: "/admin/settings", label: "설정", icon: "sliders" },
  ] },
];

// 회원 상세처럼 메뉴 아래에 딸린 화면도 그 메뉴로 본다
export const isCurrent = (href: string, path: string) => path === href || (href !== "/admin" && path.startsWith(`${href}/`));

export function AdminNav({ onMove }: { onMove: () => void }) {
  const path = usePathname(), counts = usePending();
  useEffect(refreshPending, [path]);
  const countOf = (item: MenuItem) => item.pending?.reduce((sum, key) => sum + (counts?.[key] ?? 0), 0);
  return (
    <nav aria-label="관리자 메뉴">
      {MENU.map(({ group, items }) => (
        <div key={group} className={s.navGroup}>
          <p>{group}</p>
          {items.map((m) => (
            <NavLink key={m.href} component={Link} href={m.href} label={m.label} active={isCurrent(m.href, path)} onClick={onMove}
              aria-current={isCurrent(m.href, path) ? "page" : undefined} leftSection={<Icon name={m.icon} size={20} />}
              rightSection={countOf(m) ? <Badge size="md">{countOf(m)}</Badge> : null} />
          ))}
        </div>
      ))}
    </nav>
  );
}
