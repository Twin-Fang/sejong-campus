"use client";

import { Badge, Button, Paper, SegmentedControl, Table } from "@mantine/core";
import { useCallback, useState } from "react";
import { getAdminGameRooms, getAdminGames, getGameActions, setGameEnabled, type AdminGame } from "@/lib/api";
import { GAME_INFO } from "@/lib/game";
import { AdminLink as Link } from "../AdminLink";
import { useAct } from "../clubs/useAct";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { useLoad } from "../useLoad";
import { Actions } from "./Actions";

/** 게임을 켜고 끄고, 신고된 방과 지금 열린 방을 본다 */
export function Games() {
  const games = useLoad(getAdminGames), actions = useLoad(getGameActions), [reportedOnly, setReportedOnly] = useState(true);
  const rooms = useLoad(useCallback(() => getAdminGameRooms(reportedOnly), [reportedOnly])), { act, ask, dialog } = useAct();
  const change = async (game: AdminGame, enabled: boolean) => {
    await act(() => setGameEnabled(game.game, enabled), enabled ? "다시 켰어요" : "게임을 껐어요");
    await Promise.all([games.reload(), rooms.reload(), actions.reload()]);
  };
  return (
    <>
      <p>학생이 연 방과 참가자 수를 보고, 게임을 켜고 꺼요. 혼자 하는 게임의 결과는 서버에 남지 않아 여기에 보이지 않아요.</p>
      <Paper withBorder component="section" className={s.panel}>
        <h2>게임</h2>
        {games.error ? <div role="alert"><p>{games.error}</p><Button variant="default" onClick={() => void games.reload()}>다시 시도하기</Button></div> : !games.data ? <p role="status">불러오고 있어요</p> : (
          <div className={s.scroll}>
            <Table className={s.table} style={{ minWidth: 720 }} verticalSpacing="sm">
              <Table.Thead><Table.Tr>{["게임", "오늘 연 방", "오늘 참가자", "지금 열린 방", "상태"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}<Table.Th aria-label="할 일" /></Table.Tr></Table.Thead>
              <Table.Tbody>
                {games.data.map((it) => (
                  <Table.Tr key={it.game}>
                    <Table.Td><b>{GAME_INFO[it.game].name}</b></Table.Td><Table.Td>{it.todayRoomCount}개</Table.Td><Table.Td>{it.todayParticipantCount}명</Table.Td><Table.Td>{it.openRoomCount}개</Table.Td>
                    <Table.Td><Badge color={it.enabled ? "green" : "orange"}>{it.enabled ? "켜져 있어요" : "꺼져 있어요"}</Badge></Table.Td>
                    <Table.Td ta="right">{it.enabled ? <Button size="xs" variant="default" aria-label={`${GAME_INFO[it.game].name} 끄기`} onClick={() => ask({ title: "게임을 끌까요?", desc: `${GAME_INFO[it.game].name}의 새 방을 열 수 없고, 학생 화면에 "잠시 쉬고 있어요"로 보여요. 지금 열린 방 ${it.openRoomCount}개는 이번 결과까지 보이고 닫혀요.`, label: "끄기", run: () => change(it, false) })}>끄기</Button>
                      : <Button size="xs" aria-label={`${GAME_INFO[it.game].name} 다시 켜기`} onClick={() => void change(it, true)}>다시 켜기</Button>}</Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </div>
        )}
      </Paper>
      <Paper withBorder component="section" className={s.panel}>
        <h2>방</h2>
        <SegmentedControl aria-label="볼 방" mb="sm" value={reportedOnly ? "reported" : "open"} onChange={(next) => { rooms.setData(null); setReportedOnly(next === "reported"); }} data={[{ value: "reported", label: "신고된 방" }, { value: "open", label: "지금 열린 방" }]} />
        {rooms.error ? <div role="alert"><p>{rooms.error}</p><Button variant="default" onClick={() => void rooms.reload()}>다시 시도하기</Button></div> : !rooms.data ? <p role="status">불러오고 있어요</p>
          : !rooms.data.length ? <p className={s.empty}>{reportedOnly ? "신고된 방이 없어요" : "지금 열린 방이 없어요"}</p> : (
            <div className={s.scroll}>
              <Table className={s.table} style={{ minWidth: 960 }} verticalSpacing="sm">
                <Table.Thead><Table.Tr>{["방", "연 학생", "게임", "사람", "신고", "상태", "연 때"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead>
                <Table.Tbody>
                  {rooms.data.map((it) => (
                    <Table.Tr key={it.id}>
                      <Table.Td className={s.text}><Link href={`/admin/games/${it.id}`}>{it.name}</Link> {it.code}</Table.Td><Table.Td>{it.studentId ? `${it.studentId} ${it.studentName}` : "탈퇴한 학생"}</Table.Td><Table.Td>{GAME_INFO[it.game].name}</Table.Td>
                      <Table.Td>{it.participantCount}명{it.watcherCount ? ` · 구경 ${it.watcherCount}명` : ""}</Table.Td><Table.Td>{it.openReportCount ? <Badge color="orange">처리 전 {it.openReportCount}건</Badge> : it.reportCount ? `${it.reportCount}건 처리했어요` : "–"}</Table.Td>
                      <Table.Td><Badge color={it.closed ? "gray" : "green"}>{it.closed ? "닫혔어요" : "열려 있어요"}</Badge></Table.Td><Table.Td>{fullTime(it.createdAt)}</Table.Td>
                    </Table.Tr>
                  ))}
                </Table.Tbody>
              </Table>
            </div>
          )}
      </Paper>
      <Actions {...actions} />
      {dialog}
    </>
  );
}
