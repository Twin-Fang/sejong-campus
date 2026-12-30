import { adminExamFileUrl, type AdminExam } from "@/lib/api";
import { kindLabel } from "@/lib/exam";
import { AdminLink as Link } from "../AdminLink";

/** 족보 하나의 과목, 설명, 파일. 신고와 다시 올린 자료의 목록이 같이 쓴다. */
export const Material = ({ of: { exam, description, files } }: { of: AdminExam }) => (
  <>
    <strong>{exam.courseName}</strong> · {kindLabel(exam.kind)}<br />{exam.instructor} · {exam.termName} · {exam.salesCount}명이 샀어요<br />{description}
    {files.map((f) => <div key={f.id}><a href={adminExamFileUrl(exam.id, f.id)} target="_blank" rel="noopener">{f.originalName}</a></div>)}
  </>
);

export const Seller = ({ of: { sellerId, seller } }: { of: AdminExam }) => (sellerId ? <Link href={`/admin/members/${sellerId}`}>{seller}</Link> : <>탈퇴한 학생</>);
