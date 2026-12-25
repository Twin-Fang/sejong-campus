"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useCallback, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import s from "@/components/friend/friend.module.css";
import { Icon } from "@/components/Icon";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";
import { getTeamInvitation, joinTeam } from "@/lib/api";
import { CHAT } from "@/lib/chat";
import { attempt } from "@/lib/community";
import { useLoad } from "@/lib/useLoad";

/** 초대 링크를 연 화면. 이미 들어가 있으면 바로 방을 연다 */
export default function JoinTeamPage() {
  const router = useRouter(), code = useSearchParams().get("code") ?? "";
  const { value: found, error } = useLoad(useCallback(() => getTeamInvitation(code), [code])), [busy, setBusy] = useState(false);
  const roomId = found?.roomId;
  useEffect(() => { if (roomId) router.replace(`${CHAT}/${roomId}`); }, [roomId, router]);
  if (error) return <StateScreen tabs art="gone" title="채팅방에 들어가지 못했어요" desc={error} main={<Link href={CHAT} className={`${ui.btn} ${ui.main}`}>채팅 보기</Link>} />;
  if (!found || roomId) return null;
  async function join() {
    setBusy(true);
    if (!await attempt(async () => router.replace(`${CHAT}/${(await joinTeam(code)).id}`))) setBusy(false);
  }
  return (
    <div className={s.ask}>
      <Icon name="people" size={56} />
      <h1>{found.name}에 들어갈까요?</h1>
      <p>{found.memberCount}명이 함께 있어요. 들어가면 내 이름과 학과가 보여요.</p>
      <Button variant="main" disabled={busy} onClick={() => void join()}>채팅방 들어가기</Button>
      <Link href="/" className={`${ui.btn} ${ui.link}`}>들어가지 않고 나가기</Link>
    </div>
  );
}
