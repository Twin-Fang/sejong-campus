"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useCallback, useState } from "react";
import { Button } from "@/components/Button";
import f from "@/components/friend/friend.module.css";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";
import { getClubInvitation, joinClub } from "@/lib/api";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { ClubLogo } from "../ClubLogo";

/** 초대 링크를 연 화면 */
export default function JoinClubPage() {
  const router = useRouter(), code = useSearchParams().get("code") ?? "";
  const { value: club, error } = useLoad(useCallback(() => getClubInvitation(code), [code])), [busy, setBusy] = useState(false);
  if (error) return <StateScreen tabs art="gone" title="동아리에 들어가지 못했어요" desc={error} main={<Link href="/clubs" className={`${ui.btn} ${ui.main}`}>동아리 둘러보기</Link>} />;
  if (!club) return null;
  async function join() {
    setBusy(true);
    const ok = await attempt(async () => {
      const { id } = await joinClub(code);
      toast("부원이 됐어요");
      router.replace(`/clubs/${id}`);
    });
    if (!ok) setBusy(false);
  }
  return (
    <div className={f.ask}>
      <ClubLogo name={club.name} logo={club.logo} large />
      {club.joined ? (
        <><h1>이미 {club.name} 부원이에요</h1><p>동아리에서 공지와 행사를 확인해 보세요.</p><Link href={`/clubs/${club.clubId}`} className={`${ui.btn} ${ui.main}`}>동아리 보기</Link></>
      ) : (
        <>
          <h1>{club.name}에 들어갈까요?</h1>
          <p>바로 부원이 돼요. 부원에게는 입학 연도, 학과, 이름이 보이고, 운영진에게는 학번도 보여요.</p>
          <Button variant="main" disabled={busy} onClick={() => void join()}>부원으로 들어가기</Button>
          <Link href="/clubs" className={`${ui.btn} ${ui.link}`}>들어가지 않고 나가기</Link>
        </>
      )}
    </div>
  );
}
