import type { Service } from "@/components/service";

/** 채팅 목록의 주소. 메뉴와 아래의 chatHref가 함께 쓴다 */
const CHAT = "/market/chat";

/** 서비스 틀에 넘기는 장터의 이름과 메뉴 */
export const MARKET: Service = {
  name: "장터",
  tabs: [
    { href: "/market", label: "홈", icon: "home" },
    { href: "/market/mine", label: "내 거래", icon: "bag" },
    { href: CHAT, label: "채팅", icon: "chat" },
  ],
};

/** 그 글의 채팅방. 중고거래와 심부름은 글쓴이와의 1:1, 공동구매와 같이 먹기는 단체 채팅방이다 */
export const chatHref = (itemId: string) => `${CHAT}?item=${itemId}`;
