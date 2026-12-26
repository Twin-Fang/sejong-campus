"use client";

import Link from "next/link";
import { use, useCallback } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import ui from "@/components/ui.module.css";
import { clubApi } from "@/lib/api";
import { applicationCount, decidedCount, decisionState, sendAsk } from "@/lib/club";
import { periodLabel } from "@/lib/notice";
import { toast } from "@/lib/toast";
import { whenLabel } from "@/lib/when";
import s from "../../../../clubs.module.css";
import { ClubFailed } from "../../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../../ClubSkeleton";
import { useConfirm } from "../../../../useConfirm";
import { useMemberPage } from "../../../../useMemberPage";

/** 모집 글 하나에 온 지원서. 넓은 화면에서는 표, 좁으면 목록이다 */
export default function ApplicationsPage({ params }: { params: Promise<{ id: string; postId: string }> }) {
  const { id, postId } = use(params), { ask, dialog } = useConfirm(), base = `/clubs/${id}/manage`;
  const { found, failure, busy, run } = useMemberPage(id, useCallback((club: string) => clubApi.getApplications(club, postId), [postId]));
  if (failure) return <ClubFailed failure={failure} what="지원서를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { title, startsOn, endsOn, summary, applications } = found.data, ready = summary.readyAccepted + summary.readyRejected > 0;
  const send = () => ask({
    ...sendAsk(summary), label: "보내기",
    run: () => run(async () => { const { accepted, rejected } = await clubApi.sendResults(id, postId); toast(accepted + rejected ? `${decidedCount(accepted, rejected)}에게 결과를 보냈어요` : "이미 모두 보냈어요"); }),
  });
  return (
    <div className={`${s.page} ${s.wide}`}>
      <BackLink className={`${c.back} hit`} home={`${base}/recruits`} />
      <h1>{title}</h1>
      <p className={s.note}>{endsOn ? periodLabel(startsOn, endsOn) : "언제든 지원할 수 있어요"}<br />{applicationCount(summary)}</p>
      <div className={s.acts}>
        {ready ? <Button variant="danger" disabled={busy} onClick={send}>결과 보내기</Button> : null}
        {summary.total ? <a href={clubApi.applicationsFileUrl(id, postId)} download className={ui.btn}>파일로 내려받기</a> : null}
        <Link href={`${base}/posts/${postId}`} className={ui.btn}>모집 글 고치기</Link>
      </div>
      {applications.length ? (
        <table className={s.table}>
          <thead><tr><th scope="col">이름</th><th scope="col">학번</th><th scope="col">학과</th><th scope="col">학년</th><th scope="col">지원한 때</th><th scope="col">메모</th><th scope="col">결과</th></tr></thead>
          <tbody>{applications.map((it) => <tr key={it.id}><td><Link href={`${base}/recruits/${postId}/${it.id}`}>{it.name}</Link></td><td>{it.studentId}</td><td>{it.major}</td><td>{it.grade ? `${it.grade}학년` : null}</td><td>{whenLabel(it.submittedAt)}</td><td>{it.memo}</td><td className={it.decision ? undefined : s.hot}>{decisionState(it)}</td></tr>)}</tbody>
        </table>
      ) : <p className={s.quiet}>지원서가 오면 여기에 보여요.</p>}
      {dialog}
    </div>
  );
}
