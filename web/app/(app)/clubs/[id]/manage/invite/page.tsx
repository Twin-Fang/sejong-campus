"use client";

import { use } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { SwitchRow } from "@/components/course/SwitchRow";
import { copyInvite } from "@/components/meet/copyInvite";
import { clubApi } from "@/lib/api";
import { acceptingAbout, acceptingDone, DROP_ASK, INVITE_ABOUT, RENEW_ASK } from "@/lib/club";
import { toast } from "@/lib/toast";
import s from "../../../clubs.module.css";
import { ClubFailed } from "../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../ClubSkeleton";
import { useConfirm } from "../../../useConfirm";
import { useMemberPage } from "../../../useMemberPage";
import { JoinRow } from "../JoinRow";

const load = async (clubId: string) => { const [invite, joins] = await Promise.all([clubApi.getInvite(clubId), clubApi.getJoinRequests(clubId)]); return { ...invite, joins: joins.requests.length }; };

/** 가입 신청을 받는 링크 */
export default function InvitePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { found, failure, busy, run } = useMemberPage(id, load), { ask, dialog } = useConfirm();
  if (failure) return <ClubFailed failure={failure} what="초대 링크를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { path, closedBy, joins } = found.data, staff = found.grade === "STAFF", about = acceptingAbout(found.data, staff);
  const create = async (done: string) => { if (await run(() => clubApi.createInvite(id))) toast(done); };
  const renew = () => ask({ ...RENEW_ASK, run: () => create("새 링크를 만들었어요") });
  const drop = () => ask({ ...DROP_ASK, run: async () => { if (await run(() => clubApi.deleteInvite(id))) toast("초대 링크를 지웠어요"); } });
  const change = async (accepting: boolean) => { if (await run(() => clubApi.changeAccepting(id, accepting))) toast(acceptingDone(accepting)); };
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={`/clubs/${id}/manage`} />
      <h1>초대 링크</h1>
      <p className={s.note}>{INVITE_ABOUT}<br />승인하기 전에는 공지, 행사, 채팅방, 명부가 보이지 않아요.</p>
      {path ? (
        <>
          {staff
            ? <p className={s.note}><strong>{closedBy ? "지금은 가입 신청을 받지 않아요" : "가입 신청을 받고 있어요"}</strong><br />{about}<br />회장과 부회장이 바꿀 수 있어요.</p>
            : <SwitchRow label="가입 신청 받기" about={about} on={!closedBy} disabled={busy} onChange={(accepting) => void change(accepting)} />}
          <p className={s.link}>{location.origin + path}</p>
          <div className={s.pair}>
            <Button variant="danger" onClick={() => copyInvite({ invitePath: path })}>링크 복사하기</Button>
            {/* 공유 창을 닫으면 오류가 나므로 실패를 알리지 않는다 */}
            {"share" in navigator ? <Button onClick={() => void navigator.share({ url: location.origin + path }).catch(() => {})}>공유하기</Button> : null}
          </div>
          {staff ? null : <div className={s.acts}><Button disabled={busy} onClick={renew}>새로 만들기</Button><Button disabled={busy} onClick={drop}>링크 지우기</Button></div>}
        </>
      ) : staff ? <p className={s.note}>회장과 부회장이 초대 링크를 만들면 여기에 보여요.</p> : <div className={s.acts}><Button variant="main" disabled={busy} onClick={() => void create("초대 링크를 만들었어요")}>초대 링크 만들기</Button></div>}
      {joins ? <section className={s.section}><ul className={s.rows}><JoinRow clubId={id} count={joins} grade={found.grade} /></ul></section> : null}
      {dialog}
    </div>
  );
}
