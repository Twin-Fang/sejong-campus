"use client";

import { Button, TextInput } from "@mantine/core";
import { useState } from "react";
import { useSeen, usePlace } from "@/components/shop/usePlace";
import { HAS_MAP, searchPlaces, type Place, type PlaceKey } from "@/lib/kakao";
import m from "../members/members.module.css";
import s from "./shops.module.css";

/** 카카오맵에서 불러온 이름과 주소. 저장하지 않아 보일 때마다 찾고, 찾지 못하면 저장한 검색어를 보인다 */
export function LivePlace({ shop, address = false }: { shop: PlaceKey; address?: boolean }) {
  const [ref, seen] = useSeen<HTMLSpanElement>(), place = usePlace(shop, seen);
  return <span ref={ref}><strong>{place === undefined ? "불러오고 있어요" : place?.name ?? shop.query}</strong>{address ? <><br />{place === null ? "카카오맵에서 찾지 못했어요" : place?.address}</> : null}</span>;
}

/** 카카오맵에서 장소를 찾아 고른다. 직접 친 검색어와 장소 ID만 넘긴다 */
export function PlacePicker({ label, onPick }: { label: string; onPick: (place: PlaceKey) => void }) {
  const [text, setText] = useState(""), [found, setFound] = useState<{ query: string; places: Place[]; page: number; hasNext: boolean } | null>(null), [busy, setBusy] = useState(false), [failed, setFailed] = useState(false), query = text.trim();
  async function load(word: string, page: number) {
    const before = page === 1 ? [] : found?.places ?? [];
    setBusy(true);
    setFailed(false);
    try {
      const { places, hasNext } = await searchPlaces(word, page);
      setFound({ query: word, page, hasNext, places: [...before, ...places] });
    } catch { setFailed(true); }
    setBusy(false);
  }
  const find = () => { if (query && !busy) void load(query, 1); };
  if (!HAS_MAP) return <p role="alert">카카오맵 키가 없어 가게를 찾을 수 없어요</p>;
  return (
    <div>
      <div className={s.search}><TextInput label={label} description="직접 친 말이 저장되고, 볼 때마다 이 말로 다시 찾아요" placeholder="예: 후문 떡볶이" maxLength={60} value={text} onChange={(e) => setText(e.target.value)} onKeyDown={(e) => { if (e.key !== "Enter") return; e.preventDefault(); if (!e.nativeEvent.isComposing) find(); }} /><Button loading={busy} disabled={!query} onClick={find}>찾기</Button></div>
      <p className={m.meta} role="status">{failed ? "지금은 카카오맵에서 찾지 못했어요. 잠시 뒤 다시 찾아 주세요." : found ? `${found.places.length}곳을 찾았어요` : ""}</p>
      {found?.places.length ? <ul className={s.places}>{found.places.map((it) => <li key={it.id}><button type="button" onClick={() => onPick({ placeId: it.id, query: found.query })}><strong>{it.name}</strong><span>{it.address}</span></button></li>)}</ul> : null}
      {found?.hasNext ? <Button variant="default" disabled={busy} onClick={() => void load(found.query, found.page + 1)}>더 보기</Button> : null}
    </div>
  );
}
