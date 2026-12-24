"use client";

import { Button, Table } from "@mantine/core";
import { getAdminCampusEvents, type AdminCampusEvent } from "@/lib/api";
import { refreshPending } from "../AdminNav";
import { useLoad } from "../useLoad";
import s from "./campus.module.css";
import { EventRow } from "./EventRow";

export default function CampusEventsPage() {
  const { data: events, setData, error, reload } = useLoad(getAdminCampusEvents);
  const saved = (next: AdminCampusEvent) => {
    setData((now) => now!.map((e) => (e.notice.id === next.notice.id ? next : e)));
    refreshPending();
  };

  return (
    <>
      <p className={s.lead}>공지에서 찾은 행사예요. 관심 지도와 홈에 보일 행사와 건물을 정해요.</p>
      {error ? (
        <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>
      ) : !events ? (
        <p role="status">불러오고 있어요</p>
      ) : !events.length ? (
        <p>다가오는 행사를 찾으면 여기에 모여요</p>
      ) : (
        <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
          <Table.Thead><Table.Tr><Table.Th>일시</Table.Th><Table.Th>행사</Table.Th><Table.Th>건물</Table.Th><Table.Th>지도</Table.Th></Table.Tr></Table.Thead>
          <Table.Tbody>{events.map((event) => <EventRow key={event.notice.id} event={event} onSaved={saved} />)}</Table.Tbody>
        </Table>
      )}
    </>
  );
}
