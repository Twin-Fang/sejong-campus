import type { Reporter } from "@/lib/api";
import { AdminLink as Link } from "../AdminLink";

/** 신고한 학생. 모든 신고 화면이 같이 쓴다. */
export const ReporterLink = ({ reporter }: { reporter: Reporter | null }) =>
  reporter ? <Link href={`/admin/members/${reporter.memberId}`}>{reporter.studentId} {reporter.name}</Link> : <>탈퇴한 학생</>;
