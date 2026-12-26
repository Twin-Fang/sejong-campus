import { type AdminShopReport, type AdminShopState, type AuthorDisplay } from "@/lib/api";
import { REASONS } from "@/lib/community";
import { SHOP_REASONS } from "@/lib/shop";

export const HOME = "/admin/shops";
export const STATES: { value: AdminShopState; label: string }[] = [
  { value: "DEAL", label: "제휴한 적이 있는 가게" }, { value: "REPORTED", label: "신고된 가게" }, { value: "ADDED", label: "직접 넣은 가게" }, { value: "CLOSED", label: "새 자료에 없는 가게" }, { value: "HIDDEN", label: "숨긴 가게" },
];
/** 커뮤니티 신고 화면과 같은 말 */
export const DISPLAYS: Record<AuthorDisplay, string> = { ANONYMOUS: "익명으로 썼어요", PARTIAL: "이름을 가리고 썼어요", FULL: "이름을 공개하고 썼어요" };
export const reasonLabel = ({ reason }: AdminShopReport) => [...REASONS, ...SHOP_REASONS].find((it) => it.value === reason)?.label ?? reason;
