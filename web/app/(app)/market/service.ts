import type { Service } from "@/components/service";

/** 채팅 목록의 주소. 방은 그 아래에 있다 */
export const MARKET_CHAT = "/market/chat";

/** 서비스 틀에 넘기는 장터의 이름과 메뉴 */
export const MARKET: Service = {
  name: "장터",
  icon: "bag",
  tabs: [
    { href: "/market", label: "홈", icon: "home" },
    { href: "/market/mine", label: "내 거래", icon: "bag" },
    { href: MARKET_CHAT, label: "채팅", icon: "chat", chat: "MARKET" },
  ],
};
