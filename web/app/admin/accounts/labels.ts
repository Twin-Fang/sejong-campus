import type { AdminOfficial, OfficialKind, OfficialRole } from "@/lib/api";

/** 관리자가 만들 때 고르는 종류. 동아리는 저절로 생긴다 */
export const KINDS: { value: OfficialKind; label: string }[] = [{ value: "COUNCIL", label: "총학생회" }, { value: "COLLEGE", label: "단과대 학생회" }, { value: "DEPARTMENT", label: "학과 학생회" }, { value: "OTHER", label: "그 밖의 단체" }];
export const kindLabel = (kind: OfficialKind) => KINDS.find((it) => it.value === kind)?.label ?? "동아리";
export const ROLES: Record<OfficialRole, string> = { PRESIDENT: "회장", VICE_PRESIDENT: "부회장", STAFF: "운영진", LEADER: "대표", OPERATOR: "운영자" };
export const day = (iso: string) => new Date(iso).toLocaleDateString("ko-KR", { timeZone: "Asia/Seoul", month: "long", day: "numeric" });

export function stateOf({ stoppedAt, deletedAt, purgesAt, purgedAt }: AdminOfficial): { label: string; color: string } {
  if (purgedAt) return { label: "완전히 지웠어요", color: "gray" };
  if (deletedAt) return { label: `${day(purgesAt!)}에 지워요`, color: "gray" };
  return stoppedAt ? { label: "멈췄어요", color: "orange" } : { label: "쓰고 있어요", color: "teal" };
}
