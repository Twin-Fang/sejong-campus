import type { Service } from "@/components/service";

/** 채팅 목록의 주소. 방은 그 아래에 있다 */
export const CLUB_CHAT = "/clubs/chat";

/** 서비스 틀에 넘기는 동아리의 이름과 메뉴 */
export const CLUBS: Service = {
  name: "동아리",
  icon: "flag",
  tabs: [
    { href: "/clubs", label: "홈", icon: "home" },
    { href: "/clubs/find", label: "찾기", icon: "search" },
    { href: "/clubs/mine", label: "내 동아리", icon: "flag" },
    { href: CLUB_CHAT, label: "채팅", icon: "chat", chat: "CLUB" },
  ],
};
