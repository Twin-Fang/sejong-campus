"use client";

import { Badge, Button, Select, Table, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { getAdminShopAreas, getAdminShops, type AdminShop, type AdminShopState } from "@/lib/api";
import { kindOf } from "@/lib/shop";
import { AdminLink as Link } from "../AdminLink";
import m from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { useLoad } from "../useLoad";
import { HOME, STATES } from "./labels";
import { LivePlace } from "./LivePlace";

export const ShopState = ({ it: { hiddenReason, requested, shop } }: { it: AdminShop }) => hiddenReason ? <Badge color="orange" miw="max-content">숨겼어요</Badge> : shop.listed ? <Badge color="green" miw="max-content">추천 맛집</Badge>
  : requested ? <Badge color="blue" miw="max-content">추천받는 중</Badge> : shop.deal ? <Badge color="grape" miw="max-content">제휴만</Badge> : <Badge color="gray" miw="max-content">보이지 않아요</Badge>;

/** 추천 맛집, 추천받는 중인 가게, 제휴 매장을 모두 찾는다. 이름은 저장하지 않아 검색어나 장소 ID로 찾는다 */
export function Shops() {
  const { data: areas } = useLoad(getAdminShopAreas), [text, setText] = useState(""), [filter, setFilter] = useState<{ query: string; areaId: string | null; state: AdminShopState | null }>({ query: "", areaId: null, state: null });
  const load = useCallback((page: number) => getAdminShops(filter, page), [filter]), set = (next: Partial<typeof filter>) => setFilter({ ...filter, ...next });
  return (
    <>
      <form className={m.search} onSubmit={(e) => { e.preventDefault(); set({ query: text.trim() }); }}><TextInput aria-label="검색어나 장소 ID로 찾기" placeholder="학생이 친 검색어나 장소 ID" value={text} onChange={(e) => setText(e.target.value)} /><Button type="submit">찾기</Button></form>
      <div className={m.chips}>
        <Select aria-label="구역" placeholder="모든 구역" clearable data={(areas ?? []).map(({ id, name }) => ({ value: id, label: name }))} value={filter.areaId} onChange={(areaId) => set({ areaId })} />
        <Select aria-label="상태" placeholder="모든 가게" clearable data={STATES} value={filter.state} onChange={(state) => set({ state: state as AdminShopState | null })} />
      </div>
      <PagedList key={JSON.stringify(filter)} load={load} unit="곳" empty="맞는 가게가 없어요">
        {(rows) => (
          <div className={m.scroll}>
            <Table className={m.table} verticalSpacing="sm" horizontalSpacing="xs" withTableBorder>
              <Table.Thead><Table.Tr>{["가게", "구역과 종류", "제휴", "또 갈래요", "한 줄", "신고", "상태"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}<Table.Th aria-label="할 일" /></Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((it) => (
                  <Table.Tr key={it.shop.id}>
                    <Table.Td className={m.text}><LivePlace shop={it.shop} address />{it.shop.ad ? <> <Badge color="orange">광고</Badge></> : null}<br />검색어: {it.shop.query}</Table.Td>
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
    </>
  );
}
