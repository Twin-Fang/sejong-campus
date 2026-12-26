"use client";

import { use } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { copyInvite } from "@/components/meet/copyInvite";
import { clubApi } from "@/lib/api";
import { toast } from "@/lib/toast";
import s from "../../../clubs.module.css";
import { ClubFailed } from "../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../ClubSkeleton";
import { useConfirm } from "../../../useConfirm";
import { useMemberPage } from "../../../useMemberPage";

/** 로그인한 학생이 바로 부원이 되는 링크 */
export default function InvitePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { found, failure, busy, run } = useMemberPage(id, clubApi.getInvite), { ask, dialog } = useConfirm();
  if (failure) return <ClubFailed failure={failure} what="초대 링크를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { path } = found.data;
  const create = async (done: string) => { if (await run(() => clubApi.createInvite(id))) toast(done); };
  const renew = () => ask({ title: "링크를 새로 만들까요?", desc: "지금 링크로는 더 들어올 수 없어요. 새 링크를 다시 보내 주세요.", label: "새로 만들기", run: () => create("새 링크를 만들었어요") });
  const turnOff = () => ask({ title: "초대 링크를 끌까요?", desc: "지금 링크로는 더 들어올 수 없어요. 이미 들어온 부원은 그대로예요.", label: "끄기", run: async () => { if (await run(() => clubApi.deleteInvite(id))) toast("초대 링크를 껐어요"); } });
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={`/clubs/${id}/manage`} />
      <h1>초대 링크</h1>
      <p className={s.note}>링크를 연 학생은 로그인하고 바로 부원이 돼요. 함께할 사람에게만 보내 주세요.</p>
      {path ? (
        <>
          <p className={s.link}>{location.origin + path}</p>
          <div className={s.pair}>
            <Button variant="danger" onClick={() => copyInvite({ invitePath: path })}>링크 복사하기</Button>
            {/* 공유 창을 닫으면 오류가 나므로 실패를 알리지 않는다 */}
            {"share" in navigator ? <Button onClick={() => void navigator.share({ url: location.origin + path }).catch(() => {})}>공유하기</Button> : null}
          </div>
          <div className={s.acts}><Button disabled={busy} onClick={renew}>새로 만들기</Button><Button disabled={busy} onClick={turnOff}>끄기</Button></div>
        </>
      ) : <div className={s.acts}><Button variant="main" disabled={busy} onClick={() => void create("초대 링크를 켰어요")}>초대 링크 켜기</Button></div>}
      {dialog}
    </div>
  );
}
