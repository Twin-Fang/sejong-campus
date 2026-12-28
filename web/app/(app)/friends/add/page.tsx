"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useCallback, useState } from "react";
import { Button } from "@/components/Button";
import { Face } from "@/components/Face";
import { aboutPerson } from "@/components/friend/PersonRow";
import s from "@/components/friend/friend.module.css";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";
import { addFriendByCode, getFriendCodeOwner } from "@/lib/api";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

/** 친구의 QR을 찍어 연 화면. 누구인지 확인하고 친구가 된다 */
export default function AddFriendPage() {
  const router = useRouter(), code = useSearchParams().get("code") ?? "";
  const { value: owner, error } = useLoad(useCallback(() => getFriendCodeOwner(code), [code])), [busy, setBusy] = useState(false);
  if (error) return <StateScreen tabs art="gone" title="친구를 추가하지 못했어요" desc={error} main={<Link href="/friends" className={`${ui.btn} ${ui.main}`}>친구 보기</Link>} />;
  if (!owner) return null;
  async function add() {
    setBusy(true);
    if (await attempt(() => addFriendByCode(code))) { toast(`${owner!.name} 님과 친구가 됐어요`); router.replace("/friends"); }
    else setBusy(false);
  }
  const friend = owner.relation === "FRIEND";
  return (
    <div className={s.ask}>
      <Face code={owner.avatar} photo={owner.photoUrl} size={96} />
      <h1>{friend ? `${owner.name} 님과 이미 친구예요` : `${owner.name} 님과 친구가 될까요?`}</h1>
      <p>{aboutPerson(owner)}</p>
      {friend ? <Link href="/friends" className={ui.btn}>친구 보기</Link> : <><Button variant="main" disabled={busy} onClick={() => void add()}>친구 되기</Button><Link href="/" className={`${ui.btn} ${ui.link}`}>추가하지 않고 나가기</Link></>}
    </div>
  );
}
