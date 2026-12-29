"use client";

import { Badge, Table } from "@mantine/core";
import Link from "next/link";
import { supportApi } from "@/lib/api";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";

/** 세종캠퍼스 이름으로 메시지를 보낸 학생. 새로 보내는 것은 회원 상세에서 시작한다 */
export default function SupportPage() {
  return (
    <PagedList load={supportApi.getRooms} unit="명" empty="회원 화면에서 학생에게 메시지를 보내면 여기에 보여요">
      {(rows) => (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr>{["학생", "마지막 대화"].map((x) => <Table.Th key={x}>{x}</Table.Th>)}</Table.Tr></Table.Thead>
            <Table.Tbody>
              {rows.map((x) => (
                <Table.Tr key={x.memberId}>
                  <Table.Td className={s.text}><Link href={`/admin/support/${x.memberId}`}>{x.studentId} {x.name}</Link> {x.unreadCount ? <Badge>새 답장 {x.unreadCount}</Badge> : null}{x.left ? <Badge color="gray" variant="light">나간 학생</Badge> : null}</Table.Td>
                  <Table.Td>{x.lastMessageAt ? fullTime(x.lastMessageAt) : null}</Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      )}
    </PagedList>
  );
}
