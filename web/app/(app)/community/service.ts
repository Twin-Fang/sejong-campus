import type { Service } from "@/components/service";

/** 내 활동. 읽지 않은 알림이 있으면 메뉴에 점을 찍는다 */
export const ACTIVITY = "/community/mine";

/** 서비스 틀에 넘기는 커뮤니티의 이름과 메뉴. 본체의 아래 메뉴에서 바로 들어오는 갈래다 */
export const COMMUNITY: Service = {
  name: "커뮤니티",
  branch: true,
  // 장터가 자기 메뉴를 갖기 전까지는 커뮤니티 메뉴 안에서 연다
  also: ["/market"],
  tabs: [
    { href: "/community", label: "커뮤니티", wideLabel: "홈", icon: "chat" },
    { href: "/community/boards", label: "게시판", icon: "board", inner: true },
    { href: ACTIVITY, label: "내 활동", icon: "person" },
  ],
};
