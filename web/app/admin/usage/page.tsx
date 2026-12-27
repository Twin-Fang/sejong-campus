"use client";

import { Button, Paper, SegmentedControl, Table } from "@mantine/core";
import { BarChart } from "@mantine/charts";
import { useCallback, useState, type ReactNode } from "react";
import { getAdminUsage, type AdminUsage, type Usage } from "@/lib/api";
import { KINDS } from "@/lib/gather";
import { typeOf } from "@/lib/market";
import table from "../members/members.module.css";
import { useLoad } from "../useLoad";
import s from "./usage.module.css";

const PERIODS = [7, 30, 90];
const CHART_HEIGHT = 200;
type Metric = { key: string; label: string; unit: string };
const metric = (key: string, label: string, unit = "개"): Metric => ({ key, label, unit });
const SERVICES: { title: string; metrics: Metric[] }[] = [
  { title: "장터", metrics: [
    metric("MARKET_POST_USED_GOODS", "중고거래 새 글"), metric("MARKET_POST_GROUP_BUY", "공동구매 새 글"),
    metric("MARKET_POST_ERRAND", "심부름 새 글"),
    metric("MARKET_JOIN_GROUP_BUY", "공동구매 참여", "번"), metric("MARKET_JOIN_ERRAND", "심부름 지원", "번"),
  ] },
  { title: "같이 하기", metrics: KINDS.flatMap((it) => [metric(`GATHER_POST_${it.value}`, `${it.label} 새 글`), metric(`GATHER_JOIN_${it.value}`, `${it.label} 참여와 지원`, "번")]) },
  { title: "채팅", metrics: [
    metric("CHAT_MESSAGE_GATHER", "같이 하기 메시지"), metric("CHAT_STUDENT_GATHER", "같이 하기에서 대화한 학생", "명"), metric("CHAT_ROOM_GATHER", "대화가 있은 같이 하기 방"),
    metric("CHAT_MESSAGE_MARKET", "장터 메시지"), metric("CHAT_STUDENT_MARKET", "장터에서 대화한 학생", "명"), metric("CHAT_ROOM_MARKET", "대화가 있은 장터 방"),
    metric("CHAT_MESSAGE_CLUB", "동아리 메시지"), metric("CHAT_STUDENT_CLUB", "동아리에서 대화한 학생", "명"), metric("CHAT_ROOM_CLUB", "대화가 있은 동아리 방"),
    metric("CHAT_MESSAGE_COURSE", "과목 메시지"), metric("CHAT_STUDENT_COURSE", "과목에서 대화한 학생", "명"), metric("CHAT_ROOM_COURSE", "대화가 있은 과목 방"),
    metric("CHAT_MESSAGE_TEAM", "팀 메시지"), metric("CHAT_STUDENT_TEAM", "팀에서 대화한 학생", "명"), metric("CHAT_ROOM_TEAM", "대화가 있은 팀 방"),
    metric("CHAT_MESSAGE_FRIEND", "친구 메시지"), metric("CHAT_STUDENT_FRIEND", "친구와 대화한 학생", "명"), metric("CHAT_ROOM_FRIEND", "대화가 있은 친구 방"),
  ] },
  { title: "커뮤니티", metrics: [
    metric("COMMUNITY_POST_UNIVERSITY", "대학 새 글"), metric("COMMUNITY_POST_GRADUATE", "대학원 새 글"), metric("COMMUNITY_POST_FRESHMAN", "새내기 새 글"),
    metric("COMMUNITY_COMMENT_UNIVERSITY", "대학 댓글"), metric("COMMUNITY_COMMENT_GRADUATE", "대학원 댓글"), metric("COMMUNITY_COMMENT_FRESHMAN", "새내기 댓글"),
    metric("COMMUNITY_POST_NONE", "공간이 없는 게시판 새 글"), metric("COMMUNITY_COMMENT_NONE", "공간이 없는 게시판 댓글"),
  ] },
  { title: "동아리", metrics: [
    metric("CLUB_POST_RECRUIT", "새 모집 글"), metric("CLUB_POST_NEWS", "새 소식"), metric("CLUB_SAVE", "저장", "번"), metric("CLUB_MEMBER", "새 부원", "명"),
  ] },
  { title: "AI 질문, 강의평, 족보", metrics: [
    metric("QUESTION", "AI 질문"), metric("COURSE_REVIEW", "새 강의평"), metric("EXAM_POST", "새 족보"), metric("EXAM_PURCHASE", "족보 구매", "번"),
  ] },
];
const number = (n: number) => n.toLocaleString("ko-KR");
const shortDay = (date: string) => date.slice(5).replace("-", "/");

function change({ total, previous }: Usage, unit: string, days: number) {
  const gap = total - previous;
  return gap === 0 ? `앞 ${days}일과 같아요` : `앞 ${days}일보다 ${number(Math.abs(gap))}${unit} ${gap > 0 ? "많아요" : "적어요"}`;
}

/** 고른 것 하나만 차트로 보이고, 날짜마다의 모든 수는 접어 둔 표에 둔다 */
function Service({ title, metrics, data, children }: { title: string; metrics: Metric[]; data: AdminUsage; children?: ReactNode }) {
  const { dates, counts } = data;
  const usageOf = (key: string): Usage => counts[key] ?? { total: 0, previous: 0, daily: dates.map(() => 0) };
  // 공간이 없는 게시판은 드물어 쓴 적이 있을 때만 보인다
  const shown = metrics.filter(({ key }) => !key.endsWith("_NONE") || counts[key]);
  const [picked, setPicked] = useState(shown[0].key);
  const { label, unit } = shown.find(({ key }) => key === picked)!;
  const { daily, total } = usageOf(picked);
  const text = (n: number) => `${number(n)}${unit}`;
  const chartTitle = `하루하루의 ${label}`;
  return (
    <Paper withBorder component="section" className={s.service} aria-label={title}>
      <h2>{title}</h2>
      <div className={s.metrics} role="group" aria-label={`${title}에서 차트로 볼 것`}>
        {shown.map((it) => {
          const usage = usageOf(it.key);
          return (
            <button key={it.key} type="button" aria-pressed={it.key === picked} onClick={() => setPicked(it.key)}>
              <span>{it.label}</span><strong>{number(usage.total)}<em>{it.unit}</em></strong><small>{change(usage, it.unit, dates.length)}</small>
            </button>
          );
        })}
      </div>
      {children}
      <h3>{chartTitle}</h3>
      <div role="img" aria-label={`${chartTitle}. ${dates.length}일 동안 ${text(total)}, 가장 많은 날은 ${text(Math.max(...daily))}. 날짜마다의 수는 아래 표에 있어요.`}>
        <BarChart h={CHART_HEIGHT} data={dates.map((date, i) => ({ day: shortDay(date), count: daily[i] }))} dataKey="day" series={[{ name: "count", label, color: "crimson.6" }]}
          valueFormatter={text} yAxisProps={{ allowDecimals: false, width: 56 }} maxBarWidth={28} xAxisProps={{ interval: "equidistantPreserveStart" }} barChartProps={{ accessibilityLayer: false }} />
      </div>
      <details className={s.days}>
        <summary>날짜마다의 수를 표로 보기</summary>
        <div className={table.scroll} tabIndex={0} role="region" aria-label={`${title}의 날짜마다의 수`}>
          <Table className={table.table} withTableBorder>
            <Table.Thead><Table.Tr><Table.Th scope="col">날짜</Table.Th>{shown.map((it) => <Table.Th key={it.key} scope="col">{it.label}</Table.Th>)}</Table.Tr></Table.Thead>
            <Table.Tbody>
              {dates.map((date, i) => (
                <Table.Tr key={date}><Table.Th scope="row">{shortDay(date)}</Table.Th>{shown.map((it) => <Table.Td key={it.key}>{number(usageOf(it.key).daily[i])}</Table.Td>)}</Table.Tr>
              )).reverse()}
            </Table.Tbody>
          </Table>
        </div>
      </details>
    </Paper>
  );
}

function Services({ days }: { days: number }) {
  const { data, error, reload } = useLoad(useCallback(() => getAdminUsage(days), [days]));
  if (error) return <div role="alert" className={s.error}>{error}<Button size="compact-md" variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!data) return <p role="status" className={s.note}>이용 현황을 불러오고 있어요</p>;
  return SERVICES.map(({ title, metrics }) => (
    <Service key={title} title={title} metrics={metrics} data={data}>
      {title === "장터" && data.finishedMarketPosts.length ? (
        <p className={s.note}>
          지금 끝난 글: {data.finishedMarketPosts.map((it) => `${typeOf(it.type).label} ${number(it.total)}개 중 ${number(it.finished)}개`).join(", ")}. 끝난 날은 남지 않아 기간과 상관없이 세요.
        </p>
      ) : null}
    </Service>
  ));
}

export default function UsagePage() {
  const [days, setDays] = useState(PERIODS[0]);
  return (
    <div className={s.page}>
      <div className={s.head}>
        <SegmentedControl aria-label="기간" value={String(days)} onChange={(next) => setDays(Number(next))} data={PERIODS.map((it) => ({ value: String(it), label: `최근 ${it}일` }))} />
        <p className={s.note}>오늘까지 한국 날짜로 세요. 학생과 방은 기간 안에 여러 번 대화해도 한 번만 세요.</p>
      </div>
      {/* 기간을 바꾸면 새로 만들어, 늦게 온 앞 기간의 수가 덮지 않게 한다 */}
      <Services key={days} days={days} />
    </div>
  );
}
