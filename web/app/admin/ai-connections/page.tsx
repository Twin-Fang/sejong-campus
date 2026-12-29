"use client";

import { Badge, Button, Paper, Table, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { deleteAdminAiConnection, getAdminAiConnections, getAiConnectionActions } from "@/lib/api";
import { isKnownHost, isLocalHost } from "@/lib/aiConnect";
import { ActionTable } from "../actions/ActionTable";
import { useAct } from "../clubs/useAct";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { useLoad } from "../useLoad";

const Failed = ({ error, reload }: { error: string; reload: () => Promise<void> }) => <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;

/** 학생이 연결한 외부 AI 앱을 보고 끊는다 */
export default function AdminAiConnectionsPage() {
  const [text, setText] = useState(""), [keyword, setKeyword] = useState(""), { act, ask, dialog } = useAct();
  const { data, setData, error, reload } = useLoad(useCallback(() => getAdminAiConnections(keyword), [keyword])), actions = useLoad(getAiConnectionActions);
  return (
    <>
      <Paper withBorder component="section" className={s.panel}>
        <h2>연결 현황</h2>
        <form role="search" className={s.search} onSubmit={(e) => { e.preventDefault(); if (text.trim() !== keyword) { setData(null); setKeyword(text.trim()); } }}><TextInput aria-label="연결 찾기" placeholder="학번, 이름, 앱 이름으로 검색해 보세요" value={text} onChange={(e) => setText(e.currentTarget.value)} /><Button type="submit">검색하기</Button></form>
        <p className={s.count}>최근에 쓴 것부터 200개까지 보여요. 앱 이름은 앱이 스스로 정한 것이라 주소를 함께 확인해 주세요.</p>
        {error ? <Failed error={error} reload={reload} /> : !data ? <p role="status">불러오고 있어요</p> : !data.length ? <p className={s.empty}>{keyword ? "맞는 연결을 찾지 못했어요. 다른 낱말로 검색해 보세요." : "학생이 AI 앱을 연결하면 여기에 보여요"}</p> : (
          <div className={s.scroll}>
            <Table className={s.table} style={{ minWidth: 840 }} verticalSpacing="sm">
              <Table.Thead><Table.Tr>{["학생", "앱 이름", "주소", "할 수 있는 일", "연결한 때", "마지막으로 쓴 때", "관리"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead>
              <Table.Tbody>
                {data.map(({ studentId, studentName, connection: { id, clientName, host, permissions, createdAt, lastUsedAt } }) => (
                  <Table.Tr key={id}>
                    <Table.Td>{studentId} {studentName}</Table.Td><Table.Td>{clientName}</Table.Td>
                    <Table.Td>{isLocalHost(host) ? "학생의 컴퓨터" : host} {isLocalHost(host) || isKnownHost(host) ? null : <div><Badge color="orange" miw="max-content">처음 보는 주소</Badge></div>}</Table.Td>
                    <Table.Td className={s.text}>{permissions.join(", ")}</Table.Td><Table.Td>{fullTime(createdAt)}</Table.Td><Table.Td>{lastUsedAt ? fullTime(lastUsedAt) : "아직 쓰지 않았어요"}</Table.Td>
                    <Table.Td><Button variant="default" size="xs" aria-label={`${studentName} 학생의 ${clientName} 연결 끊기`} onClick={() => ask({ title: `${studentName} 학생의 AI 연결을 끊을까요?`, desc: `${clientName} · ${host}. 이 앱은 바로 세종캠퍼스를 쓸 수 없어요. 만든 퀴즈는 그대로 남고, 학생이 다시 연결할 수 있어요.`, label: "끊기", run: async () => { await act(() => deleteAdminAiConnection(id), "연결을 끊었어요"); await Promise.all([reload(), actions.reload()]); } })}>끊기</Button></Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </div>
        )}
      </Paper>
      <Paper withBorder component="section" className={s.panel}>
        <h2>관리 기록</h2>
        {actions.error ? <Failed error={actions.error} reload={actions.reload} /> : !actions.data ? <p role="status">불러오고 있어요</p> : actions.data.length ? <ActionTable rows={actions.data} /> : <p className={s.empty}>연결을 끊으면 누가 언제 했는지 남아요</p>}
      </Paper>
      {dialog}
    </>
  );
}
