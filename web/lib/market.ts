import type { BookCondition, SaleStatus } from "./api";

/** 책 장터 게시판. 서버의 마이그레이션이 만든 번호다 */
export const MARKET_BOARD_ID = "5e1f0a3c-7b24-4c1d-9a60-181000000001";
export const CONDITIONS: { value: BookCondition; label: string }[] = [
  { value: "LIKE_NEW", label: "새 책 같아요" }, { value: "GOOD", label: "깨끗해요" }, { value: "USED", label: "필기가 있어요" },
];
export const STATUSES: { value: SaleStatus; label: string }[] = [
  { value: "ON_SALE", label: "판매 중" }, { value: "RESERVED", label: "예약 중" }, { value: "SOLD", label: "거래 완료" },
];
export const labelOf = <T extends string>(list: { value: T; label: string }[], value: T) => list.find((it) => it.value === value)?.label ?? value;
export const priceText = (price: number) => (price === 0 ? "나눔" : `${price.toLocaleString("ko-KR")}원`);
