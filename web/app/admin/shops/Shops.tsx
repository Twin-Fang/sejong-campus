"use client";

import { Badge, Button, Checkbox, Modal, Radio, Select, Table, TextInput } from "@mantine/core";
import Link from "next/link";
import { useCallback, useState, type FormEvent } from "react";
import { adminShopApi, getAdminShopAreas, getAdminShops, type AdminShop, type AdminShopState } from "@/lib/api";
import { kindOf } from "@/lib/shop";
import { useAct } from "../clubs/useAct";
import m from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { useLoad } from "../useLoad";
import { HOME, STATES } from "./labels";
import { EMPTY, isReady, ShopFields } from "./ShopFields";

export const ShopState = ({ it }: { it: AdminShop }) => it.hiddenReason ? <Badge color="orange" miw="max-content">숨겼어요</Badge> : it.shop.closed ? <Badge color="gray" miw="max-content">새 자료에 없어요</Badge> : <Badge color="green" miw="max-content">보여요</Badge>;

/** 같은 가게가 두 번 있을 때 하나로 합친다. 되돌릴 수 없다 */
function Merge({ shops, busy, onClose, onDo }: { shops: AdminShop[]; busy: boolean; onClose: () => void; onDo: (keep: AdminShop, drop: AdminShop) => void }) {
  const [keep, setKeep] = useState(shops[0].shop.id), kept = shops.find((it) => it.shop.id === keep)!, dropped = shops.find((it) => it !== kept)!;
  return (
    <Modal opened onClose={onClose} title="두 가게를 합칠까요?" centered closeButtonProps={{ "aria-label": "닫기" }}>
      <div className={m.form}>
        <p className={m.meta}>한 줄 평, 또 갈래요, 저장, 제휴, 신고가 남길 가게로 모이고 다른 하나는 사라져요. 되돌릴 수 없어요.</p>
        <Radio.Group label="남길 가게" value={keep} onChange={setKeep}>
          {shops.map((it) => <Radio key={it.shop.id} mt="sm" value={it.shop.id} label={it.shop.name} description={`${it.shop.address} · 한 줄 ${it.reviewCount}개 · 또 갈래요 ${it.shop.againCount}명${it.sourced ? " · 공공데이터" : ""}`} />)}
        </Radio.Group>
        <div className={m.confirm}><Button variant="default" onClick={onClose}>닫기</Button><Button loading={busy} onClick={() => onDo(kept, dropped)}>합치기</Button></div>
      </div>
    </Modal>
  );
}

/** 가게를 찾고, 넣고, 같은 가게를 합친다 */
export function Shops() {
  const { data: areas } = useLoad(getAdminShopAreas), { busy, act } = useAct(), [text, setText] = useState(""), [filter, setFilter] = useState<{ query: string; areaId: string | null; state: AdminShopState | null }>({ query: "", areaId: null, state: null });
  const [adding, setAdding] = useState<typeof EMPTY | null>(null), [picked, setPicked] = useState<AdminShop[]>([]), [merging, setMerging] = useState(false), [version, setVersion] = useState(0);
  const load = useCallback((page: number) => getAdminShops(filter, page), [filter]), set = (next: Partial<typeof filter>) => setFilter({ ...filter, ...next });
  async function add(e: FormEvent) {
    e.preventDefault();
    if (await act(() => adminShopApi.create(adding!), "가게를 넣었어요")) { setAdding(null); setVersion(version + 1); }
  }
  async function merge(keep: AdminShop, drop: AdminShop) {
    if (await act(() => adminShopApi.merge(drop.shop.id, keep.shop.id), "가게를 합쳤어요")) { setPicked([]); setVersion(version + 1); }
    setMerging(false);
  }
  const toggle = (it: AdminShop) => setPicked(picked.some((x) => x.shop.id === it.shop.id) ? picked.filter((x) => x.shop.id !== it.shop.id) : [...picked, it].slice(-2));
  return (
    <>
      <form className={m.search} onSubmit={(e) => { e.preventDefault(); set({ query: text.trim() }); }}><TextInput aria-label="이름이나 있는 곳으로 찾기" placeholder="이름이나 있는 곳" value={text} onChange={(e) => setText(e.target.value)} /><Button type="submit">찾기</Button></form>
      <div className={m.chips}>
        <Select aria-label="구역" placeholder="모든 구역" clearable data={(areas ?? []).map(({ id, name }) => ({ value: id, label: name }))} value={filter.areaId} onChange={(areaId) => set({ areaId })} />
        <Select aria-label="상태" placeholder="모든 가게" clearable data={STATES} value={filter.state} onChange={(state) => set({ state: state as AdminShopState | null })} />
        <Button variant="default" onClick={() => setAdding(EMPTY)}>가게 넣기</Button>
        <Button variant="default" disabled={picked.length !== 2} onClick={() => setMerging(true)}>고른 가게 합치기</Button>
      </div>
      <p className={m.meta} role="status">{picked.length ? `${picked.map((it) => it.shop.name).join(", ")}을 골랐어요` : "같은 가게 두 개를 고르면 합칠 수 있어요"}</p>
      <PagedList key={`${JSON.stringify(filter)} ${version}`} load={load} unit="곳" empty="맞는 가게가 없어요">
        {(rows) => (
          <div className={m.scroll}>
            <Table className={m.table} verticalSpacing="sm" horizontalSpacing="xs" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th aria-label="고르기" />{["가게", "구역과 종류", "제휴", "또 갈래요", "한 줄", "신고", "상태"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}<Table.Th aria-label="할 일" /></Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((it) => (
                  <Table.Tr key={it.shop.id}>
                    <Table.Td><Checkbox aria-label={`${it.shop.name} 고르기`} checked={picked.some((x) => x.shop.id === it.shop.id)} onChange={() => toggle(it)} /></Table.Td>
                    <Table.Td className={m.text}><strong>{it.shop.name}</strong>{it.shop.ad ? <> <Badge color="orange">광고</Badge></> : null}<br />{it.shop.address}</Table.Td>
                    <Table.Td>{it.shop.area ?? "안 정했어요"}<br />{kindOf(it.shop.kind).label}</Table.Td>
                    <Table.Td className={m.text}>{it.shop.deal ?? "없어요"}</Table.Td>
                    <Table.Td>{it.shop.againCount}명</Table.Td>
                    <Table.Td>{it.reviewCount}개</Table.Td>
                    <Table.Td>{it.openReports ? <Badge color="orange">{it.openReports}건</Badge> : "없어요"}</Table.Td>
                    <Table.Td><ShopState it={it} /></Table.Td>
                    <Table.Td><Button component={Link} href={`${HOME}/${it.shop.id}`} size="compact-md" variant="default">자세히 보기</Button></Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
      <Modal opened={adding !== null} onClose={() => setAdding(null)} title="가게를 넣을까요?" centered closeButtonProps={{ "aria-label": "닫기" }}>
        {adding ? <form className={m.form} onSubmit={(e) => void add(e)}><ShopFields value={adding} areas={areas ?? []} onChange={setAdding} /><p className={m.meta}>직접 넣은 가게는 지도에 핀이 없고, 길 찾기는 이름으로 찾아요.</p><div className={m.confirm}><Button variant="default" onClick={() => setAdding(null)}>닫기</Button><Button type="submit" loading={busy} disabled={!isReady(adding)}>가게 넣기</Button></div></form> : null}
      </Modal>
      {merging ? <Merge shops={picked} busy={busy} onClose={() => setMerging(false)} onDo={(keep, drop) => void merge(keep, drop)} /> : null}
    </>
  );
}
