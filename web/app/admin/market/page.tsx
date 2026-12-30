"use client";

import { Badge, Button, Table, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { Chip } from "@/components/Chip";
import { getAdminMarketItems, type AdminMarketState, type MarketType } from "@/lib/api";
import { stateOf, typeOf, TYPES } from "@/lib/market";
import { AdminLink as Link } from "../AdminLink";
import { Deleted } from "../members/Deleted";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";

const STATES: { value: AdminMarketState; label: string }[] = [{ value: "OPEN", label: "진행 중" }, { value: "CLOSED", label: "마감" }, { value: "HIDDEN", label: "숨김" }, { value: "DELETED", label: "지움" }];

export default function MarketPage() {
  const [text, setText] = useState(""), [query, setQuery] = useState("");
  const [type, setType] = useState<MarketType | null>(null), [state, setState] = useState<AdminMarketState | null>(null), [prohibitedOnly, setProhibitedOnly] = useState(false);
  const load = useCallback((page: number) => getAdminMarketItems({ query, type, state, prohibitedOnly }, page), [query, type, state, prohibitedOnly]);
  return (
    <>
      <form className={s.search} role="search" onSubmit={(e) => { e.preventDefault(); setQuery(text.trim()); }}>
        <TextInput type="search" aria-label="장터 글 검색" placeholder="제목, 내용, 학번, 이름으로 검색해 보세요" value={text} onChange={(e) => setText(e.currentTarget.value)} />
        <Button type="submit">검색하기</Button>
      </form>
      <div className={s.chips} role="group" aria-label="글 종류">
        <Chip selected={!type} onClick={() => setType(null)}>모든 종류</Chip>
        {TYPES.map((it) => <Chip key={it.value} selected={type === it.value} onClick={() => setType(it.value)}>{it.label}</Chip>)}
      </div>
      <div className={s.chips} role="group" aria-label="글 상태">
        <Chip selected={!state} onClick={() => setState(null)}>모든 상태</Chip>
        {STATES.map((it) => <Chip key={it.value} selected={state === it.value} onClick={() => setState(it.value)}>{it.label}</Chip>)}
        <Chip selected={prohibitedOnly} onClick={() => setProhibitedOnly(!prohibitedOnly)}>금지된 거래로 신고됨</Chip>
      </div>
      {/* 찾는 조건이 바뀌면 새로 만들어 첫 쪽부터 보인다 */}
      <PagedList key={`${type} ${state} ${prohibitedOnly} ${query}`} load={load} unit="개" empty={query || type || state || prohibitedOnly ? "조건에 맞는 글이 없어요. 다른 조건으로 찾아보세요" : "학생이 장터에 글을 올리면 여기에 보여요"}>
        {(rows) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="sm" withTableBorder>
              <Table.Thead><Table.Tr>{["글", "종류", "상태", "글쓴이", "관심", "채팅", "신고", "올린 때"].map((x) => <Table.Th key={x}>{x}</Table.Th>)}</Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map(({ item, hidden, memberId, studentId, name, reportCount, openReportCount, deletedAt }) => (
                  <Table.Tr key={item.id}>
                    <Table.Td className={s.text}><Link href={`/admin/market/${item.id}`}>{item.title}</Link></Table.Td><Table.Td>{typeOf(item.type).label}</Table.Td>
                    <Table.Td>{deletedAt ? <Deleted at={deletedAt} /> : hidden ? <Badge color="crimson">숨긴 글</Badge> : stateOf(item).label}</Table.Td>
                    <Table.Td><Link href={`/admin/members/${memberId}`}>{studentId} {name}</Link></Table.Td>
                    <Table.Td>{item.likeCount}명</Table.Td><Table.Td>{item.chatCount}개</Table.Td>
                    <Table.Td>{reportCount ? `${reportCount}건` : "–"} {openReportCount ? <Badge color="orange">처리 전 {openReportCount}</Badge> : null}</Table.Td>
                    <Table.Td>{fullTime(item.createdAt)}</Table.Td>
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
