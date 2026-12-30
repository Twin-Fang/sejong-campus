"use client";

import { Badge, NavLink } from "@mantine/core";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { use, useEffect, useSyncExternalStore } from "react";
import { Icon, type IconName } from "@/components/Icon";
import type { AdminPermission } from "@/lib/adminPermissions";
import { getAdminPending, type AdminMe, type AdminPending } from "@/lib/api";
import s from "./admin.module.css";
import { AdminMeContext } from "./adminMe";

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

type MenuItem = {
  href: string; label: string; icon: IconName;
  /** 하나라도 켜져 있으면 보인다. 없으면 모두에게, OWNER면 최고 관리자에게만 보인다 */
  needs?: AdminPermission[] | "OWNER";
  /** 메뉴 아래에 딸린 화면을 여는 권한. 없으면 needs와 같다 */
  detail?: AdminPermission[];
  /** 메뉴에 보일 건수. 여럿이면 더한다 */ pending?: (keyof AdminPending)[];
};
export const MENU: { group: string; items: MenuItem[] }[] = [
  { group: "개요", items: [{ href: "/admin", label: "대시보드", icon: "grid" }, { href: "/admin/usage", needs: ["USAGE"], label: "이용 현황", icon: "bars" }] },
  { group: "처리할 일", items: [
    { href: "/admin/inquiries", needs: ["INQUIRY"], label: "문의", icon: "chat", pending: ["inquiries"] },
    { href: "/admin/support", needs: ["SUPPORT"], label: "학생 메시지", icon: "talk", pending: ["supportReplies"] },
    { href: "/admin/reports", needs: ["COMMUNITY_REPORT", "CHAT_REPORT", "FEED_REPORT", "ANSWER_REPORT", "STUDENT_NEWS_REPORT"], label: "신고", icon: "flag", pending: ["communityReports", "chatReports", "feedReports", "answerReports", "studentNewsReports"] },
    { href: "/admin/course-reviews", needs: ["COURSE_REVIEW"], label: "강의평 신고", icon: "flag", pending: ["courseReviewReports"] },
    { href: "/admin/exams", needs: ["EXAM_REPORT", "EXAM_REFUND"], label: "족보 신고와 환불", icon: "flag", pending: ["examReports", "examRefunds"] },
    { href: "/admin/profiles", needs: ["PROFILE_REPORT"], label: "프로필 신고", icon: "person", pending: ["profileReports"] },
    { href: "/admin/notices", needs: ["NOTICE_REVIEW"], label: "의심 공지", icon: "alert", pending: ["noticeReviews"] },
    { href: "/admin/student-news", needs: ["STUDENT_NEWS"], detail: ["STUDENT_NEWS", "STUDENT_NEWS_REPORT"], label: "학생 소식", icon: "tack", pending: ["studentNewsApplications"] },
  ] },
  { group: "회원", items: [
    { href: "/admin/members", needs: ["MEMBER_VIEW"], label: "회원", icon: "person" },
    { href: "/admin/activity", needs: ["MEMBER_ACTIVITY", "QUESTION_VIEW"], label: "활동", icon: "chat" },
    { href: "/admin/actions", needs: ["ACTION_LOG"], label: "관리 기록", icon: "list" },
    { href: "/admin/login-unlock", needs: ["LOGIN_UNLOCK"], label: "로그인 제한 풀기", icon: "clock" },
  ] },
  { group: "서비스", items: [
    { href: "/admin/community", needs: ["BOARD"], label: "커뮤니티 게시판", icon: "list" },
    { href: "/admin/accounts", needs: ["OFFICIAL"], label: "공식 계정", icon: "check", pending: ["officialReports"] },
    { href: "/admin/gather", needs: ["GATHER"], label: "같이 하기", icon: "people", pending: ["gatherReports"] },
    { href: "/admin/shops", needs: ["SHOP"], label: "학교 주변", icon: "pin", pending: ["shopReports"] },
    { href: "/admin/games", needs: ["GAME"], label: "미니게임", icon: "wheel", pending: ["gameReports"] },
    { href: "/admin/quizzes", needs: ["QUIZ"], label: "퀴즈", icon: "todo", pending: ["quizReports"] },
    { href: "/admin/study-timer", needs: ["STUDY"], label: "공부 타이머", icon: "clock" },
    { href: "/admin/ai-connections", needs: ["MCP"], label: "AI 연결", icon: "link" },
    { href: "/admin/market", needs: ["MARKET"], label: "장터", icon: "tag" },
    { href: "/admin/chats", needs: ["CHAT_VIEW"], label: "채팅", icon: "chat" },
    { href: "/admin/emoticons", needs: ["EMOTICON"], label: "이모티콘", icon: "smile", pending: ["emoticonApplications"] },
    { href: "/admin/clubs", needs: ["CLUB", "CLUB_RUN"], detail: ["CLUB_RUN"], label: "동아리", icon: "flag", pending: ["clubApplications"] },
    { href: "/admin/club-leaders", needs: ["CLUB_LEADER"], label: "동아리 회장단", icon: "people", pending: ["clubLeaderMessages"] },
    { href: "/admin/services", needs: ["SHOWCASE"], label: "세종 앱 모음", icon: "grid", pending: ["showcaseApplications"] },
    { href: "/admin/events", needs: ["EVENT"], label: "행사 신청", icon: "ticket" },
    { href: "/admin/campus", needs: ["CAMPUS"], label: "지도 행사", icon: "map", pending: ["eventsWithoutBuilding"] },
    { href: "/admin/curriculum", needs: ["CURRICULUM"], label: "수강편람", icon: "list" },
    { href: "/admin/course-aliases", needs: ["COURSE_ALIAS"], label: "과목 별칭", icon: "tag" },
  ] },
  { group: "운영", items: [
    { href: "/admin/messages", needs: ["SERVICE_MESSAGE"], label: "서비스 공지", icon: "bell" },
    { href: "/admin/popup-notices", needs: ["POPUP_NOTICE"], label: "팝업 공지", icon: "flag" },
    { href: "/admin/promotions", needs: ["PROMOTION", "MISSION"], label: "이벤트", icon: "gift" },
    { href: "/admin/banners", needs: ["BANNER"], label: "배너", icon: "photo" },
    { href: "/admin/alerts", needs: ["ALERT_CONTACT"], label: "관리자 알림", icon: "alert" },
    { href: "/admin/app-admins", needs: "OWNER", label: "관리자와 권한", icon: "person" },
    { href: "/admin/answer-feedback", needs: ["ANSWER_FEEDBACK"], label: "답변 평가", icon: "bars" },
    { href: "/admin/credits", needs: ["CREDIT_VIEW"], label: "크레딧", icon: "coin" },
    { href: "/admin/invites", needs: ["INVITE"], label: "친구 초대", icon: "people" },
    { href: "/admin/payments", needs: ["PAYMENT_VIEW"], label: "결제", icon: "list" },
    { href: "/admin/logs", needs: ["LOG"], label: "로그", icon: "list" },
    { href: "/admin/settings", needs: ["APP_MAINTENANCE", "APP_VERSION", "DAILY_ANSWERS"], label: "설정", icon: "sliders" },
  ] },
];

// 회원 상세처럼 메뉴 아래에 딸린 화면도 그 메뉴로 본다
export const isCurrent = (href: string, path: string) => path === href || (href !== "/admin" && path.startsWith(`${href}/`));

const allows = (me: AdminMe | null, needs: MenuItem["needs"]) => !!me && (!needs || (needs === "OWNER" ? me.owner : needs.some((key) => me.permissions.includes(key))));
/** 볼 수 있는 화면인지. 메뉴에 없는 주소는 Next가 없는 화면으로 답한다 */
export function canOpen(me: AdminMe | null, path: string) {
  const item = MENU.flatMap((g) => g.items).find((m) => isCurrent(m.href, path));
  return !item || allows(me, path === item.href ? item.needs : item.detail ?? item.needs);
}

export function AdminNav({ onMove }: { onMove: () => void }) {
  const path = usePathname(), counts = usePending(), me = use(AdminMeContext);
  // 볼 수 있는 메뉴가 없는 묶음은 이름도 보이지 않는다
  const menu = MENU.map(({ group, items }) => ({ group, items: items.filter((m) => allows(me, m.needs)) })).filter((g) => g.items.length);
  useEffect(refreshPending, [path]);
  const countOf = (item: MenuItem) => item.pending?.reduce((sum, key) => sum + (counts?.[key] ?? 0), 0);
  return (
    <nav aria-label="관리자 메뉴">
      {menu.map(({ group, items }) => (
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
