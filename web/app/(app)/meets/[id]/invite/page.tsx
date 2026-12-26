"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { use, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { PeoplePicker } from "@/components/friend/PeoplePicker";
import { QrCode } from "@/components/friend/QrCode";
import s from "@/components/friend/friend.module.css";
import { copyInvite } from "@/components/meet/copyInvite";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, getChatRooms, getMeet, inviteToMeet, sendChatMessage, type ChatRoom, type TeamCandidate } from "@/lib/api";
import { attempt } from "@/lib/community";
import { inviteText, MEETS } from "@/lib/meet";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

const getTeams = () => Promise.all([getChatRooms("TEAM"), getChatRooms("GATHER")]).then((pages) => pages.flatMap(({ content }) => content).filter((it) => !it.closed));

/** 약속에 초대하기. 링크와 QR, 팀과 같이 하기의 채팅방에 링크 보내기, 친구와 채팅방 학생 부르기. 팀 채팅방에서 만들러 왔으면(room) 그 방을 먼저 보인다 */
export default function InviteMeetPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), router = useRouter(), room = useSearchParams().get("room"), home = `${MEETS}/${id}`;
  const { value: meet, error, failure } = useLoad(useCallback(() => getMeet(id), [id])), teams = useLoad(getTeams);
  const [choosing, setChoosing] = useState(false), [busy, setBusy] = useState(false), [picked, setPicked] = useState<TeamCandidate[]>([]);
  if (failure instanceof ApiError && (failure.status === 404 || failure.status === 400)) return <Missing title="약속을 찾지 못했어요" />;
  if (error) return <LoadFailed title="약속을 불러오지 못했어요" desc={error} />;
  if (!meet) return null;
  const from = teams.value?.find((it) => it.id === room);
  async function run(action: () => Promise<unknown>, done: string) {
    setBusy(true);
    const ok = await attempt(action);
    setBusy(false);
    if (ok) toast(done);
    return ok;
  }
  async function post({ id: roomId, title }: ChatRoom) {
    if (await run(() => sendChatMessage(roomId, { clientMessageId: crypto.randomUUID(), content: inviteText(meet!), fileIds: [], documentIds: [] }), `${title}에 링크를 보냈어요`)) setChoosing(false);
  }
  async function invite() {
    if (await run(() => inviteToMeet(id, picked.map((it) => it.memberId)), `${picked.length}명을 불렀어요`)) router.push(home);
  }
  return (
    <div className={`${s.page} ${s.narrow}`}>
      <BackLink className={`${c.back} hit`} home={home} />
      <h1>{meet.name}에 초대하기</h1>
      <section className={s.invite} aria-label="QR과 링크">
        <QrCode className={s.qr} path={meet.invitePath} label="약속에 들어오는 QR" />
        <p className={s.about}>링크를 가진 세종대 학생이 들어올 수 있어요.</p>
        <Button variant="main" onClick={() => copyInvite(meet)}>초대 링크 복사하기</Button>
        {from ? <Button style={{ marginTop: 8 }} disabled={busy} onClick={() => void post(from)}>{from.title}에 링크 보내기</Button>
          : teams.value?.length ? <Button style={{ marginTop: 8 }} onClick={() => setChoosing(true)}>채팅방에 링크 보내기</Button> : null}
        <Link href={home} className={`${ui.btn} ${ui.link}`}>{meet.participants.some((it) => it.me && it.responded) ? "약속 보기" : "내 시간 고르러 가기"}</Link>
      </section>
      <section className={s.part} style={{ marginTop: 36 }}>
        <h2>함께할 학생 부르기</h2>
        <PeoplePicker meetId={id} picked={picked} onChange={setPicked}>{picked.length ? <Button variant="main" disabled={busy} onClick={() => void invite()}>{picked.length}명 부르기</Button> : null}</PeoplePicker>
      </section>
      {choosing ? <Sheet title="어느 채팅방에 보낼까요?" onClose={() => setChoosing(false)}>{teams.value?.map((it) => <button key={it.id} type="button" disabled={busy} onClick={() => void post(it)}>{it.title}<small>{it.memberCount}명</small></button>)}</Sheet> : null}
    </div>
  );
}
