import { Table } from "@mantine/core";
import { useCallback } from "react";
import { getAdminMemberChats } from "@/lib/api";
import { AdminLink as Link } from "../../AdminLink";
import { ROOMS } from "../../reports/ReportDetail";
import { fullTime } from "../format";
import s from "../members.module.css";
import { PagedList } from "../PagedList";

/** 한 학생이 들어갔던 모든 채팅방. 나간 방도 보인다. */
export function MemberChats({ memberId }: { memberId: string }) {
  const load = useCallback((page: number) => getAdminMemberChats(memberId, page), [memberId]);
  return (
    <PagedList load={load} unit="개" empty="채팅방에 들어가면 여기에 보여요">
      {(rows) => (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr>{["채팅방", "종류", "들어온 때", "나간 때", "보낸 메시지", "마지막으로 보낸 때"].map((x) => <Table.Th key={x}>{x}</Table.Th>)}</Table.Tr></Table.Thead>
            <Table.Tbody>
              {rows.map((x) => (
                <Table.Tr key={x.roomId}>
                  <Table.Td className={s.text}><Link href={`/admin/chats/${x.roomId}`}>{x.title}</Link></Table.Td><Table.Td>{ROOMS[x.kind]}</Table.Td>
                  <Table.Td>{fullTime(x.joinedAt)}</Table.Td><Table.Td>{x.leftAt ? fullTime(x.leftAt) : "지금 있어요"}</Table.Td>
                  <Table.Td>{x.messageCount.toLocaleString("ko-KR")}개</Table.Td><Table.Td>{x.lastSentAt ? fullTime(x.lastSentAt) : "–"}</Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      )}
    </PagedList>
  );
}
