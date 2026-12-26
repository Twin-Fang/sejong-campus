"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useCallback, useState } from "react";
import { Button } from "@/components/Button";
import f from "@/components/friend/friend.module.css";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";
import { ApiError, cancelJoin, getClubInvitation, getMyJoin, requestJoin, requestJoinAgain, type ClubInvitation } from "@/lib/api";
import { turnTime } from "@/lib/club";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { whenLabel } from "@/lib/when";
import { ClubLogo } from "../ClubLogo";
import s from "../clubs.module.css";
import { useConfirm } from "../useConfirm";

const CLOSED = "지금은 가입 신청을 받지 않아요";

/** 초대 링크(code)를 열거나, 내 신청의 결과 알림(club)에서 연 화면 */
export default function JoinClubPage() {
  const params = useSearchParams(), code = params.get("code") ?? "", clubId = params.get("club");
  const { value, error, failure } = useLoad(useCallback(() => (clubId ? getMyJoin(clubId) : getClubInvitation(code)), [code, clubId]));
  const [changed, setChanged] = useState<ClubInvitation | null>(null), [again, setAgain] = useState(false), [busy, setBusy] = useState(false), { ask, dialog } = useConfirm();
  const club = changed ?? value;
  if (error) {
    const ended = failure instanceof ApiError && failure.status === 410;
    return <StateScreen tabs art="gone" title={ended ? "지금은 쓸 수 없는 초대 링크예요" : "초대받은 동아리를 불러오지 못했어요"} desc={ended ? "동아리 운영진에게 새 링크를 받아 주세요." : error} main={<Link href="/clubs" className={`${ui.btn} ${ui.main}`}>동아리 둘러보기</Link>} />;
  }
  if (!club) return null;
  const { name, joined, accepting, opensAt, request } = club, home = `/clubs/${club.clubId}`;
  async function apply() {
    setBusy(true);
    if (await attempt(async () => setChanged(await (clubId ? requestJoinAgain(clubId) : requestJoin(code))))) { setAgain(false); toast("가입을 신청했어요"); }
    setBusy(false);
  }
  const cancel = () => ask({
    title: "가입 신청을 취소할까요?", desc: "초대 링크를 다시 열면 신청할 수 있어요.", label: "신청 취소하기",
    run: () => attempt(async () => { await cancelJoin(club.clubId); setChanged({ ...club, request: null }); toast("신청을 취소했어요"); }),
  });
  return (
    <div className={f.ask}>
      <ClubLogo name={name} logo={club.logo} large />
      {joined ? (
        <><h1>이미 {name} 부원이에요</h1><p>동아리에서 공지와 행사를 확인해 보세요.</p><Link href={home} className={`${ui.btn} ${ui.main}`}>동아리로 가기</Link></>
      ) : request?.status === "PENDING" ? (
        <>
          <h1>승인을 기다리고 있어요</h1>
          <p>{name}에서 승인하면 알림을 보내 드릴게요.<br />{whenLabel(request.requestedAt)}에 신청했어요</p>
          <Link href="/clubs/mine" className={`${ui.btn} ${s.whole}`}>내 동아리 보기</Link>
          <Button variant="link" onClick={cancel}>신청 취소하기</Button>
        </>
      ) : request && !again ? (
        <>
          <h1>이번에는 함께하지 못했어요</h1>
          <p className={s.reason}>{request.rejectReason}</p>
          <p>{accepting ? "마음이 그대로라면 다시 신청할 수 있어요." : `${CLOSED}. ${opensAt ? `${turnTime(opensAt)}부터` : "다시 받기 시작하면"} 신청할 수 있어요.`}</p>
          {accepting ? <Button variant="main" onClick={() => setAgain(true)}>다시 신청하기</Button> : null}
          <Link href="/clubs" className={`${ui.btn} ${s.whole}`}>다른 동아리 둘러보기</Link>
        </>
      ) : accepting && (request || code) ? (
        <>
          <h1>{name}에 가입을 신청할까요?</h1>
          <p>회장이나 부회장이 승인하면 부원이 돼요.</p>
          <Button variant="main" disabled={busy} onClick={() => void apply()}>가입 신청하기</Button>
          <Link href="/clubs" className={`${ui.btn} ${ui.link}`}>신청하지 않고 나가기</Link>
          <ul className={`${s.keep} ${s.about}`}><li>신청하면 운영진에게 이름, 학번, 학과가 보여요.</li><li>부원이 되면 다른 부원에게 입학 연도, 학과, 이름이 보여요.</li></ul>
        </>
      ) : accepting ? (
        <><h1>신청을 취소했어요</h1><p>초대 링크를 다시 열면 신청할 수 있어요.</p><Link href="/clubs/mine" className={`${ui.btn} ${s.whole}`}>내 동아리 보기</Link></>
      ) : (
        <><h1>{CLOSED}</h1><p>{opensAt ? `${turnTime(opensAt)}부터` : "다시 받기 시작하면"} 같은 링크로 신청할 수 있어요.</p><Link href={home} className={`${ui.btn} ${s.whole}`}>{name} 보기</Link></>
      )}
      {dialog}
    </div>
  );
}
