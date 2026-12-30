"use client";

import s from "@/app/(app)/invite/invite.module.css";
import { Button } from "@/components/Button";
import { QrCode } from "@/components/friend/QrCode";
import { StateScreen } from "@/components/state/StateScreen";
import { getInvite } from "@/lib/api";
import { inviteAbout } from "@/lib/invite";
import { share } from "@/lib/share";
import { toast, toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

/** 내 초대 링크와 코드, 가입한 친구 수와 받은 크레딧. 누가 가입했는지는 보이지 않는다 */
export default function MyInvitePage() {
  const { value: invite, error } = useLoad(getInvite);
  if (error) return <StateScreen tabs art="gone" title="초대 링크를 불러오지 못했어요" desc={error} main={<Button variant="main" onClick={() => location.reload()}>다시 시도하기</Button>} />;
  if (!invite) return null;
  const { code, path, friends, received } = invite;
  const copy = () => void navigator.clipboard.writeText(code).then(() => toast("초대 코드를 복사했어요"), () => toastError("코드를 복사하지 못했어요. 다시 시도해 주세요."));
  return (
    <div className={s.page}>
      <h1>친구 초대하기</h1>
      <p className={s.about}>{inviteAbout(invite)}</p>
      <dl className={s.nums}>
        <div><dt>가입한 친구</dt><dd>{friends.toLocaleString("ko-KR")}명</dd></div>
        <div><dt>받은 크레딧</dt><dd>{received.toLocaleString("ko-KR")}</dd></div>
      </dl>
      <div className={s.share}>
        <QrCode className={s.qr} path={path} label="친구가 찍을 초대 QR" />
        <p className={s.code}><small>초대 코드</small><b>{code}</b></p>
        <Button variant="main" onClick={() => void share(location.origin + path, "지금은 공유하지 못했어요. 코드를 복사해서 보내 주세요.", `세종캠퍼스에 초대할게요. 초대 코드: ${code}`)}>링크 공유하기</Button>
        <Button onClick={copy}>코드 복사하기</Button>
      </div>
      <p className={`${s.about} ${s.note}`}>한 번이라도 가입했던 친구는 초대로 세지 않아요.</p>
    </div>
  );
}
