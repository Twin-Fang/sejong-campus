"use client";

import { Table } from "@mantine/core";
import { getAdminActions, type AdminAction } from "@/lib/api";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";

const TYPE: Record<AdminAction["type"], string> = { VIEW: "회원 정보를 봤어요", SUSPEND: "정지했어요", LIFT: "정지를 풀었어요", WITHDRAW: "탈퇴시켰어요", RESET_QUESTIONS: "질문 횟수를 초기화했어요", LOGIN_UNLOCK: "로그인 제한을 풀었어요", EXAM_REMOVE: "족보를 삭제했어요" };

export default function ActionsPage() {
  return (
    <PagedList load={getAdminActions} unit="건" empty="회원을 보거나 처리하면 여기에 남아요">
      {(rows) => (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>시각</Table.Th><Table.Th>관리자</Table.Th><Table.Th>한 일</Table.Th><Table.Th>학번</Table.Th><Table.Th>내용</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>
              {rows.map((x) => <Table.Tr key={x.id}><Table.Td>{fullTime(x.createdAt)}</Table.Td><Table.Td>{x.adminName}</Table.Td><Table.Td>{TYPE[x.type]}</Table.Td><Table.Td>{x.studentId}</Table.Td><Table.Td className={s.text}>{x.detail || "–"}</Table.Td></Table.Tr>)}
            </Table.Tbody>
          </Table>
        </div>
      )}
    </PagedList>
  );
}
