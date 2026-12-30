"use client";

import { Button, Table, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { Chip } from "@/components/Chip";
import { getAdminChatRooms, type ChatRoomKind } from "@/lib/api";
import { AdminLink as Link } from "../AdminLink";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { ROOMS } from "../reports/ReportDetail";

const KINDS: [ChatRoomKind | null, string][] = [[null, "전체"], ["MARKET_DIRECT", "장터 1:1"], ["MARKET_GROUP", "장터 단체"], ["GATHER_GROUP", "같이 하기"], ["CLUB_GROUP", "동아리"], ["CLUB_LEADER_GROUP", "동아리 회장단"], ["FRIEND_DIRECT", "친구"], ["COURSE_GROUP", "과목"], ["TEAM_GROUP", "팀"], ["SUPPORT_GROUP", "세종캠퍼스"]];

export default function ChatsPage() {
  const [text, setText] = useState(""), [query, setQuery] = useState(""), [kind, setKind] = useState<ChatRoomKind | null>(null);
  const load = useCallback((page: number) => getAdminChatRooms(query, kind, page), [query, kind]);
  return (
    <>
      <form className={s.search} role="search" onSubmit={(e) => { e.preventDefault(); setQuery(text.trim()); }}>
        <TextInput type="search" aria-label="채팅방 검색" placeholder="방 이름, 학번, 이름으로 검색해 보세요" value={text} onChange={(e) => setText(e.currentTarget.value)} />
        <Button type="submit">검색하기</Button>
      </form>
      <div className={s.chips} role="group" aria-label="채팅방 종류">
        {KINDS.map(([key, label]) => <Chip key={label} selected={kind === key} onClick={() => setKind(key)}>{label}</Chip>)}
      </div>
      {/* 찾는 조건이 바뀌면 새로 만들어 첫 쪽부터 보인다 */}
      <PagedList key={`${kind} ${query}`} load={load} unit="개" empty={query ? "다른 낱말로 검색해 보세요" : "학생이 채팅을 시작하면 여기에 보여요"}>
        {(rows) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr>{["채팅방", "종류", "참여자", "마지막 대화"].map((x) => <Table.Th key={x}>{x}</Table.Th>)}</Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((x) => (
                  <Table.Tr key={x.id}>
                    <Table.Td className={s.text}><Link href={`/admin/chats/${x.id}`}>{x.title}</Link></Table.Td><Table.Td>{ROOMS[x.kind]}</Table.Td>
                    <Table.Td className={s.text}>{x.members ?? "탈퇴한 학생"}{x.memberCount > 3 ? ` 외 ${x.memberCount - 3}명` : ""}</Table.Td>
                    <Table.Td>{x.lastMessageAt ? fullTime(x.lastMessageAt) : "아직 대화하기 전이에요"}</Table.Td>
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
