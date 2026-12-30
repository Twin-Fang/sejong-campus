"use client";

import { Button, Table, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { getCreditStats } from "@/lib/api";
import { toInput } from "../kstInput";
import { useLoad } from "../useLoad";
import s from "./credits.module.css";
import { number } from "./HistoryTable";

const DAY = 24 * 60 * 60 * 1000;
const daysAgo = (days: number) => toInput(new Date(Date.now() - days * DAY).toISOString()).slice(0, 10);

/** 고른 기간에 어디서 얼마나 주고 썼는지. 처음에는 최근 30일이다 */
export function Stats() {
  const [from, setFrom] = useState(() => daysAgo(29)), [to, setTo] = useState(() => daysAgo(0));
  const valid = !!from && !!to && from <= to;
  return (
    <section className={s.stats} aria-labelledby="credit-stats">
      <h2 id="credit-stats">기간별로 주고 쓴 크레딧</h2>
      <div className={s.find}>
        <TextInput label="시작하는 날" type="date" max={to} value={from} onChange={(e) => setFrom(e.currentTarget.value)} />
        <TextInput label="끝나는 날" type="date" min={from} value={to} onChange={(e) => setTo(e.currentTarget.value)} />
      </div>
      {/* 기간을 바꾸면 새로 만들어, 늦게 온 앞 기간의 수가 덮지 않게 한다 */}
      {valid ? <Totals key={`${from}-${to}`} from={from} to={to} /> : <p role="status">끝나는 날을 시작하는 날과 같거나 뒤로 골라 주세요.</p>}
    </section>
  );
}

function Totals({ from, to }: { from: string; to: string }) {
  const { data, error, reload } = useLoad(useCallback(() => getCreditStats(from, to), [from, to]));
  if (error) return <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const sum = (key: "given" | "used") => number(data.rows.reduce((total, it) => total + it[key], 0));
  return (
    <>
      <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
        <Table.Thead><Table.Tr><Table.Th>내용</Table.Th><Table.Th>준 크레딧</Table.Th><Table.Th>쓰거나 회수한 크레딧</Table.Th></Table.Tr></Table.Thead>
        <Table.Tbody>{data.rows.map((it) => <Table.Tr key={it.label}><Table.Td>{it.label}</Table.Td><Table.Td>{number(it.given)}</Table.Td><Table.Td>{number(it.used)}</Table.Td></Table.Tr>)}</Table.Tbody>
        <Table.Tfoot><Table.Tr><Table.Th scope="row">합계</Table.Th><Table.Th>{sum("given")}</Table.Th><Table.Th>{sum("used")}</Table.Th></Table.Tr></Table.Tfoot>
      </Table>
      <p>무료 질문은 {number(data.freeQuestions)}번 썼어요. 답을 만들지 못해 돌려준 질문은 세지 않아요.</p>
    </>
  );
}
