"use client";

import Link from "next/link";
import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import { Cover } from "@/components/emoticon/Cover";
import s from "@/components/emoticon/emoticon.module.css";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getEmoticonApplications, takeDownEmoticonPack, type MyEmoticonPack } from "@/lib/api";
import { attempt } from "@/lib/community";
import { EMOTICONS, STATUS_LABELS } from "@/lib/emoticon";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

const isOpen = ({ status }: MyEmoticonPack) => status === "APPROVED";
const isWaiting = ({ status }: MyEmoticonPack) => status === "PENDING" || status === "REJECTED";

/** 내가 만들어 신청한 묶음 */
export default function EmoticonApplicationsPage() {
  const { value: packs, error, retry } = useLoad(getEmoticonApplications), [asking, setAsking] = useState<MyEmoticonPack | null>(null), [busy, setBusy] = useState(false);
  if (error) return <LoadFailed title="내가 만든 이모티콘을 불러오지 못했어요" desc={error} />;
  async function takeDown(pack: MyEmoticonPack) {
    setBusy(true);
    if (await attempt(() => takeDownEmoticonPack(pack.id))) { setAsking(null); toast(isOpen(pack) ? "이모티콘을 내렸어요" : "신청을 지웠어요", "undone"); retry(); }
    setBusy(false);
  }
  return (
    <div className={`${s.page} ${s.narrow}`}>
      <BackLink className={`${c.back} hit`} home={EMOTICONS} />
      <header className={c.head}><h1>내가 만든 이모티콘</h1><Link href={`${EMOTICONS}/new`} className={c.write}><Icon name="pen" size={20} />이모티콘 만들기</Link></header>
      {!packs ? <Waiting><ul className={s.rows}>{THREE.map((i) => <li key={i}><Skeleton w="64px" h="64px" radius="16" /><strong><Skeleton w="50%" /></strong></li>)}</ul></Waiting>
        : !packs.length ? <p className={c.none}>직접 그린 그림을 이모티콘으로 올려 보세요.</p> : (
          <ul className={s.rows}>
            {packs.map((it) => (
              <li key={it.id}>
                <Cover url={it.emoticons[0]?.url} />
                <div>
                  <strong>{isOpen(it) ? <Link href={`${EMOTICONS}/${it.id}`}>{it.name}</Link> : it.name}</strong>
                  <p>{STATUS_LABELS[it.status]}{isWaiting(it) ? "" : ` · ${it.receivedCount.toLocaleString("ko-KR")}명이 받았어요`}</p>
                  {it.rejectReason ? <p data-reason>이유: {it.rejectReason}</p> : null}
                </div>
                {isOpen(it) || isWaiting(it) ? (
                  <div className={s.acts}>
                    {isWaiting(it) ? <Link href={`${EMOTICONS}/applications/${it.id}/edit`} className={ui.btn} aria-label={`${it.name} 고치기`}>고치기</Link> : null}
                    <Button aria-label={`${it.name} ${isOpen(it) ? "내리기" : "신청 지우기"}`} onClick={() => setAsking(it)}>{isOpen(it) ? "내리기" : "신청 지우기"}</Button>
                  </div>
                ) : null}
              </li>
            ))}
          </ul>
        )}
      <Dialog open={!!asking} onClose={() => setAsking(null)} title={asking && isOpen(asking) ? "이 이모티콘을 내릴까요?" : "신청을 지울까요?"} actions={<><Button onClick={() => setAsking(null)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => { if (asking) void takeDown(asking); }}>{asking && isOpen(asking) ? "내리기" : "지우기"}</Button></>}>
        {asking && isOpen(asking) ? "새로 받을 수 없게 돼요. 이미 받은 학생은 계속 쓸 수 있어요. 다시 올리려면 새로 신청해 주세요." : "올린 그림도 함께 지워요. 되돌릴 수 없어요."}
      </Dialog>
    </div>
  );
}
