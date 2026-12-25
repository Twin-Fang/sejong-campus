// 고전독서 시험 예약 (#688). 책 찾기와 날짜 표시를 여러 화면이 같이 쓴다.
import type { ClassicArea, ClassicBook, ClassicExam } from "./api";
import { searchMatcher } from "./searchText";

export const CLASSICS_URL = "https://classic.sejong.ac.kr/classic/reading/register-status.do";
export const TOSC_URL = "https://tosc.sejong.ac.kr/ko/score/exam_ibt";
/** 탭에 한 줄로 들어가게 줄인 영역 이름 */
export const AREA_LABELS: Record<string, string> = { "서양의 역사와 사상": "서양", "동양의 역사와 사상": "동양", "동서양의 문학": "문학", "과학 사상": "과학" };

export const leftOf = (area: ClassicArea) => Math.max(0, area.required - area.certified);
/** 덜 채운 영역이 앞에 온다 */
export const byNeed = (areas: readonly ClassicArea[]) => [...areas].sort((x, y) => Number(leftOf(x) === 0) - Number(leftOf(y) === 0));

export const isPickable = (book: ClassicBook) => book.state === "NEW" || book.state === "RETRY";
/** 고를 수 없는 까닭이나 지난 점수. 처음 보는 책은 비어 있다. */
export function bookNote({ state, lastScore }: ClassicBook): string {
  if (state === "RETRY") return lastScore === null ? "한 번 응시했어요" : `지난번 ${lastScore}점`;
  return { NEW: "", RESERVED: "이미 예약했어요", CERTIFIED: "이미 인증했어요", USED_UP: "두 번 모두 봤어요" }[state];
}

const INITIALS = "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ";
const flatten = (text: string) => text.toLowerCase().replace(/[^\p{L}\p{N}]/gu, "");
const initialsOf = (text: string) => [...text].map((c) => { const n = c.charCodeAt(0) - 0xac00; return n >= 0 && n < 11172 ? INITIALS[Math.floor(n / 588)] : c; }).join("");
/** 제목이나 저자에 들어 있는 책. 띄어쓰기와 문장부호는 보지 않고, 초성만 적으면 초성으로 찾는다. */
export function searchBooks(books: readonly ClassicBook[], query: string): ClassicBook[] {
  const word = flatten(query), initials = /^[ㄱ-ㅎ]+$/.test(word);
  if (!word) return [];
  const matches = initials ? (...values: string[]) => values.some((text) => initialsOf(flatten(text)).includes(word)) : searchMatcher(query);
  return books.filter((b) => matches(b.title, b.author ?? ""))
    .sort((x, y) => Number(isPickable(y)) - Number(isPickable(x)) || byTitle(x, y));
}
export const byTitle = (x: ClassicBook, y: ClassicBook) => x.title.localeCompare(y.title, "ko");

export const isOpenExam = (exam: ClassicExam): exam is ClassicExam & { id: string } => exam.id !== null && exam.applied < exam.capacity;

/** 달마다 일요일부터 시작하는 줄. 시험이 있는 첫 주부터 마지막 주까지만 준다. 다른 달의 칸은 비어 있다. */
export function calendarOf(dates: readonly string[]): { month: number; weeks: (string | null)[][] }[] {
  return [...new Set(dates.map((d) => d.slice(0, 7)))].map((key) => {
    const [year, month] = key.split("-").map(Number), first = new Date(year, month - 1, 1).getDay(), last = new Date(year, month, 0).getDate();
    const cells = [...Array<null>(first).fill(null), ...Array.from({ length: last }, (_, i) => `${key}-${String(i + 1).padStart(2, "0")}`)];
    const weeks = Array.from({ length: Math.ceil(cells.length / 7) }, (_, i) => Array.from({ length: 7 }, (_, j) => cells[i * 7 + j] ?? null));
    const has = (week: (string | null)[]) => week.some((d) => d !== null && dates.includes(d));
    return { month, weeks: weeks.slice(weeks.findIndex(has), weeks.findLastIndex(has) + 1) };
  });
}
