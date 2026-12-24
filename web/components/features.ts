import type { IconName } from "./Icon";
import { isPlace } from "./Nav";

export type Feature = { href: string; label: string; icon: IconName };

/** 서비스의 모든 기능. 전체 메뉴와 홈 바로가기가 이 목록을 같이 쓴다 */
export const FEATURE_GROUPS: { title: string; items: Feature[] }[] = [
  { title: "캠퍼스", items: [
    { href: "/map", label: "지도", icon: "map" },
    { href: "/cafeteria", label: "교내 식당", icon: "meal" },
    { href: "/classrooms", label: "공간 예약", icon: "door" },
    { href: "/community", label: "커뮤니티", icon: "chat" },
    { href: "/clubs", label: "동아리", icon: "flag" },
    { href: "/market", label: "책 장터", icon: "book" },
    { href: "/services", label: "세종 앱 모음", icon: "grid" },
    { href: "/freshman", label: "신입생 꿀팁", icon: "flag" },
  ] },
  { title: "수업", items: [
    { href: "/timetable", label: "시간표 짜기", icon: "calendar" },
    { href: "/registration", label: "수강신청 연습", icon: "clock" },
    { href: "/reviews", label: "강의평", icon: "star" },
    { href: "/exams", label: "족보", icon: "paper" },
  ] },
  { title: "대학원", items: [
    { href: "/graduate", label: "대학원 모집", icon: "cap" },
    { href: "/graduate/labs", label: "대학원 연구실", icon: "flask" },
    { href: "/graduate/recruits", label: "연구실 모집", icon: "list" },
  ] },
  { title: "마이", items: [
    { href: "/search", label: "질문", icon: "search" },
    { href: "/knowledge", label: "내 브레인", icon: "knowledge" },
    { href: "/saved", label: "저장한 공지", icon: "bookmark" },
    { href: "/me", label: "내 정보", icon: "person" },
  ] },
];

const FEATURES = FEATURE_GROUPS.flatMap((g) => g.items);

/** 홈 바로가기: 머리줄에 없는 기능. 휴대폰은 앞의 6개를 먼저 보인다 */
export const SHORTCUTS = ["/cafeteria", "/classrooms", "/timetable", "/registration", "/reviews", "/exams", "/clubs", "/market", "/graduate", "/graduate/labs", "/services"]
  .map((href) => FEATURES.find((f) => f.href === href)!);

/** 지금 화면의 기능. 연구실 화면에서 대학원 모집까지 고른 것으로 보이지 않게 가장 자세한 주소 하나만 고른다 */
export const currentFeature = (path: string) =>
  FEATURES.filter((f) => isPlace(path, f.href)).sort((a, b) => b.href.length - a.href.length)[0]?.href;
