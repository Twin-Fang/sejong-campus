"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useCallback, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import s from "@/components/friend/friend.module.css";
import { Icon } from "@/components/Icon";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";
import { getMeetInvitation, joinMeet } from "@/lib/api";
import { attempt } from "@/lib/community";
import { MEETS } from "@/lib/meet";
import { useLoad } from "@/lib/useLoad";

/** 초대 링크를 연 화면. 이미 들어가 있으면 바로 약속을 연다 */
export default function JoinMeetPage() {
  const router = useRouter(), code = useSearchParams().get("code") ?? "";
  const { value: found, error } = useLoad(useCallback(() => getMeetInvitation(code), [code])), [busy, setBusy] = useState(false);
  const meetId = found?.meetId;
  useEffect(() => { if (meetId) router.replace(`${MEETS}/${meetId}`); }, [meetId, router]);
  if (error) return <StateScreen tabs art="gone" title="약속에 들어가지 못했어요" desc={error} main={<Link href={MEETS} className={`${ui.btn} ${ui.main}`}>약속 보기</Link>} />;
  if (!found || meetId) return null;
  async function join() {
    setBusy(true);
    if (!await attempt(async () => router.replace(`${MEETS}/${(await joinMeet(code)).id}`))) setBusy(false);
  }
  return (
    <div className={s.ask}>
      <Icon name="calendar" size={56} />
      <h1>{found.name}에 함께할까요?</h1>
      <p>{found.creatorName} 님이 만들었고 {found.participantCount}명이 있어요. 들어가면 내 이름과 프로필 사진이나 캐릭터, 내가 고른 시간이 보여요.</p>
      <Button variant="main" disabled={busy} onClick={() => void join()}>약속에 들어가기</Button>
      <Link href={MEETS} className={`${ui.btn} ${ui.link}`}>들어가지 않고 나가기</Link>
    </div>
  );
}
