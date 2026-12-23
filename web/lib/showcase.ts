import type { ShowcaseCategory, ShowcaseStatus } from "./api";

export const CATEGORIES: { value: ShowcaseCategory; label: string }[] = [
  { value: "COURSE", label: "수강신청" }, { value: "GRADUATION", label: "졸업" }, { value: "FACILITY", label: "시설" },
  { value: "LIFE", label: "생활" }, { value: "ETC", label: "기타" },
];
export const STATUS_LABELS: Record<ShowcaseStatus, string> = { PENDING: "확인을 기다려요", APPROVED: "공개하고 있어요", REJECTED: "돌려보냈어요", HIDDEN: "숨겼어요" };
export const categoryLabel = (category: ShowcaseCategory) => CATEGORIES.find((it) => it.value === category)!.label;

/** 포스터 배경색(#RRGGBB) 위에서 더 잘 읽히는 글자색. 검정과 흰색의 대비가 같아지는 밝기가 0.179다 */
export function inkOn(color: string): string {
  const [r, g, b] = [1, 3, 5].map((i) => {
    const v = parseInt(color.slice(i, i + 2), 16) / 255;
    return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * r + 0.7152 * g + 0.0722 * b > 0.179 ? "#000000" : "#ffffff";
}
