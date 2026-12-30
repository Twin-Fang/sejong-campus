"use client";

import { Badge, Button, Table, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { Chip } from "@/components/Chip";
import { getAdminGatherings, type AdminMarketState, type GatherType } from "@/lib/api";
import { kindOf, KINDS, stateOf } from "@/lib/gather";
import { AdminLink as Link } from "../AdminLink";
import { Deleted } from "../members/Deleted";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";

const STATES: { value: AdminMarketState; label: string }[] = [{ value: "OPEN", label: "모집 중" }, { value: "CLOSED", label: "끝남" }, { value: "HIDDEN", label: "숨김" }, { value: "DELETED", label: "지움" }];

export default function GatherPage() {
  const [text, setText] = useState(""), [query, setQuery] = useState("");
  const [type, setType] = useState<GatherType | null>(null), [state, setState] = useState<AdminMarketState | null>(null), [reportedOnly, setReportedOnly] = useState(false);
  const load = useCallback((page: number) => getAdminGatherings({ query, type, state, reportedOnly }, page), [query, type, state, reportedOnly]);
  return (
    <>
      <form className={s.search} role="search" onSubmit={(e) => { e.preventDefault(); setQuery(text.trim()); }}>
        <TextInput type="search" aria-label="같이 하기 글 검색" placeholder="제목, 내용, 학번, 이름으로 검색해 보세요" value={text} onChange={(e) => setText(e.currentTarget.value)} />
        <Button type="submit">검색하기</Button>
      </form>
      <div className={s.chips} role="group" aria-label="글 종류">
        <Chip selected={!type} onClick={() => setType(null)}>모든 종류</Chip>
        {KINDS.map((it) => <Chip key={it.value} selected={type === it.value} onClick={() => setType(it.value)}>{it.label}</Chip>)}
      </div>
      <div className={s.chips} role="group" aria-label="글 상태">
        <Chip selected={!state} onClick={() => setState(null)}>모든 상태</Chip>
        {STATES.map((it) => <Chip key={it.value} selected={state === it.value} onClick={() => setState(it.value)}>{it.label}</Chip>)}
        <Chip selected={reportedOnly} onClick={() => setReportedOnly(!reportedOnly)}>처리 전인 신고 있음</Chip>
      </div>
      {/* 찾는 조건이 바뀌면 새로 만들어 첫 쪽부터 보인다 */}
      <PagedList key={`${type} ${state} ${reportedOnly} ${query}`} load={load} unit="개" empty={query || type || state || reportedOnly ? "조건에 맞는 글이 없어요. 다른 조건으로 찾아보세요" : "학생이 같이 하기에 글을 올리면 여기에 보여요"}>
        {(rows) => (
          <div className={s.scroll}>
            <Table className={s.table} style={{ minWidth: 1120 }} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr>{["글", "종류", "인원", "상태", "글쓴이", "신고", "올린 때"].map((x) => <Table.Th key={x}>{x}</Table.Th>)}</Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map(({ item, hidden, memberId, studentId, name, reportCount, openReportCount, deletedAt }) => (
                  <Table.Tr key={item.id}>
                    <Table.Td className={s.text}><Link href={`/admin/gather/${item.id}`}>{item.title}</Link></Table.Td><Table.Td>{kindOf(item.type).label}</Table.Td><Table.Td>{item.participantCount}/{item.capacity}명</Table.Td>
                    <Table.Td miw={deletedAt ? 270 : undefined}>{deletedAt ? <Deleted at={deletedAt} /> : hidden ? <Badge color="crimson">숨긴 글</Badge> : stateOf(item).label}</Table.Td>
                    <Table.Td><Link href={`/admin/members/${memberId}`}>{studentId} {name}</Link></Table.Td>
                    <Table.Td>{reportCount ? `${reportCount}건` : "–"} {openReportCount ? <Badge color="orange" miw="max-content">처리 전 {openReportCount}</Badge> : null}</Table.Td>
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
