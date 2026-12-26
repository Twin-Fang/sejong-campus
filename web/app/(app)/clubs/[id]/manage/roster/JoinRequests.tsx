import { useState } from "react";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import m from "@/components/market/market.module.css";
import { clubApi, type ClubJoinRequests } from "@/lib/api";
import { approveAllAsk, joinDone, joinNames, REJECT_ABOUT } from "@/lib/club";
import { toast } from "@/lib/toast";
import { whenLabel } from "@/lib/when";
import s from "../../../clubs.module.css";
import { useConfirm } from "../../../useConfirm";

type Request = ClubJoinRequests["requests"][number];
const FIRST = 5;

function RejectSheet({ requests, reason: first, busy, onReject, onClose }: { requests: Request[]; reason: string; busy: boolean; onReject: (reason: string) => void; onClose: () => void }) {
  const [reason, setReason] = useState(first);
  return (
    <Sheet title={`${joinNames(requests)}의 신청을 거절할까요?`} desc={REJECT_ABOUT} onClose={onClose} action={<Button variant="danger" disabled={busy} onClick={() => onReject(reason)}>거절하기</Button>}
      form={<div className={m.form}><label className={m.area}>학생에게 보낼 글<textarea rows={6} maxLength={200} value={reason} onChange={(e) => setReason(e.target.value)} /></label></div>} />
  );
}

/** 초대 링크로 온 가입 신청. leader(회장과 부회장)만 승인하고 거절한다. 신청도 없고 새로 받지도 않으면 그리지 않는다 */
export function JoinRequests({ clubId, data: { accepting, rejectReason, requests }, leader, busy, run }: { clubId: string; data: ClubJoinRequests; leader: boolean; busy: boolean; run: (action: () => Promise<unknown>) => Promise<boolean> }) {
  const [picked, setPicked] = useState<string[] | null>(null), [more, setMore] = useState(false), [rejecting, setRejecting] = useState<Request[] | null>(null), { ask, dialog } = useConfirm();
  if (!requests.length && !accepting) return null;
  // 처리하고 다시 읽으면 이미 없는 신청은 고른 것에서 빠진다
  const chosen = requests.filter((it) => picked?.includes(it.id)), all = chosen.length === requests.length, shown = more || picked ? requests : requests.slice(0, FIRST);
  const act = async (targets: Request[], did: string, action: (ids: string[]) => Promise<{ handled: number }>) => {
    if (await run(async () => toast(joinDone(targets, (await action(targets.map((it) => it.id))).handled, did)))) { setPicked(null); setRejecting(null); }
  };
  const approve = (targets: Request[]) => act(targets, "승인", (ids) => clubApi.approveJoin(clubId, ids));
  const about = (it: Request) => <><strong>{it.name}</strong><small>{[it.studentId, it.major].filter(Boolean).join(" · ")}</small><small>{whenLabel(it.requestedAt)}에 신청했어요</small></>;
  return (
    <section className={s.section}>
      <div className={s.top}>
        <h2>가입 신청 {requests.length ? <span className={s.hot}>{requests.length}명</span> : null}</h2>
        {leader && requests.length > 1 ? <Button variant="link" onClick={() => setPicked(picked ? null : [])}>{picked ? "그만 고르기" : "여러 명 고르기"}</Button> : null}
      </div>
      {requests.length ? null : <p className={s.note}>새 신청이 오면 여기에 보여요.</p>}
      {requests.length && !leader ? <p className={s.note}>회장과 부회장이 승인할 수 있어요.</p> : null}
      {picked ? <label className={s.check}><input type="checkbox" checked={all} onChange={() => setPicked(all ? [] : requests.map((it) => it.id))} />모두 고르기</label> : null}
      <ul className={s.rows}>
        {shown.map((it) => (
          <li key={it.id} className={s.join}>
            {picked ? <label className={s.pick}><input type="checkbox" checked={picked.includes(it.id)} onChange={(e) => setPicked(e.target.checked ? [...picked, it.id] : picked.filter((id) => id !== it.id))} /><span className={s.post}>{about(it)}</span></label> : <div className={s.post}>{about(it)}</div>}
            {leader && !picked ? <div className={s.joinActs}><Button disabled={busy} aria-label={`${it.name} 님 거절하기`} onClick={() => setRejecting([it])}>거절하기</Button><Button variant="danger" disabled={busy} aria-label={`${it.name} 님 승인하기`} onClick={() => void approve([it])}>승인하기</Button></div> : null}
          </li>
        ))}
      </ul>
      {shown.length < requests.length ? <Button variant="link" className={s.moreJoins} onClick={() => setMore(true)}>{requests.length - shown.length}명 더 보기</Button> : null}
      {picked ? (
        <div className={`${s.dock} ${s.pair}`}>
          <Button disabled={busy || !chosen.length} onClick={() => setRejecting(chosen)}>{chosen.length ? `${chosen.length}명 ` : ""}거절하기</Button>
          <Button variant="danger" disabled={busy || !chosen.length} onClick={() => void approve(chosen)}>{chosen.length ? `${chosen.length}명 ` : ""}승인하기</Button>
        </div>
      ) : leader && requests.length > 1 ? <div className={s.pair}><Button disabled={busy} onClick={() => ask({ ...approveAllAsk(requests.length), run: () => approve(requests) })}>{requests.length}명 모두 승인하기</Button></div> : null}
      {rejecting ? <RejectSheet requests={rejecting} reason={rejectReason} busy={busy} onReject={(reason) => void act(rejecting, "거절", (ids) => clubApi.rejectJoin(clubId, ids, reason))} onClose={() => setRejecting(null)} /> : null}
      {dialog}
    </section>
  );
}
