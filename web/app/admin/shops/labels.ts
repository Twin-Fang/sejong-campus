import { type AdminShopReport, type AdminShopState, type AuthorDisplay } from "@/lib/api";
import { REASONS } from "@/lib/community";
import { SHOP_REASONS } from "@/lib/shop";

export const HOME = "/admin/shops";
export const STATES: { value: AdminShopState; label: string }[] = [
  { value: "LISTED", label: "추천 맛집" }, { value: "REQUESTED", label: "추천받는 중" }, { value: "UNLISTED", label: "등록하지 못한 가게" }, { value: "DEAL", label: "제휴한 적이 있는 가게" }, { value: "REPORTED", label: "신고된 가게" }, { value: "HIDDEN", label: "숨긴 가게" },
];
/** 커뮤니티 신고 화면과 같은 말 */
export const DISPLAYS: Record<AuthorDisplay, string> = { ANONYMOUS: "익명으로 썼어요", PARTIAL: "이름을 가리고 썼어요", FULL: "이름을 공개하고 썼어요" };
export const reasonLabel = ({ reason }: AdminShopReport) => [...REASONS, ...SHOP_REASONS].find((it) => it.value === reason)?.label ?? reason;
