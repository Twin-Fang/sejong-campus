"use client";

import { useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Icon } from "@/components/Icon";
import { TextField } from "@/components/TextField";
import { getShops, type NewShop, type Shop, type ShopArea } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { kindOf, KINDS } from "@/lib/shop";
import s from "./shop.module.css";

/** 고른 가게. id가 없으면 목록에 없어 새로 적은 가게다 */
export type Picked = NewShop & { id: string | null };
export const picked = ({ id, name, kind, areaId, address }: Shop): Picked => ({ id, name, kind, areaId, address });
export const shopInput = ({ id, name, kind, areaId, address }: Picked) => (id ? { shopId: id, newShop: null } : { shopId: null, newShop: { name: name.trim(), kind, areaId, address: address.trim() } });

/** 이름으로 가게를 찾는다. 목록에 없으면 이름과 있는 곳을 적는다. 지도에서 찍은 자리는 받지 않는다 */
export function ShopFind({ areas, onPick, onOther }: { areas: ShopArea[]; onPick: (shop: Picked) => void; /** 학교 주변 매장이 아닌 제휴를 적을 수 있는 곳에서만 준다 */ onOther?: () => void }) {
  const [query, setQuery] = useState(""), [found, setFound] = useState<{ query: string; shops: Shop[]; error?: string } | null>(null), [adding, setAdding] = useState<Picked | null>(null), word = query.trim();
  useEffect(() => {
    if (!word) return;
    let alive = true;
    // 적는 동안에는 기다렸다가 찾는다
    const id = setTimeout(() => getShops({ query: word, bars: true }).then(({ content }) => { if (alive) setFound({ query: word, shops: content }); }, (err) => { if (alive) setFound({ query: word, shops: [], error: reasonOf(err) }); }), 250);
    return () => { alive = false; clearTimeout(id); };
  }, [word]);
  if (adding) return <NewShopFields shop={adding} areas={areas} onChange={setAdding} onBack={() => setAdding(null)} onDone={() => onPick(adding)} />;
  const shown = found?.query === word ? found : null;
  return (
    <>
      <h1>어느 가게예요?</h1>
      <TextField label="가게 이름" placeholder="예: 우동한그릇" maxLength={60} autoFocus value={query} onChange={(e) => setQuery(e.target.value)} onKeyDown={(e) => { if (e.key === "Enter") e.preventDefault(); }} />
      <div role="status">
        {!word ? <p className={s.hint}>학교 주변 가게의 이름을 적으면 찾아 드려요.</p> : shown?.error ? <p className={s.hint}>가게를 찾지 못했어요. {shown.error}</p> : shown && !shown.shops.length ? <p className={s.hint}>&ldquo;{word}&rdquo; 가게를 찾지 못했어요. 새로 연 가게는 목록에 없을 수 있어요.</p> : null}
      </div>
      <ul className={s.finds}>
        {word ? shown?.shops.map((it) => <li key={it.id}><button type="button" onClick={() => onPick(picked(it))}><Icon name={kindOf(it.kind).icon} /><span><b>{it.name}</b><small>{kindOf(it.kind).label} · {it.address}{it.deal ? " · 제휴하고 있어요" : ""}</small></span><Icon name="next" size={20} /></button></li>) : null}
        {shown || !word ? <li><button type="button" onClick={() => setAdding({ id: null, name: word, kind: "MEAL", areaId: null, address: "" })}><Icon name="plus" /><span><b>직접 적기</b><small>목록에 없는 가게를 넣을 수 있어요</small></span><Icon name="next" size={20} /></button></li> : null}
        {onOther ? <li><button type="button" onClick={onOther}><Icon name="ticket" /><span><b>학교 주변 매장이 아니에요</b><small>공연, 어학처럼 위치 없이 올려요</small></span><Icon name="next" size={20} /></button></li> : null}
      </ul>
    </>
  );
}

function NewShopFields({ shop, areas, onChange, onBack, onDone }: { shop: Picked; areas: ShopArea[]; onChange: (shop: Picked) => void; onBack: () => void; onDone: () => void }) {
  const set = (next: Partial<Picked>) => onChange({ ...shop, ...next });
  return (
    <>
      <h1>어떤 가게예요?</h1>
      <TextField label="가게 이름" maxLength={60} autoFocus value={shop.name} onChange={(e) => set({ name: e.target.value })} />
      <Picks label="종류" options={KINDS} value={shop.kind} onChange={(kind) => set({ kind })} />
      <AreaPicks areas={areas} value={shop.areaId} onChange={(areaId) => set({ areaId })} />
      <TextField label="있는 곳" placeholder="주소나 찾아가는 길. 예: 후문 골목 2층" maxLength={120} value={shop.address} onChange={(e) => set({ address: e.target.value })} />
      <div className={s.two}><Button onClick={onBack}>다시 찾기</Button><Button variant="danger" disabled={!shop.name.trim() || !shop.address.trim()} onClick={onDone}>이 가게로 하기</Button></div>
    </>
  );
}

/** 이름표가 붙은 칩 여러 개. 하나를 고른다 */
export function Picks<T extends string>({ label, options, value, onChange }: { label: string; options: { value: T; label: string }[]; value: T | null; onChange: (value: T) => void }) {
  return <fieldset className={s.picks}><legend>{label}</legend>{options.map((it) => <Chip key={it.value} selected={it.value === value} onClick={() => onChange(it.value)}>{it.label}</Chip>)}</fieldset>;
}
export const AreaPicks = ({ areas, value, onChange }: { areas: ShopArea[]; value: string | null; onChange: (value: string | null) => void }) =>
  <Picks label="구역 (모르면 고르지 않아도 돼요)" options={areas.map(({ id, name }) => ({ value: id, label: name }))} value={value} onChange={(id) => onChange(id === value ? null : id)} />;
