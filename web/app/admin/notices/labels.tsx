import type { NoticeReview } from "@/lib/api";
import { localDate } from "@/lib/saves";
import s from "./review.module.css";

const TYPES: Record<NoticeReview["type"], { label: string; icon: string }> = {
  DATE: { label: "신청 기간을 잘못 읽은 것 같아요", icon: "M5 6h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM4 10h16M8 4v4M16 4v4" },
  CATEGORY: { label: "분야가 다른 것 같아요", icon: "M4 5h7l9 9-6 6-10-9zM8 9h.01" },
  SCHEDULE_CONFLICT: { label: "게시판마다 일정이 달라요", icon: "M8 7h12M8 7l3-3M8 7l3 3M16 17H4M16 17l-3-3M16 17l-3 3" },
};

export function TypeLine({ type }: { type: NoticeReview["type"] }) {
  return (
    <span className={s.type}>
      <svg className="gi" viewBox="0 0 24 24" aria-hidden="true"><path d={TYPES[type].icon} /></svg>
      {TYPES[type].label}
    </span>
  );
}

/** 잘못 읽은 연도도 알아봐야 해서 올해가 아니면 연도를 붙인다. */
export function day(date: string): string {
  const [y, m, d] = date.slice(0, 10).split("-").map(Number);
  return `${y === Number(localDate().slice(0, 4)) ? "" : `${y}년 `}${m}월 ${d}일`;
}
export const period = (start: string | null, end: string | null) =>
  start && end ? `${day(start)} ~ ${day(end)}` : start ? `${day(start)}부터` : end ? `${day(end)}까지` : "정해진 날짜 없음";
