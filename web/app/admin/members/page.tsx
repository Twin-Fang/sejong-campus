"use client";

import { Badge, Button, Table, Tabs, TextInput } from "@mantine/core";
import Link from "next/link";
import { useCallback, useState } from "react";
import { getAdminMemberCounts, getAdminMembers, getSuspensions, type AdminMemberCounts } from "@/lib/api";
import { useLoad } from "../useLoad";
import { formatTime } from "../settings/formatTime";
import { Facts } from "./[id]/Facts";
import { fullTime } from "./format";
import s from "./members.module.css";
import { PagedList } from "./PagedList";
import { SuspensionList } from "./SuspensionList";

function MemberCounts({ data, error, reload }: { data: AdminMemberCounts | null; error: string; reload: () => Promise<void> }) {
  if (error) return <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
  const people = (count?: number) => count === undefined ? null : `${count.toLocaleString("ko-KR")}명`;
  return <Facts items={[["전체 회원", people(data?.total)], ["오늘 가입", people(data?.today)], ["최근 7일 가입", people(data?.recent)], ["정지 중", people(data?.suspended)]]} />;
}

function MemberTable({ query }: { query: string }) {
  const load = useCallback((page: number) => getAdminMembers(query, page), [query]);
  return (
    <PagedList load={load} unit="명" empty={query ? "다른 낱말로 검색해 보세요" : "학생이 가입하면 여기에 보여요"}>
      {(rows) => (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr>{["학번", "이름", "상태", "학과", "학년", "학적", "가입", "마지막 질문"].map((x) => <Table.Th key={x}>{x}</Table.Th>)}</Table.Tr></Table.Thead>
            <Table.Tbody>
              {rows.map((m) => (
                <Table.Tr key={m.id}>
                  <Table.Td><Link href={`/admin/members/${m.id}`}>{m.studentId}</Link></Table.Td>
                  <Table.Td>{m.name}</Table.Td>
                  <Table.Td>{m.serviceSuspended ? <Badge color="crimson">전체 정지</Badge> : m.communitySuspended ? <Badge color="orange">글쓰기 정지</Badge> : "이용 중"}</Table.Td>
                  <Table.Td>{m.major ?? "–"}</Table.Td><Table.Td>{m.grade ?? "–"}</Table.Td><Table.Td>{m.enrollmentStatus ?? "–"}</Table.Td>
                  <Table.Td>{fullTime(m.joinedAt)}</Table.Td><Table.Td>{m.lastQuestionAt ? formatTime(m.lastQuestionAt) : "–"}</Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      )}
    </PagedList>
  );
}

export default function MembersPage() {
  const [text, setText] = useState("");
  const [query, setQuery] = useState("");
  const counts = useLoad(getAdminMemberCounts);
  return (
    <>
      <section className={s.counts} aria-label="회원 수"><MemberCounts data={counts.data} error={counts.error} reload={counts.reload} /></section>
      <Tabs defaultValue="all" keepMounted={false}>
        <Tabs.List><Tabs.Tab value="all">회원</Tabs.Tab><Tabs.Tab value="suspended">정지 중</Tabs.Tab></Tabs.List>
        <Tabs.Panel value="all">
          <form className={s.search} role="search" onSubmit={(e) => { e.preventDefault(); setQuery(text.trim()); }}>
            <TextInput type="search" aria-label="회원 검색" placeholder="학번, 이름, 학과로 검색해 보세요" value={text} onChange={(e) => setText(e.currentTarget.value)} />
            <Button type="submit">검색하기</Button>
          </form>
          {/* 검색어가 바뀌면 새로 만들어 첫 쪽부터 보이고, 앞 검색의 늦은 응답은 버린다 */}
          <MemberTable key={query} query={query} />
        </Tabs.Panel>
        <Tabs.Panel value="suspended" pt="md">
          <PagedList load={getSuspensions} unit="건" empty="정지한 학생이 여기에 보여요">
            {(rows, reload) => <SuspensionList items={rows} onLifted={() => { reload(); void counts.reload(); }} />}
          </PagedList>
        </Tabs.Panel>
      </Tabs>
    </>
  );
}
