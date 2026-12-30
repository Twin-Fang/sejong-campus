"use client";

import { Badge, Button, Table, Tabs, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { getAdminMemberCounts, getAdminMembers, getSuspensions, type AdminMemberCounts, type MemberSeen } from "@/lib/api";
import { AdminLink as Link } from "../AdminLink";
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
  return <Facts items={[["전체 회원", people(data?.total)], ["접속 중", people(data?.online)], ["오늘 접속", people(data?.visited)], ["오늘 가입", people(data?.today)], ["최근 7일 가입", people(data?.recent)], ["정지 중", people(data?.suspended)]]} />;
}

const LISTS: { value: string; label: string; seen?: MemberSeen; empty: string }[] = [
  { value: "all", label: "회원", empty: "학생이 가입하면 여기에 보여요" },
  { value: "online", label: "접속 중", seen: "ONLINE", empty: "최근 5분 안에 접속한 학생이 여기에 보여요" },
  { value: "today", label: "오늘 접속", seen: "TODAY", empty: "오늘 접속한 학생이 여기에 보여요" },
];

function MemberTable({ query, seen, empty }: { query: string; seen?: MemberSeen; empty: string }) {
  const load = useCallback((page: number) => getAdminMembers(query, page, seen), [query, seen]);
  return (
    <PagedList load={load} unit="명" empty={query ? "다른 낱말로 검색해 보세요" : empty}>
      {(rows) => (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr>{["학번", "이름", "상태", "학과", "학년", "학적", "마지막 접속", "가입", "마지막 질문"].map((x) => <Table.Th key={x}>{x}</Table.Th>)}</Table.Tr></Table.Thead>
            <Table.Tbody>
              {rows.map((m) => (
                <Table.Tr key={m.id}>
                  <Table.Td><Link href={`/admin/members/${m.id}`}>{m.studentId}</Link></Table.Td>
                  <Table.Td>{m.name}</Table.Td>
                  <Table.Td>{m.serviceSuspended ? <Badge color="crimson">전체 정지</Badge> : m.communitySuspended ? <Badge color="orange">글쓰기 정지</Badge> : "이용 중"}</Table.Td>
                  <Table.Td>{m.major ?? "–"}</Table.Td><Table.Td>{m.grade ?? "–"}</Table.Td><Table.Td>{m.enrollmentStatus ?? "–"}</Table.Td>
                  <Table.Td>{m.lastSeenAt ? formatTime(m.lastSeenAt) : "–"}</Table.Td><Table.Td>{fullTime(m.joinedAt)}</Table.Td><Table.Td>{m.lastQuestionAt ? formatTime(m.lastQuestionAt) : "–"}</Table.Td>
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
  const [refreshed, setRefreshed] = useState(0);
  const counts = useLoad(getAdminMemberCounts);
  return (
    <>
      <section className={s.counts} aria-label="회원 수"><MemberCounts data={counts.data} error={counts.error} reload={counts.reload} /></section>
      {/* 접속은 계속 바뀌어서 탭을 옮길 때 위의 수도 다시 받아 목록과 맞춘다 */}
      <Tabs defaultValue="all" keepMounted={false} onChange={() => void counts.reload()}>
        <Tabs.List>{LISTS.map((x) => <Tabs.Tab key={x.value} value={x.value}>{x.label}</Tabs.Tab>)}<Tabs.Tab value="suspended">정지 중</Tabs.Tab></Tabs.List>
        {LISTS.map((x) => <Tabs.Panel key={x.value} value={x.value}>
          <form className={s.search} role="search" onSubmit={(e) => { e.preventDefault(); setQuery(text.trim()); }}>
            <TextInput type="search" aria-label="회원 검색" placeholder="학번, 이름, 학과로 검색해 보세요" value={text} onChange={(e) => setText(e.currentTarget.value)} />
            <Button type="submit">검색하기</Button>
            <Button variant="default" onClick={() => { setRefreshed((n) => n + 1); void counts.reload(); }}>새로 고치기</Button>
          </form>
          {/* 검색어가 바뀌면 새로 만들어 첫 쪽부터 보이고, 앞 검색의 늦은 응답은 버린다 */}
          <MemberTable key={`${query}:${refreshed}`} query={query} seen={x.seen} empty={x.empty} />
        </Tabs.Panel>)}
        <Tabs.Panel value="suspended" pt="md">
          <PagedList load={getSuspensions} unit="건" empty="정지한 학생이 여기에 보여요">
            {(rows, reload) => <SuspensionList items={rows} onLifted={() => { reload(); void counts.reload(); }} />}
          </PagedList>
        </Tabs.Panel>
      </Tabs>
    </>
  );
}
