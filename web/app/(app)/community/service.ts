import type { Service } from "@/components/service";
import { GATHER } from "@/lib/gather";

/** 내 활동. 읽지 않은 알림이 있으면 메뉴에 점을 찍는다 */
export const ACTIVITY = "/community/mine";

/** 사진 피드. 커뮤니티의 첫 화면과 주소가 같고 ?tab만 다르다 */
export const FEED = "/community?tab=feed";

/** 서비스 틀에 넘기는 커뮤니티의 이름과 메뉴. 프로필(/members)도 커뮤니티의 화면이다. 본체의 아래 메뉴에서 바로 들어오는 갈래다 */
export const COMMUNITY: Service = {
  name: "커뮤니티",
  icon: "community",
  branch: true,
  tabs: [
    { href: "/community", label: "커뮤니티", wideLabel: "홈", icon: "community", also: [GATHER] },
    { href: FEED, label: "피드", icon: "photo", also: ["/community/feed", "/community/stories", "/community/upload", "/community/accounts", "/members"] },
    { href: "/community/boards", label: "게시판", icon: "board", inner: true },
    { href: ACTIVITY, label: "내 활동", icon: "person" },
  ],
};
