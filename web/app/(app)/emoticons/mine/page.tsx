"use client";

import Link from "next/link";
import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import { Cover } from "@/components/emoticon/Cover";
import s from "@/components/emoticon/emoticon.module.css";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { getMyEmoticonPacks, putEmoticonOrder, removeEmoticonPack, type EmoticonPack } from "@/lib/api";
import { attempt } from "@/lib/community";
import { EMOTICONS } from "@/lib/emoticon";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

/** 채팅에서 쓰는 묶음. 기본 묶음은 늘 앞에 있고, 받은 묶음은 순서를 바꾸거나 뺀다 */
export default function MyEmoticonsPage() {
  const { value, error } = useLoad(getMyEmoticonPacks), [changed, setChanged] = useState<EmoticonPack[] | null>(null);
  const [asking, setAsking] = useState<EmoticonPack | null>(null), [busy, setBusy] = useState(false);
  if (error) return <LoadFailed title="내 이모티콘을 불러오지 못했어요" desc={error} />;
  const packs = changed ?? value, defaults = packs?.filter((it) => it.defaultPack) ?? [], received = packs?.filter((it) => !it.defaultPack) ?? [];
  async function save(next: EmoticonPack[], action: () => Promise<unknown>) {
    setBusy(true);
    const ok = await attempt(action);
    if (ok) setChanged([...defaults, ...next]);
    setBusy(false);
    return ok;
  }
  function move(from: number, to: number) {
    const next = [...received];
    next.splice(to, 0, ...next.splice(from, 1));
    void save(next, () => putEmoticonOrder(next.map((it) => it.id)));
  }
  async function remove(pack: EmoticonPack) {
    if (await save(received.filter((it) => it.id !== pack.id), () => removeEmoticonPack(pack.id))) { setAsking(null); toast("이모티콘을 뺐어요", "undone"); }
  }
  return (
    <div className={`${s.page} ${s.narrow}`}>
      <BackLink className={`${c.back} hit`} home={EMOTICONS} />
      <header className={c.head}><h1>내 이모티콘</h1><Link href={`${EMOTICONS}/applications`} className={s.link}>내가 만든 이모티콘</Link></header>
      <p className={s.about}>채팅에서 이 순서대로 보여요.</p>
      {!packs ? <Waiting><ul className={s.rows}>{THREE.map((i) => <li key={i}><Skeleton w="64px" h="64px" radius="16" /><strong><Skeleton w="50%" /></strong></li>)}</ul></Waiting> : (
        <ul className={s.rows}>
          {defaults.map((it) => <li key={it.id}><Cover url={it.emoticons[0]?.url} /><div><strong><Link href={`${EMOTICONS}/${it.id}`}>{it.name}</Link></strong><p>기본 이모티콘</p></div></li>)}
          {received.map((it, i) => (
            <li key={it.id}>
              <Cover url={it.emoticons[0]?.url} />
              <div><strong><Link href={`${EMOTICONS}/${it.id}`}>{it.name}</Link></strong><p>{it.maker}</p></div>
              <div className={s.acts}>
                <Button aria-label={`${it.name} 위로 옮기기`} disabled={busy || !i} onClick={() => move(i, i - 1)}>위로</Button>
                <Button aria-label={`${it.name} 아래로 옮기기`} disabled={busy || i === received.length - 1} onClick={() => move(i, i + 1)}>아래로</Button>
                <Button aria-label={`${it.name} 빼기`} disabled={busy} onClick={() => setAsking(it)}>빼기</Button>
              </div>
            </li>
          ))}
        </ul>
      )}
      {packs && !received.length ? <p className={c.none}>마음에 드는 이모티콘을 받아 보세요. <Link href={EMOTICONS}>이모티콘 받기</Link></p> : null}
      <Dialog open={!!asking} onClose={() => setAsking(null)} title={`${asking?.name ?? ""} 이모티콘을 뺄까요?`} actions={<><Button onClick={() => setAsking(null)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => { if (asking) void remove(asking); }}>빼기</Button></>}>
        {asking?.receivable ? "이미 보낸 이모티콘은 그대로 보여요. 언제든 다시 받을 수 있어요." : "내려간 이모티콘이라 빼면 다시 받을 수 없어요. 이미 보낸 이모티콘은 그대로 보여요."}
      </Dialog>
    </div>
  );
}
