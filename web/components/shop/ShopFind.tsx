"use client";

import { useEffect, useEffectEvent, useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { TextField } from "@/components/TextField";
import { getShopPlaces, type ShopArea, type ShopPlace } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { HAS_MAP, searchPlaces, type Place, type PlaceKey } from "@/lib/kakao";
import { kindOf, KINDS, type Picked } from "@/lib/shop";
import s from "./shop.module.css";
import { usePlace } from "./usePlace";

type Found = { query: string; places: Place[]; have: ShopPlace[]; page: number; hasNext: boolean };

/** 카카오맵에서 가게를 찾아 고른다. 적은 검색어 그대로가 저장되므로, 적는 동안 저절로 찾거나 이름을 채워 넣지 않는다 */
export function ShopFind({ hint, start = "", onPick, onOther }: { hint: string; /** 목록에서 찾던 말. 있으면 열자마자 찾는다 */ start?: string; onPick: (place: PlaceKey, have: ShopPlace | undefined) => void; /** 학교 주변 매장이 아닌 제휴를 적을 수 있는 곳에서만 준다 */ onOther?: () => void }) {
  const [text, setText] = useState(start), [found, setFound] = useState<Found | null>(null), [busy, setBusy] = useState(false), [error, setError] = useState(""), query = text.trim();
  async function load(word: string, page: number) {
    const before = page === 1 ? null : found;
    setBusy(true);
    setError("");
    setFound(before);
    try {
      const { places, hasNext } = await searchPlaces(word, page), have = places.length ? await getShopPlaces(places.map((it) => it.id)) : [];
      setFound({ query: word, page, hasNext, places: [...(before?.places ?? []), ...places], have: [...(before?.have ?? []), ...have] });
    } catch (err) {
      setError(reasonOf(err));
    }
    setBusy(false);
  }
  const begin = useEffectEvent(() => { if (HAS_MAP && start) void load(start, 1); });
  // eslint-disable-next-line react-hooks/set-state-in-effect -- 목록에서 찾던 말로 화면을 열 때 한 번 찾는다
  useEffect(() => begin(), []);
  const find = () => { if (query && !busy) void load(query, 1); };
  return (
    <>
      <h1>어느 가게예요?</h1>
      {HAS_MAP ? (
        <>
          <div className={s.search}>
            <TextField label="가게 이름" placeholder="예: 후문 떡볶이" type="search" enterKeyHint="search" maxLength={60} autoFocus={!start} value={text} onChange={(e) => setText(e.target.value)} onKeyDown={(e) => { if (e.key !== "Enter") return; e.preventDefault(); if (!e.nativeEvent.isComposing) find(); }} />
            <Button disabled={!query || busy} onClick={find}>찾기</Button>
          </div>
          <p className={s.hint} role="status">{error ? `가게를 찾지 못했어요. ${error}` : busy ? "찾고 있어요" : !found ? hint : found.places.length ? `카카오맵에서 ${found.places.length}곳을 찾았어요. 가게를 골라 주세요.` : `학교에서 3km 안에 있는 “${found.query}” 가게를 찾지 못했어요. 다른 말로 찾아 보세요.`}</p>
          {busy && !found ? <Waiting><ul className={s.finds}>{THREE.map((i) => <li key={i}><Skeleton h="56px" radius="16" /></li>)}</ul></Waiting> : null}
        </>
      ) : <p className={s.hint} role="status">지금은 카카오맵을 쓸 수 없어 가게를 고르지 못해요. 나중에 다시 열어 주세요.</p>}
      <ul className={s.finds}>
        {found?.places.map((it) => {
          const have = found.have.find((x) => x.placeId === it.id);
          return <li key={it.id}><button type="button" onClick={() => onPick({ placeId: it.id, query: found.query }, have)}><Icon name={have ? kindOf(have.kind).icon : "pin"} /><span><b>{it.name}</b><small>{it.address}</small>{have ? <small><strong>{have.requestId ? "추천받는 중이에요" : have.listed ? "등록한 가게예요" : "제휴하는 매장이에요"}</strong></small> : null}</span><Icon name="next" size={20} /></button></li>;
        })}
        {onOther ? <li><button type="button" onClick={onOther}><Icon name="ticket" /><span><b>학교 주변 매장이 아니에요</b><small>공연, 어학처럼 위치 없이 올려요</small></span><Icon name="next" size={20} /></button></li> : null}
      </ul>
      {found?.hasNext ? <div className={s.loadMore}><Button disabled={busy} onClick={() => void load(found.query, found.page + 1)}>가게 더 보기</Button></div> : null}
    </>
  );
}

/** 고른 가게의 이름과 주소. 불러온 것은 화면에만 보인다 */
export function PickedPlace({ picked, onRepick }: { picked: PlaceKey; /** 가게를 바꿀 수 있을 때만 준다 */ onRepick?: () => void }) {
  const place = usePlace(picked);
  return <div className={s.place}><span><b>{place === undefined ? <Skeleton w="7em" /> : place?.name ?? picked.query}</b><small>{place === undefined ? <Skeleton w="11em" /> : place?.address ?? "카카오맵에서 찾지 못해 검색어를 보여 드려요"}</small></span>{onRepick ? <Button onClick={onRepick}>바꾸기</Button> : null}</div>;
}

/** 이름표가 붙은 칩 여러 개. 하나를 고른다 */
export function Picks<T extends string>({ label, options, value, onChange }: { label: string; options: { value: T; label: string }[]; value: T | null; onChange: (value: T) => void }) {
  return <fieldset className={s.picks}><legend>{label}</legend>{options.map((it) => <Chip key={it.value} selected={it.value === value} onClick={() => onChange(it.value)}>{it.label}</Chip>)}</fieldset>;
}
export const AreaPicks = ({ areas, value, onChange }: { areas: ShopArea[]; value: string | null; onChange: (value: string | null) => void }) =>
  <Picks label="구역 (모르면 고르지 않아도 돼요)" options={areas.map(({ id, name }) => ({ value: id, label: name }))} value={value} onChange={(id) => onChange(id === value ? null : id)} />;
/** 이미 있는 가게면 종류는 정해져 있어 묻지 않는다 */
export const KindPicks = ({ picked, onChange }: { picked: Picked; onChange: (kind: Picked["kind"]) => void }) => (picked.fixed ? null : <Picks label="종류" options={KINDS} value={picked.kind} onChange={onChange} />);
