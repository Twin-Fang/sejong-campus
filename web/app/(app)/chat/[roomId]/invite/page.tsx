"use client";

import { useRouter } from "next/navigation";
import { use, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import { PeoplePicker } from "@/components/friend/PeoplePicker";
import { QrCode } from "@/components/friend/QrCode";
import s from "@/components/friend/friend.module.css";
import { LoadFailed } from "@/components/state/AppStates";
import { getTeamInviteLink, inviteToTeam, renewTeamInviteLink, type TeamCandidate, type TeamInviteLink } from "@/lib/api";
import { CHAT } from "@/lib/chat";
import { attempt } from "@/lib/community";
import { toast, toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

/** 팀 채팅방에 초대하기. 링크와 QR을 보여 주고, 친구와 과목 채팅방의 학생은 골라서 바로 부른다 */
export default function InvitePage({ params }: { params: Promise<{ roomId: string }> }) {
  const { roomId } = use(params), router = useRouter(), { value, error } = useLoad(useCallback(() => getTeamInviteLink(roomId), [roomId]));
  const [renewed, setRenewed] = useState<TeamInviteLink | null>(null), [asking, setAsking] = useState(false), [busy, setBusy] = useState(false), [picked, setPicked] = useState<TeamCandidate[]>([]);
  const link = renewed ?? value, room = `${CHAT}/${roomId}`;
  if (error) return <LoadFailed title="초대 링크를 불러오지 못했어요" desc={error} />;
  if (!link) return null;
  const copy = () => navigator.clipboard.writeText(location.origin + link.path).then(() => toast("초대 링크를 복사했어요"), () => toastError("링크를 복사하지 못했어요. 다시 시도해 주세요."));
  async function run(action: () => Promise<unknown>) {
    setBusy(true);
    const ok = await attempt(action);
    setBusy(false);
    return ok;
  }
  async function renew() {
    if (await run(async () => setRenewed(await renewTeamInviteLink(roomId)))) toast("새 링크로 바꿨어요");
    setAsking(false);
  }
  async function invite() {
    if (await run(() => inviteToTeam(roomId, picked.map((it) => it.memberId)))) { toast(`${picked.length}명을 불렀어요`); router.push(room); }
  }
  return (
    <div className={`${s.page} ${s.narrow}`}>
      <BackLink className={`${c.back} hit`} home={room} />
      <h1>초대하기</h1>
      <section className={s.invite} aria-label="QR과 링크">
        <QrCode className={s.qr} path={link.path} label="채팅방에 들어오는 QR" />
        <p className={s.about}>링크를 가진 세종대 학생이 들어올 수 있어요.</p>
        <Button variant="main" onClick={() => void copy()}>초대 링크 복사하기</Button>
        {link.renewable ? <Button variant="link" onClick={() => setAsking(true)}>새 링크로 바꾸기</Button> : null}
      </section>
      <section className={s.part} style={{ marginTop: 36 }}>
        <h2>친구와 과목 학생 부르기</h2>
        <PeoplePicker roomId={roomId} picked={picked} onChange={setPicked}>{picked.length ? <Button variant="main" disabled={busy} onClick={() => void invite()}>{picked.length}명 부르기</Button> : null}</PeoplePicker>
      </section>
      <Dialog open={asking} onClose={() => setAsking(false)} title="새 링크로 바꿀까요?" actions={<><Button onClick={() => setAsking(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void renew()}>링크 바꾸기</Button></>}>
        전에 보낸 링크로는 들어올 수 없어요.
      </Dialog>
    </div>
  );
}
