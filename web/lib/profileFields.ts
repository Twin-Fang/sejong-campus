// 지원 자격을 확인할 때 쓰는 값 세 가지(평점, 어학 점수, 복수전공·부전공)의 질문, 검사, 화면 글. 온보딩과 내 정보가 같이 쓴다.
// 평점은 학교에서 받은 성적으로 채우고 내 정보에서 고치기만 한다. 나머지는 학생이 적는다.
// 문구와 아이콘은 시안 onboarding-more-v6의 것이다.
import type { Profile } from "./api";
import { DEPARTMENTS } from "./departments";

export type FieldKey = keyof Profile;
/** 입력 칸에 적은 글과 고른 칩. 칩이 없는 항목은 kind가 빈 글이다. */
export type Entry = { value: string; kind: string };
export type ProfileField = {
  key: FieldKey; name: string; why: string; ask: [string, string]; placeholder: string; hint: string;
  inputMode: "decimal" | "numeric" | "text"; kinds: readonly string[]; combo: boolean; icon: string;
};

// 오픽은 등급(IM2, IH)이라 숫자만 받는 서버 모양(language.score: number)에 담지 못해 뺐다
// 시험별 만점. 이 순서가 화면의 칩 순서다
const MAX_SCORE: Record<string, number> = { 토익: 990, 토플: 120, 텝스: 600 };

export const PROFILE_FIELDS: readonly ProfileField[] = [
  { key: "gpa", name: "직전 학기 평점", why: "성적 조건이 있는 장학금에 지원할 수 있는지 확인할 때 필요해요.", ask: ["직전 학기 평점이", "몇 점이에요?"], placeholder: "예: 3.8", hint: "4.5 만점으로 적어 주세요.",
    inputMode: "decimal", kinds: [], combo: false, icon: "M5 19v-6M12 19V5M19 19v-9" },
  { key: "language", name: "어학 점수", why: "교환학생이나 해외연수에 지원할 수 있는지 확인할 때 필요해요.", ask: ["어떤 어학 점수가", "있어요?"], placeholder: "예: 850", hint: "",
    inputMode: "numeric", kinds: Object.keys(MAX_SCORE), combo: false, icon: "M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM4 12h16M12 4c2.6 2.6 2.6 13.4 0 16M12 4c-2.6 2.6-2.6 13.4 0 16" },
  { key: "secondMajor", name: "복수전공·부전공", why: "학과가 정해진 프로그램에 지원할 수 있는지 확인할 때 필요해요.", ask: ["복수전공이나 부전공을", "하고 있어요?"], placeholder: "학과 이름을 적어 보세요", hint: "",
    inputMode: "text", kinds: ["복수전공", "부전공"], combo: true, icon: "M12 7c-2-1.6-4.6-2-7-1.6v12c2.4-.4 5 0 7 1.6 2-1.6 4.6-2 7-1.6v-12c-2.4-.4-5 0-7 1.6zM12 7v12" },
];

/** 학생에게 넣어 달라고 묻는 값. 평점은 학교에서 받아서 묻지 않는다. */
export const ASKED_FIELDS = PROFILE_FIELDS.filter((field) => field.key !== "gpa");

const isDepartment = (name: string) => DEPARTMENTS.some((d) => d.name === name);

/** 저장해도 되면 빈 글, 아니면 까닭. 학과는 목록에 있는 이름만 받고, major(주전공)를 알면 그 학과는 막는다. */
export function checkEntry(key: FieldKey, { value, kind }: Entry, major?: string): string {
  if (key === "gpa") {
    if (/^\d\.\d{3,}$/.test(value) && Number(value) <= 4.5) return "소수점 둘째 자리까지 적어 주세요.";
    return /^\d(\.\d{1,2})?$/.test(value) && Number(value) <= 4.5 ? "" : "0부터 4.5 사이로 적어 주세요.";
  }
  if (key === "language") {
    if (!kind || !value) return "시험을 고르고 점수를 적어 주세요.";
    if (!/^\d+$/.test(value)) return "점수는 숫자로 적어 주세요.";
    return Number(value) > MAX_SCORE[kind] ? `0부터 ${MAX_SCORE[kind]} 사이로 적어 주세요.` : "";
  }
  if (!kind) return "복수전공인지 부전공인지 골라 주세요.";
  if (!isDepartment(value)) return "아래 목록에서 학과를 골라 주세요.";
  return value === major ? "주전공과 다른 학과를 골라 주세요." : "";
}
/** 검사를 지난 값을 서버에 보낼 모양으로 바꾼다. 어학 시험은 한글 이름 그대로 둔다(서버가 그 이름으로 견준다). */
export function toProfile(key: FieldKey, { value, kind }: Entry): Partial<Profile> {
  if (key === "gpa") return { gpa: Number(value) };
  if (key === "language") return { language: { test: kind, score: Number(value) } };
  return { secondMajor: { kind: kind === "부전공" ? "MINOR" : "DOUBLE", department: value } };
}
/** 적어 둔 값을 입력 칸에 다시 채울 모양으로. 안 적었으면 null. */
export function entryOf(profile: Partial<Profile>, key: FieldKey): Entry | null {
  if (key === "gpa") return profile.gpa == null ? null : { value: String(profile.gpa), kind: "" };
  if (key === "language") return profile.language ? { value: String(profile.language.score), kind: profile.language.test } : null;
  return profile.secondMajor ? { value: profile.secondMajor.department, kind: profile.secondMajor.kind === "MINOR" ? "부전공" : "복수전공" } : null;
}
/** 줄에 보이는 값: "3.8", "토익 850", "복수전공 · 컴퓨터공학과". */
export const entryLabel = (key: FieldKey, { value, kind }: Entry) => (key === "gpa" ? value : key === "language" ? `${kind} ${value}` : `${kind} · ${value}`);
