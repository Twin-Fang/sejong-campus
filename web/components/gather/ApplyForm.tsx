"use client";

import Link from "next/link";
import { useState } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Face } from "@/components/Face";
import { Icon } from "@/components/Icon";
import { useAskLeave } from "@/components/LeaveGuard";
import m from "@/components/market/market.module.css";
import t from "@/components/market/trade.module.css";
import type { Gathering } from "@/lib/api";
import { myLabel } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { seatsLabel } from "@/lib/market";
import { useMe } from "@/lib/me";
import s from "./gather.module.css";

const MAX_MESSAGE = 300;

/** 지원하기. 역할이 있으면 고르고, 지원받는 글이면 한마디를 적는다. 역할만 있는 바로 참여 글도 여기에서 고른다 */
export function ApplyForm({ item, busy, onBack, onSubmit }: { item: Gathering; busy: boolean; onBack: () => void; onSubmit: (body: { roleId?: string; message?: string }) => void }) {
  const me = useMe(), open = item.roles.filter((it) => it.count < it.capacity);
  const [roleId, setRole] = useState(open.length === 1 ? open[0].id : ""), [message, setMessage] = useKept("message", "");
  const role = open.find((it) => it.id === roleId), ready = (!item.roles.length || !!role) && (!item.approval || !!message.trim());
  const { ask, dialog } = useAskLeave(!busy && !!message.trim(), "지원하지 않고 나갈까요?", "적은 한마디가 사라져요.");
  const verb = item.approval ? "지원하기" : "참여하기";
  return (
    <form className={`${t.detail} ${s.apply}`} onSubmit={(e) => { e.preventDefault(); if (ready && !busy) onSubmit({ ...(role && { roleId: role.id }), ...(item.approval && { message: message.trim() }) }); }}>
      <button type="button" className={`${c.back} hit`} onClick={() => ask(onBack)}><Icon name="arrow" />{item.title}</button>
      {item.roles.length ? (
        <>
          <h1>어떤 역할을 해볼래요?</h1>
          <div className={s.options} role="group" aria-label="역할 고르기">
            {item.roles.map((it) => { const left = it.capacity - it.count; return <button key={it.id} type="button" aria-pressed={it.id === roleId} disabled={left <= 0} onClick={() => setRole(it.id)}><strong>{it.name}</strong><small>{seatsLabel(left)}</small></button>; })}
          </div>
        </>
      ) : <h1>글쓴이에게 나를 알려 주세요</h1>}
      {item.approval ? (
        <>
          <label className={m.area}>글쓴이에게 한마디<textarea rows={4} maxLength={MAX_MESSAGE} placeholder="해본 것이나 함께할 수 있는 때를 적어 주세요" value={message} onChange={(e) => setMessage(e.target.value)} /></label>
          <Link href="/me#profile" className={s.profile}>
            <Face code={me.avatar} photo={me.photoUrl} size={48} />
            <span><strong>내 프로필도 함께 보여 줘요</strong><small>{myLabel(me, "PARTIAL")}</small><small>프로필을 공개했으면 글쓴이가 이름과 소개도 볼 수 있어요</small></span>
            <Icon name="next" size={20} />
          </Link>
        </>
      ) : null}
      <div className={t.dock}><div><Button type="submit" variant="main" disabled={!ready || busy}>{role ? `${role.name} 역할로 ${verb}` : item.roles.length ? "역할을 골라 주세요" : verb}</Button></div></div>
      {dialog}
    </form>
  );
}
