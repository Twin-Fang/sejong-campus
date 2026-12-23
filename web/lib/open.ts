// 홈의 "지금 신청할 수 있어요": 여러 출처의 글을 마감이 가까운 순서로 고르고 화면 글로 바꾼다.
import type { CategoryCount, OpenNotice } from "./api";
import { INTERESTS } from "./interests";
import { daysLeft, leftLabel } from "./notice";

/** 학과 글은 그 학과 학생에게만 보인다. 학과 글이 아니면 departments가 null이다. */
export const forMajor = (departments: string[] | null, major?: string) => departments === null || (!!major && departments.includes(major));

/** 수집기가 만든 글 하나. departments는 학과 누리집의 글이면 그 학과들이다. */
export type CollectedNotice = OpenNotice & { departments: string[] | null };
/** 고정 응답에서만 쓴다(서버는 스스로 고른다). 신청이 열려 있는 글만, 마감이 가까운 순서로. 마감일을 모르는 글은 맨 뒤에 둔다. today는 YYYY-MM-DD. */
export const openNow = (rows: CollectedNotice[], today: string, major?: string) =>
  rows.filter((r) => (r.applyEnd === null || r.applyEnd >= today) && (r.applyStart === null || r.applyStart <= today) && forMajor(r.departments, major)).sort((a, b) => (a.applyEnd ?? "9999").localeCompare(b.applyEnd ?? "9999"));

/** 글이 있는 분야와 그 수. 순서는 INTERESTS와 같다. */
export const openCategories = (counts: CategoryCount[]) =>
  INTERESTS.map(({ code, label }) => ({ code, label, count: counts.find((c) => c.category === code)?.count ?? 0 })).filter((c) => c.count > 0);

/** 남은 날. 사흘 안이면 hot, 마감일을 읽지 못한 글이면 원문을 보라고 한다("마감이 따로 없어요"는 사실이 아닐 수 있다). */
export function openLabel(applyEnd: string | null, today: string): { text: string; tone?: "hot" | "ask" } {
  if (applyEnd === null) return { text: "마감일은 원문에 있어요", tone: "ask" };
  return { text: leftLabel(applyEnd, today), tone: daysLeft(applyEnd, today) <= 3 ? "hot" : undefined };
}
