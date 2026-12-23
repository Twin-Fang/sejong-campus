import { Button, Table } from "@mantine/core";
import type { CreditHistory, CreditMember } from "@/lib/api";
import { formatTime } from "../settings/formatTime";
import s from "./credits.module.css";

export const number = (n: number) => n.toLocaleString("ko-KR");

/** 크레딧 내역 표. onPick을 주면 회원 칸을 함께 보이고, 누르면 그 회원을 연다. */
export function HistoryTable({ rows, onPick }: { rows: { member?: CreditMember; history: CreditHistory }[]; onPick?: (member: CreditMember) => void }) {
  return (
    <Table.ScrollContainer minWidth={onPick ? 800 : 640}>
      <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
        <Table.Thead><Table.Tr><Table.Th>일시</Table.Th>{onPick ? <Table.Th>회원</Table.Th> : null}<Table.Th>내용</Table.Th><Table.Th>변동</Table.Th><Table.Th>남은 크레딧</Table.Th><Table.Th>처리한 사람</Table.Th></Table.Tr></Table.Thead>
        <Table.Tbody>
          {rows.map(({ member, history: it }) => (
            <Table.Tr key={it.id}>
              <Table.Td>{formatTime(it.createdAt)}</Table.Td>
              {onPick && member ? <Table.Td><Button className={s.pick} variant="subtle" size="compact-sm" onClick={() => onPick(member)}>{member.name}</Button><small>{member.studentId}</small></Table.Td> : null}
              <Table.Td>{it.label}{it.reason ? <small>{it.reason}</small> : null}</Table.Td>
              <Table.Td>{it.amount > 0 ? "+" : ""}{number(it.amount)}</Table.Td>
              <Table.Td>{number(it.balance)}</Table.Td>
              <Table.Td>{it.handledBy ?? "자동"}</Table.Td>
            </Table.Tr>
          ))}
        </Table.Tbody>
      </Table>
    </Table.ScrollContainer>
  );
}
