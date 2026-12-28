"use client";

import { Avatar } from "@/components/Avatar";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import type { MyOfficial } from "@/lib/api";
import { useMe } from "@/lib/me";
import { OfficialLogo } from "./OfficialLogo";
import s from "./official.module.css";

type Props = { accounts: MyOfficial[]; value: MyOfficial | null; onChange: (account: MyOfficial | null) => void };

/** 내 이름과 맡은 단체 가운데 고르는 창 */
export function WriterSheet({ accounts, value, onChange, title, onClose }: Props & { title: string; onClose: () => void }) {
  const me = useMe(), pick = (account: MyOfficial | null) => { onChange(account); onClose(); };
  return (
    <Sheet title={title} onClose={onClose}>
      <button type="button" aria-pressed={!value} onClick={() => pick(null)}><span className={s.who}><Avatar code={me.avatar} photo={me.photoUrl} size={44} /><span>{me.name}<small>내 이름</small></span></span>{value ? null : <Icon name="check" />}</button>
      {accounts.map((it) => <button key={it.id} type="button" aria-pressed={value?.id === it.id} onClick={() => pick(it)}><span className={s.who}><OfficialLogo name={it.name} url={it.logoUrl} size={44} /><span>{it.name}<small>{it.role}</small></span></span>{value?.id === it.id ? <Icon name="check" /> : null}</button>)}
    </Sheet>
  );
}
