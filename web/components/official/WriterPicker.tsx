"use client";

import { useState } from "react";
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
      <button type="button" aria-pressed={!value} onClick={() => pick(null)}><span className={s.who}><Avatar code={me.avatar} size={44} /><span>{me.name}<small>내 이름</small></span></span>{value ? null : <Icon name="check" />}</button>
      {accounts.map((it) => <button key={it.id} type="button" aria-pressed={value?.id === it.id} onClick={() => pick(it)}><span className={s.who}><OfficialLogo name={it.name} url={it.logoUrl} size={44} /><span>{it.name}<small>{it.role}</small></span></span>{value?.id === it.id ? <Icon name="check" /> : null}</button>)}
    </Sheet>
  );
}

/** 누구 이름으로 올리는지 보이는 줄. 단체로 바꾸면 빨갛게 바뀐다. 맡은 단체가 없으면 보이지 않는다 */
export function WriterRow(props: Props) {
  const me = useMe(), [open, setOpen] = useState(false), { accounts, value } = props;
  if (!accounts.length) return null;
  return (
    <div>
      <button type="button" className={s.writer} data-official={value ? "" : undefined} aria-haspopup="dialog" onClick={() => setOpen(true)}>
        {value ? <OfficialLogo name={value.name} url={value.logoUrl} size={40} /> : <Avatar code={me.avatar} size={40} />}
        <span><small>{value ? "공식 계정으로 올려요" : "내 이름으로 올려요"}</small><b>{value?.name ?? me.name}</b></span>
        <em>바꾸기</em>
      </button>
      {open ? <WriterSheet {...props} title="누구 이름으로 올릴까요?" onClose={() => setOpen(false)} /> : null}
    </div>
  );
}
