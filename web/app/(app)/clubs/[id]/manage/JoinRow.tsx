import type { ClubGrade } from "@/lib/api";
import { Row } from "../../Rows";

/** 기다리는 가입 신청으로 가는 줄. 승인은 회장과 부회장이 한다 */
export const JoinRow = ({ clubId, count, grade }: { clubId: string; count: number; grade: ClubGrade | null }) => (
  <Row href={`/clubs/${clubId}/manage/roster`} title={`가입 신청 ${count}명`} {...(grade === "STAFF" ? { about: "회장과 부회장이 승인할 수 있어요" } : { state: "승인할지 정해 주세요", todo: true })} />
);
