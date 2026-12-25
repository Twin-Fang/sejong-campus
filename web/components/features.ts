import type { IconName } from "./Icon";
import { isPlace } from "./Nav";

/** isNew는 새로 메뉴에 올린 기능이다. 메뉴를 한 번 보기 전까지 표시가 붙는다 */
export type Feature = { href: string; label: string; icon: IconName; isNew?: boolean };

/** 서비스의 모든 기능. 전체 메뉴와 홈 바로가기가 이 목록을 같이 쓴다 */
export const FEATURE_GROUPS: { title: string; items: Feature[] }[] = [
  { title: "수업", items: [
    { href: "/courses", label: "내 과목", icon: "book", isNew: true },
    { href: "/timetable", label: "시간표 짜기", icon: "calendar" },
    { href: "/registration", label: "수강신청 연습", icon: "clock" },
    { href: "/reviews", label: "강의평", icon: "star" },
    { href: "/reviews/evaluation", label: "학교 강의평가", icon: "todo", isNew: true },
    { href: "/exams", label: "족보", icon: "paper" },
    { href: "/classrooms", label: "공간 예약", icon: "door" },
    { href: "/classics", label: "고전독서 시험 예약", icon: "books", isNew: true },
  ] },
  { title: "커뮤니티", items: [
    { href: "/community/boards", label: "게시판", icon: "chat" },
    { href: "/chat", label: "채팅", icon: "talk", isNew: true },
    { href: "/friends", label: "친구", icon: "people", isNew: true },
    { href: "/clubs", label: "동아리", icon: "flag" },
    { href: "/market", label: "장터", icon: "bag" },
  ] },
  { title: "캠퍼스", items: [
    { href: "/map", label: "지도", icon: "map" },
    { href: "/cafeteria", label: "교내 식당", icon: "meal" },
    { href: "/services", label: "세종 앱 모음", icon: "grid" },
    { href: "/freshman", label: "신입생 꿀팁", icon: "flag" },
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

const pick = (hrefs: string[]) => hrefs.map((href) => FEATURES.find((f) => f.href === href)!);

/** 휴대폰의 홈 바로가기: 아래 메뉴 안에 없는 기능. 앱과 같다 */
export const SHORTCUTS = pick(["/map", "/clubs", "/market", "/cafeteria", "/graduate", "/graduate/labs", "/services"]);
/** 넓은 화면에는 아래 메뉴가 없어 더 보인다. 지도는 머리줄에 있다 */
export const WIDE_SHORTCUTS = pick(["/cafeteria", "/classrooms", "/timetable", "/registration", "/reviews", "/exams", "/clubs", "/market", "/graduate", "/graduate/labs", "/services"]);

/** 지금 화면의 기능. 연구실 화면에서 대학원 모집까지 고른 것으로 보이지 않게 가장 자세한 주소 하나만 고른다 */
export const currentFeature = (path: string) =>
  FEATURES.filter((f) => isPlace(path, f.href)).sort((a, b) => b.href.length - a.href.length)[0]?.href;
