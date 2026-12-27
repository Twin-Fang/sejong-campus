"use client";

/* eslint-disable @next/next/no-img-element -- 파일 서버가 주는 그림이라 Next 이미지 서버를 거치지 않는다 */
import Link from "next/link";
import { useState } from "react";
import { Icon } from "@/components/Icon";
import { SectionFailed } from "@/components/state/AppStates";
import { getMyEmoticonPacks, type Emoticon } from "@/lib/api";
import { EMOTICONS, getRecent } from "@/lib/emoticon";
import { useMe } from "@/lib/me";
import { useLoad } from "@/lib/useLoad";
import s from "./emoticon.module.css";

const RECENT = "recent";

/** 채팅 입력칸 아래에서 이모티콘을 고르는 곳. 처음에는 최근에 보낸 것을, 없으면 첫 묶음을 보인다 */
export function Picker({ picked, onPick }: { picked: Emoticon | null; onPick: (emoticon: Emoticon) => void }) {
  const me = useMe(), { value: packs, error, retry } = useLoad(getMyEmoticonPacks), [chosen, setChosen] = useState<string | null>(null);
  // 최근 목록에 있어도 지금은 쓸 수 없는 것은 뺀다. 보낼 때마다 순서가 바뀌면 누르려던 자리가 달라지므로 열 때 한 번만 읽는다
  const [recentIds] = useState(() => getRecent(me.id));
  const all = packs?.flatMap((it) => it.emoticons) ?? [], recent = recentIds.flatMap((id) => all.find((it) => it.id === id) ?? []);
  const tab = chosen ?? (recent.length ? RECENT : packs?.[0]?.id ?? RECENT), shown = tab === RECENT ? recent : packs?.find((it) => it.id === tab)?.emoticons ?? [];
  return (
    <section className={s.picker} aria-label="이모티콘 고르기">
      <div className={s.tabs}>
        <button type="button" aria-label="최근에 보낸 이모티콘" aria-pressed={tab === RECENT} onClick={() => setChosen(RECENT)}><Icon name="clock" /></button>
        {packs?.map((it) => <button key={it.id} type="button" aria-label={it.name} aria-pressed={tab === it.id} onClick={() => setChosen(it.id)}><img src={it.emoticons[0]?.url} alt="" width={32} height={32} /></button>)}
        <Link href={EMOTICONS}><Icon name="plus" size={20} />이모티콘 받기</Link>
      </div>
      {error ? <SectionFailed className={s.note} message={`이모티콘을 불러오지 못했어요. ${error}`} onRetry={retry} />
        : !packs ? <p className={s.note} role="status">불러오고 있어요</p>
        : shown.length ? <ul className={s.grid}>{shown.map((it) => <li key={it.id}><button type="button" aria-label={it.name} aria-pressed={picked?.id === it.id} onClick={() => onPick(it)}><img src={it.url} alt="" width={76} height={76} /></button></li>)}</ul>
        : <p className={s.note}>이모티콘을 보내면 여기에 모여요</p>}
    </section>
  );
}

/** 보내기 전에 크게 보인다. 그림을 누르면 보낸다 */
export function Preview({ emoticon, onSend, onClose }: { emoticon: Emoticon; onSend: () => void; onClose: () => void }) {
  return (
    <div className={s.preview}>
      <button type="button" aria-label={`${emoticon.name} 이모티콘 보내기`} onClick={onSend}><img src={emoticon.url} alt="" width={120} height={120} /></button>
      <button type="button" aria-label="이모티콘 그만 고르기" onClick={onClose}><Icon name="no" size={20} /></button>
    </div>
  );
}
