import type { IconName } from "@/components/Icon";
import type { ItemCategory, MarketItem, MarketType, SaleStatus } from "./api";
import { daysLeft, md } from "./notice";

/** 장터 게시판. 서버의 마이그레이션이 만든 번호다 */
export const MARKET_BOARD_ID = "5e1f0a3c-7b24-4c1d-9a60-181000000001";
export const TYPES: { value: MarketType; label: string; icon: IconName; desc: string }[] = [
  { value: "USED_GOODS", label: "중고거래", icon: "tag", desc: "쓰던 물건이나 새 제품을 팔아요" },
  { value: "GROUP_BUY", label: "공동구매", icon: "box", desc: "여럿이 모여 싸게 사고 나눠요" },
  { value: "MEAL", label: "같이 먹기", icon: "meal", desc: "같이 밥 먹을 사람을 구해요" },
  { value: "ERRAND", label: "심부름", icon: "todo", desc: "사례금을 주고 부탁해요" },
];
export const ALL_TYPES = TYPES.map((it) => it.value);
export const typeOf = (value: MarketType) => TYPES.find((it) => it.value === value)!;
export const CATEGORIES: { value: ItemCategory; label: string }[] = [
  { value: "BOOK", label: "책" }, { value: "ELECTRONICS", label: "전자기기" }, { value: "LIVING", label: "생활용품" },
  { value: "FASHION", label: "옷" }, { value: "HOBBY", label: "취미" }, { value: "OTHER", label: "그 밖에" },
];
export const STATUSES: { value: SaleStatus; label: string }[] = [
  { value: "ON_SALE", label: "판매 중" }, { value: "RESERVED", label: "예약 중" }, { value: "SOLD", label: "거래 완료" },
];
export const labelOf = <T extends string>(list: { value: T; label: string }[], value: T) => list.find((it) => it.value === value)?.label ?? value;
export const won = (price: number) => `${price.toLocaleString("ko-KR")}원`;
export const priceText = (price: number) => (price === 0 ? "나눔" : won(price));
/** "23학번 소리디자인학과 이**"에서 "이**" */
export const nameOf = (author: string) => author.slice(author.lastIndexOf(" ") + 1);

/** 서울 시각. "2026-12-25T18:30"이라 날짜와 시간 입력칸의 값으로도 쓴다 */
export const seoulTime = (iso: string | number) => new Date(iso).toLocaleString("sv-SE", { timeZone: "Asia/Seoul" }).replace(" ", "T").slice(0, 16);
export const clock = (iso: string) => seoulTime(iso).slice(11);
const daysFromToday = (iso: string, now: number) => daysLeft(seoulTime(iso), seoulTime(now).slice(0, 10));
export const isToday = (iso: string, now = Date.now()) => daysFromToday(iso, now) === 0;
/** "오늘", "내일", "12월 28일" */
export const dayLabel = (iso: string, now = Date.now()) => ["오늘", "내일"][daysFromToday(iso, now)] ?? md(seoulTime(iso));
export const whenLabel = (iso: string) => `${dayLabel(iso)} ${clock(iso)}`;
/** 목록의 마감. 모레부터는 날짜만 적는다: "오늘 22:00까지", "12월 28일까지" */
export const untilLabel = (iso: string) => `${[0, 1].includes(daysFromToday(iso, Date.now())) ? whenLabel(iso) : dayLabel(iso)}까지`;
export const isPast = (iso: string | null, now = Date.now()) => iso !== null && Date.parse(iso) <= now;

const COUNTS = ["", "한", "두", "세", "네", "다섯", "여섯", "일곱", "여덟", "아홉", "열"];
export const seatsLeft = ({ capacity, participantCount }: MarketItem) => (capacity ?? 0) - participantCount;
export const seatsLabel = (left: number) => (left > 0 ? `${COUNTS[left] ?? left} 자리 남았어요` : "자리가 모두 찼어요");
export const gathered = (item: MarketItem) => `${item.capacity}명 중 ${item.participantCount}명`;

/** 글의 지금 상태. on이면 아직 받고 있다 */
export function stateOf(item: MarketItem): { label: string; on: boolean } {
  const { type, status, closed, deadline } = item;
  if (type === "USED_GOODS") return { label: labelOf(STATUSES, status), on: status === "ON_SALE" };
  if (!closed) return { label: type === "ERRAND" ? "도와줄 학생을 찾고 있어요" : "모집 중", on: true };
  if (status === "SOLD") return { label: type === "ERRAND" ? "끝났어요" : "모집을 마쳤어요", on: false };
  if (type === "ERRAND" && !isPast(deadline)) return { label: "맡을 학생을 정했어요", on: false };
  return { label: type !== "ERRAND" && seatsLeft(item) <= 0 ? "모두 모였어요" : "마감됐어요", on: false };
}
/** 종류가 섞인 목록에서 제목 아래에 적는 한 줄 */
export function summaryOf(item: MarketItem): string {
  if (item.closed) return stateOf(item).label;
  if (item.type === "USED_GOODS") return `${item.status === "RESERVED" ? "예약 중 · " : ""}${priceText(item.price)}`;
  if (item.type === "GROUP_BUY") return `1명에 ${won(item.price)} · ${gathered(item)}`;
  if (item.type === "MEAL") return `${whenLabel(item.deadline!)} · ${seatsLabel(seatsLeft(item))}`;
  return `사례금 ${won(item.price)} · ${untilLabel(item.deadline!)}`;
}
