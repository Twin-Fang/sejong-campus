"use client";

/* eslint-disable @next/next/no-img-element -- 파일 서버가 주는 그림이라 Next 이미지 서버를 거치지 않는다 */
import Link from "next/link";
import { use, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { PostSkeleton } from "@/components/community/PostSkeleton";
import s from "@/components/emoticon/emoticon.module.css";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";
import { ApiError, getEmoticonPack, receiveEmoticonPack } from "@/lib/api";
import { attempt } from "@/lib/community";
import { EMOTICONS } from "@/lib/emoticon";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

export default function EmoticonPackPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const { value: pack, error, failure } = useLoad(useCallback(() => getEmoticonPack(id), [id])), [received, setReceived] = useState(false), [busy, setBusy] = useState(false);
  if (failure instanceof ApiError && failure.status === 410) return <StateScreen tabs art="gone" title="내려간 이모티콘이에요" desc="이미 받은 학생만 쓸 수 있어요." main={<Link href={EMOTICONS} className={`${ui.btn} ${ui.main}`}>다른 이모티콘 보기</Link>} />;
  if (failure instanceof ApiError && (failure.status === 404 || failure.status === 400)) return <Missing title="이모티콘을 찾지 못했어요" />;
  if (error) return <LoadFailed title="이모티콘을 불러오지 못했어요" desc={error} />;
  if (!pack) return <PostSkeleton facts={1} />;
  const mine = pack.received || received;
  async function receive() {
    setBusy(true);
    if (await attempt(() => receiveEmoticonPack(id))) { setReceived(true); toast("이모티콘을 받았어요. 채팅에서 보낼 수 있어요."); }
    setBusy(false);
  }
  return (
    <div className={`${s.page} ${s.narrow}`}>
      <BackLink className={`${c.back} hit`} home={EMOTICONS} />
      <h1>{pack.name}</h1>
      <p className={s.maker}>{pack.maker}</p>
      <p className={s.summary}>{pack.summary}</p>
      <ul className={s.pictures}>{pack.emoticons.map((it) => <li key={it.id}><img src={it.url} alt={it.name} width={150} height={150} /></li>)}</ul>
      <div className={s.dock}>
        {pack.defaultPack ? <p>받지 않아도 채팅에서 바로 쓸 수 있어요.</p>
          : !pack.receivable ? <p>내려간 이모티콘이에요. 이미 받아서 계속 쓸 수 있어요.</p>
          : <Button variant="main" disabled={busy || mine} onClick={() => void receive()}>{mine ? "받았어요" : "받기"}</Button>}
      </div>
    </div>
  );
}
