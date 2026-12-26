import { Button, Checkbox, Group, Select } from "@mantine/core";
import { useState } from "react";
import type { AdminShopInput, Shop, ShopArea, ShopKind } from "@/lib/api";
import { KINDS, picked, placeInput } from "@/lib/shop";
import { LivePlace, PlacePicker } from "./LivePlace";

export const toFields = (shop: Shop): AdminShopInput => ({ place: placeInput(picked(shop)), ad: shop.ad });

/** 종류와 구역. 카카오의 분류를 쓰지 않고 사람이 고른다 */
export function KindAndArea({ kind, areaId, areas, onKind, onArea }: { kind: ShopKind | null; areaId: string | null; areas: ShopArea[]; onKind: (kind: ShopKind) => void; onArea: (areaId: string | null) => void }) {
  return (
    <Group grow align="start">
      <Select label="종류" description="술집은 학생이 골라야 보여요" allowDeselect={false} data={KINDS.map(({ value, label }) => ({ value, label }))} value={kind} onChange={(value) => onKind(value as ShopKind)} />
      <Select label="구역" description="모르면 비워 두세요" clearable data={areas.filter((it) => !it.hidden || it.id === areaId).map(({ id, name }) => ({ value: id, label: name }))} value={areaId} onChange={onArea} />
    </Group>
  );
}

/** 가게를 고칠 때의 칸. 이름과 주소는 카카오맵의 것이라 적지 않고, 다른 가게가 나오면 장소를 다시 연결한다 */
export function ShopFields({ value, areas, onChange }: { value: AdminShopInput; areas: ShopArea[]; onChange: (value: AdminShopInput) => void }) {
  const { place, ad } = value, [finding, setFinding] = useState(false), put = (next: Partial<AdminShopInput["place"]>) => onChange({ ...value, place: { ...place, ...next } });
  return (
    <>
      <div><LivePlace shop={place} address /><p>검색어: {place.query} · 장소 ID: {place.placeId}</p></div>
      {finding ? <PlacePicker label="다시 연결할 가게" onPick={(key) => { put(key); setFinding(false); }} /> : <div><Button variant="default" onClick={() => setFinding(true)}>카카오 장소 다시 연결하기</Button></div>}
      <KindAndArea kind={place.kind} areaId={place.areaId} areas={areas} onKind={(kind) => put({ kind })} onArea={(areaId) => put({ areaId })} />
      <Checkbox label="돈을 받고 올린 가게예요" description="학생 화면에 광고라고 붙여요" checked={ad} onChange={(e) => onChange({ ...value, ad: e.target.checked })} />
    </>
  );
}
