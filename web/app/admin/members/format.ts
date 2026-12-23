import type { SuspensionScope } from "@/lib/api";

/** 가입일과 정지 기간은 해를 넘길 수 있어 연도까지 보여 준다. */
export const fullTime = (iso: string) => new Date(iso).toLocaleString("ko-KR", { dateStyle: "medium", timeStyle: "short" });
export const SCOPE: Record<SuspensionScope, string> = { COMMUNITY: "커뮤니티 글쓰기", SERVICE: "서비스 전체", EXAM: "족보 판매" };
