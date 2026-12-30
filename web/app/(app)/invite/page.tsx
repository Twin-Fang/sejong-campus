"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useCallback, useEffect } from "react";
import { Button } from "@/components/Button";
import f from "@/components/friend/friend.module.css";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";
import { checkInviteCode } from "@/lib/api";
import { keepInviteCode } from "@/lib/invite";
import { useMaybeMe } from "@/lib/me";
import { setReturnPath } from "@/lib/returnPath";
import { useLoad } from "@/lib/useLoad";
import s from "./invite.module.css";

/** 친구가 보낸 초대 링크를 연 화면. 가입할 때 코드를 다시 적지 않게 들고 간다 */
export default function InvitePage() {
  const router = useRouter(), me = useMaybeMe(), code = useSearchParams().get("code") ?? "";
  const { value, error } = useLoad(useCallback(() => checkInviteCode(code), [code]));
  const valid = value?.valid;
  useEffect(() => { if (valid) keepInviteCode(code); }, [valid, code]);
  // 가입을 마치면 이 화면으로 돌아오지 않고 홈으로 간다
  const join = () => { setReturnPath("/"); router.push("/login"); };

  if (me) {
    return (
      <div className={f.ask}>
        <h1>이미 가입했어요</h1>
        <p>초대 코드는 처음 가입할 때만 쓸 수 있어요.</p>
        <Link href="/me/invite" className={`${ui.btn} ${ui.main}`}>나도 친구 초대하기</Link>
      </div>
    );
  }
  if (error) return <StateScreen tabs art="gone" title="초대를 불러오지 못했어요" desc={error} main={<Button variant="main" onClick={() => location.reload()}>다시 시도하기</Button>} />;
  if (!value) return null;
  if (!value.valid) return <StateScreen tabs art="gone" title="초대 코드가 달라요" desc="친구에게 링크를 다시 받아 주세요." main={<Button variant="main" onClick={join}>초대 없이 가입하기</Button>} />;
  return (
    <div className={f.ask}>
      <h1>친구가 세종캠퍼스에 초대했어요</h1>
      <p>{value.amount ? `처음 가입하면 ${value.amount.toLocaleString("ko-KR")}크레딧을 바로 받아요.` : "공지부터 수업, 동아리, 장터까지 한곳에서 봐요."}</p>
      <p className={s.code}><small>초대 코드</small><b>{code.toUpperCase()}</b></p>
      <Button variant="main" onClick={join}>가입하기</Button>
      <p className={s.note}>앱을 새로 설치해서 가입하면 이 코드를 직접 넣어 주세요.</p>
    </div>
  );
}
