import type { Service } from "@/components/service";

/** 서비스 틀에 넘기는 동아리의 이름과 메뉴 */
export const CLUBS: Service = {
  name: "동아리",
  tabs: [
    { href: "/clubs", label: "홈", icon: "home" },
    { href: "/clubs/find", label: "찾기", icon: "search" },
    { href: "/clubs/mine", label: "내 동아리", icon: "flag" },
  ],
};
