"use client";

import { Badge, Button, Paper, SegmentedControl, Table, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { getAdminQuizRooms, getAdminQuizzes, getQuizActions } from "@/lib/api";
import { AdminLink as Link } from "../AdminLink";
import { ActionTable } from "../actions/ActionTable";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { useLoad } from "../useLoad";
import { ReportCount, RoomState, studentOf } from "./parts";

type Filter = "all" | "reported" | "hidden";
const Failed = ({ error, reload }: { error: string; reload: () => Promise<void> }) => <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
const Head = ({ names }: { names: string[] }) => <Table.Thead><Table.Tr>{names.map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead>;

function Rooms() {
  const [reportedOnly, setReportedOnly] = useState(true), { data, setData, error, reload } = useLoad(useCallback(() => getAdminQuizRooms(reportedOnly), [reportedOnly]));
  return (
    <Paper withBorder component="section" className={s.panel}>
      <h2>방</h2>
      <SegmentedControl aria-label="볼 방" mb="sm" value={reportedOnly ? "reported" : "open"} onChange={(next) => { setData(null); setReportedOnly(next === "reported"); }} data={[{ value: "reported", label: "신고된 방" }, { value: "open", label: "지금 열린 방" }]} />
      {error ? <Failed error={error} reload={reload} /> : !data ? <p role="status">불러오고 있어요</p> : !data.length ? <p className={s.empty}>{reportedOnly ? "신고된 방이 없어요" : "지금 열린 방이 없어요"}</p> : (
        <div className={s.scroll}>
          <Table className={s.table} style={{ minWidth: 1040 }} verticalSpacing="sm">
            <Head names={["방", "연 학생", "퀴즈", "이름 설정", "사람", "신고", "상태", "연 때"]} />
            <Table.Tbody>
              {data.map((it) => (
                <Table.Tr key={it.id}>
                  <Table.Td className={s.text}><Link href={`/admin/quizzes/rooms/${it.id}`}>{it.name}</Link> {it.code}</Table.Td><Table.Td>{studentOf(it)}</Table.Td><Table.Td className={s.text}>{it.quizTitle}</Table.Td><Table.Td>{it.nicknameAllowed ? "별명도 가능" : "실명만"}</Table.Td>
                  <Table.Td>{it.playerCount}명{it.watcherCount ? ` · 구경 ${it.watcherCount}명` : ""}</Table.Td><Table.Td><ReportCount {...it} /></Table.Td><Table.Td><RoomState phase={it.phase} /></Table.Td><Table.Td>{fullTime(it.createdAt)}</Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      )}
    </Paper>
  );
}

function Quizzes() {
  const [filter, setFilter] = useState<Filter>("all"), [text, setText] = useState(""), [keyword, setKeyword] = useState("");
  const { data, setData, error, reload } = useLoad(useCallback(() => getAdminQuizzes(filter, keyword), [filter, keyword]));
  return (
    <Paper withBorder component="section" className={s.panel}>
      <h2>퀴즈</h2>
      <SegmentedControl aria-label="볼 퀴즈" value={filter} onChange={(next) => { setData(null); setFilter(next as Filter); }} data={[{ value: "all", label: "전체" }, { value: "reported", label: "신고된 퀴즈" }, { value: "hidden", label: "숨긴 퀴즈" }]} />
      <form role="search" className={s.search} onSubmit={(e) => { e.preventDefault(); if (text.trim() !== keyword) { setData(null); setKeyword(text.trim()); } }}><TextInput aria-label="퀴즈 찾기" placeholder="퀴즈 이름이나 학생으로 찾아보세요" value={text} onChange={(e) => setText(e.currentTarget.value)} /><Button type="submit">검색하기</Button></form>
      {error ? <Failed error={error} reload={reload} /> : !data ? <p role="status">불러오고 있어요</p> : !data.length ? <p className={s.empty}>{keyword ? "맞는 퀴즈를 찾지 못했어요. 다른 낱말로 검색해 보세요." : filter === "reported" ? "신고된 퀴즈가 없어요" : filter === "hidden" ? "숨긴 퀴즈가 없어요" : "학생이 퀴즈를 만들면 여기에 보여요"}</p> : (
        <div className={s.scroll}>
          <Table className={s.table} style={{ minWidth: 960 }} verticalSpacing="sm">
            <Head names={["퀴즈", "만든 학생", "문제", "만든 방", "신고", "상태", "고친 때"]} />
            <Table.Tbody>
              {data.map((it) => (
                <Table.Tr key={it.id}>
                  <Table.Td className={s.text}><Link href={`/admin/quizzes/${it.id}`}>{it.title || "제목 없는 퀴즈"}</Link></Table.Td><Table.Td>{studentOf(it)}</Table.Td><Table.Td>{it.questionCount}개</Table.Td><Table.Td>{it.roomCount}개</Table.Td>
                  <Table.Td><ReportCount {...it} /></Table.Td><Table.Td><Badge color={it.hiddenReason ? "orange" : it.completed ? "green" : "gray"}>{it.hiddenReason ? "숨겼어요" : it.completed ? "보여요" : "만드는 중"}</Badge></Table.Td><Table.Td>{fullTime(it.updatedAt)}</Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      )}
    </Paper>
  );
}

/** 학생이 만든 퀴즈와 함께 푸는 방을 보고 신고를 처리한다 */
export default function AdminQuizzesPage() {
  const [tab, setTab] = useState("rooms"), { data, error, reload } = useLoad(getQuizActions);
  return (
    <>
      <SegmentedControl aria-label="퀴즈에서 볼 것" value={tab} onChange={setTab} data={[{ value: "rooms", label: "방" }, { value: "quizzes", label: "퀴즈" }]} />
      {tab === "rooms" ? <Rooms /> : <Quizzes />}
      <Paper withBorder component="section" className={s.panel}>
        <h2>관리 기록</h2>
        {error ? <Failed error={error} reload={reload} /> : !data ? <p role="status">불러오고 있어요</p> : data.length ? <ActionTable rows={data} /> : <p className={s.empty}>퀴즈를 숨기거나 방을 닫으면 누가 언제 했는지 남아요</p>}
      </Paper>
    </>
  );
}
