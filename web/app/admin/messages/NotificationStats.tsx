"use client";

import { Button, Table } from "@mantine/core";
import { getNotificationStats } from "@/lib/api";
import { md } from "@/lib/notice";
import { useLoad } from "../useLoad";
import s from "../members/members.module.css";

/** 최근 2주 동안 날짜와 도메인마다 보낸 앱 알림의 결과 */
export function NotificationStats() {
  const { data, error, reload } = useLoad(getNotificationStats);
  if (error) return <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  if (!data.length) return <p className={s.empty}>알림을 보내면 여기에 모여요</p>;
  return (
    <div className={s.scroll}>
      <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
        <Table.Thead><Table.Tr><Table.Th>날짜</Table.Th><Table.Th>알림</Table.Th><Table.Th>모두</Table.Th><Table.Th>푸시 도착</Table.Th><Table.Th>알림함에만</Table.Th><Table.Th>다시 보내는 중</Table.Th><Table.Th>실패</Table.Th></Table.Tr></Table.Thead>
        <Table.Tbody>
          {data.map((it) => (
            <Table.Tr key={it.day + it.domain}>
              <Table.Td>{md(it.day)}</Table.Td><Table.Td>{it.label}</Table.Td>
              {[it.total, it.sent, it.noDevice, it.waiting, it.failed].map((count, i) => <Table.Td key={i}>{count.toLocaleString("ko-KR")}</Table.Td>)}
            </Table.Tr>
          ))}
        </Table.Tbody>
      </Table>
    </div>
  );
}
