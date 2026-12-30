"use client";

import { Badge, Button, Paper, Switch } from "@mantine/core";
import { BarChart } from "@mantine/charts";
import Link from "next/link";
import { useState, type ReactNode } from "react";
import { getAdminCampusEvents, getAdminDashboard, getSettings, putSetting, type AdminPending, type Setting } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { refreshPending, usePending } from "./AdminNav";
import s from "./dashboard.module.css";
import { formatTime } from "./settings/formatTime";
import { settingValue } from "./settings/settingValue";
import { useFail, useLoad } from "./useLoad";

const RECENT = 4;
const CHART_HEIGHT = 220;
const CHARTS = [["visitors", "접속한 학생", "접속"], ["questions", "AI 질문", "질문"], ["members", "가입", "가입"], ["notices", "게시된 공지", "공지"]] as const;
const TODOS: [keyof AdminPending, string, string][] = [
  ["inquiries", "문의", "/admin/inquiries"], ["supportReplies", "학생의 새 답장", "/admin/support"], ["communityReports", "커뮤니티 신고", "/admin/reports"], ["chatReports", "채팅 신고", "/admin/reports?kind=CHAT"], ["feedReports", "피드 신고", "/admin/reports?kind=FEED"], ["answerReports", "AI 답변 신고", "/admin/reports?kind=ANSWER"],
  ["courseReviewReports", "강의평 신고", "/admin/course-reviews"], ["examReports", "족보 신고", "/admin/exams"], ["examRefunds", "족보 환불 요청", "/admin/exams?tab=refunds"], ["profileReports", "프로필 신고", "/admin/profiles"],
  ["officialReports", "공식 계정 신고", "/admin/accounts"], ["clubApplications", "동아리 운영진 신청", "/admin/clubs"], ["clubLeaderMessages", "동아리 회장단의 새 메시지", "/admin/club-leaders?tab=rooms"], ["showcaseApplications", "세종 앱 모음 신청", "/admin/services"], ["emoticonApplications", "이모티콘 신청", "/admin/emoticons"],
  ["studentNewsApplications", "학생 소식 신청", "/admin/student-news"], ["studentNewsReports", "학생 소식 신고", "/admin/reports?kind=STUDENT_NEWS"], ["gameReports", "미니게임 신고", "/admin/games"], ["quizReports", "퀴즈 신고", "/admin/quizzes"], ["shopReports", "학교 주변 신고", "/admin/shops?tab=reports"], ["noticeReviews", "의심 공지", "/admin/notices"], ["eventsWithoutBuilding", "건물이 없는 행사", "/admin/campus"],
];
const number = (n: number | undefined) => (n === undefined ? "–" : n.toLocaleString("ko-KR"));

function Stat({ label, value, note, href }: { label: string; value: string; note: string; href?: string }) {
  const body = <><span>{label}</span><strong>{value}</strong><small>{note}</small></>;
  return href ? <Paper withBorder component={Link} href={href} className={s.stat}>{body}</Paper> : <Paper withBorder className={s.stat}>{body}</Paper>;
}
function Panel({ title, children }: { title: string; children: ReactNode }) {
  return <Paper withBorder component="section" className={s.panel}><h2>{title}</h2>{children}</Paper>;
}
/** 처리할 것이 있는 일만 눈에 띄게 한다 */
function Todo({ label, count, href }: { label: string; count: number | undefined; href: string }) {
  return <li><Link href={href} data-waiting={!!count || undefined}>{label}{count ? <Badge size="lg">{number(count)}</Badge> : <span>{count ?? "–"}</span>}</Link></li>;
}

export default function DashboardPage() {
  const board = useLoad(getAdminDashboard);
  const events = useLoad(getAdminCampusEvents);
  const settings = useLoad(getSettings);
  const pending = usePending();
  const fail = useFail();
  const [saving, setSaving] = useState<string | null>(null);

  const data = board.data;
  const visible = events.data?.filter((e) => !e.hidden);
  const setting = (key: string) => settings.data?.find((x) => x.key === key);
  const recent = settings.data?.filter((x) => x.updatedAt).sort((a, b) => Date.parse(b.updatedAt!) - Date.parse(a.updatedAt!)).slice(0, RECENT);
  const daily = data?.daily.map((d) => ({ ...d, day: d.date.slice(5).replace("-", "/") })) ?? [];
  const today = data?.daily.at(-1), yesterday = data?.daily.at(-2);
  const errors = [...new Set([board.error, events.error, settings.error].filter(Boolean))];

  async function toggle(target: Setting) {
    setSaving(target.key);
    try {
      const next = await putSetting(target.key, target.value === "true" ? "false" : "true");
      settings.setData((now) => now!.map((x) => (x.key === next.key ? next : x)));
      toast(`${next.label}: ${settingValue(next)}`);
    } catch (err) {
      const message = fail(err, "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      setSaving(null);
    }
  }
  const power = (key: string, label: string) => {
    const target = setting(key);
    return (
      <div>
        <dt>{label}</dt>
        <dd>{target ? <Switch checked={target.value === "true"} disabled={saving === key} label={settingValue(target)} aria-label={label} onChange={() => void toggle(target)} /> : "–"}</dd>
      </div>
    );
  };

  return (
    <div className={s.board}>
      <h1 className={s.hidden}>대시보드</h1>
      {errors.map((message) => (
        <div key={message} role="alert" className={s.error}>
          {message}
          <Button size="compact-md" variant="default" onClick={() => { void board.reload(); void events.reload(); void settings.reload(); refreshPending(); }}>다시 시도하기</Button>
        </div>
      ))}
      <section className={s.work} aria-labelledby="work">
        <h2 id="work">처리할 일</h2>
        <ul className={s.todo}>{TODOS.map(([key, label, href]) => <Todo key={key} label={label} count={pending?.[key]} href={href} />)}</ul>
      </section>
      <Stat label="회원" value={number(data?.memberCount)} note={`오늘 가입 ${number(data?.todayMemberCount)}명`} href="/admin/members" />
      <Stat label="오늘 접속한 학생" value={number(today?.visitors)} note={`어제 ${number(yesterday?.visitors)}명`} />
      <Stat label="오늘 AI 질문" value={number(today?.questions)} note={`어제 ${number(yesterday?.questions)}건`} href="/admin/activity" />
      <Stat label="모은 공지" value={number(data?.noticeCount)} note={`오늘 새로 모은 공지 ${number(data?.todayNoticeCount)}건`} />
      <Stat label="다가오는 행사" value={number(visible?.length)} note={`지도에서 뺀 행사 ${number(events.data ? events.data.length - visible!.length : undefined)}건`} href="/admin/campus" />
      <Stat label="정지 중인 학생" value={number(data?.suspendedCount)} note="정지를 풀거나 까닭을 볼 수 있어요" href="/admin/members" />

      <Panel title="상태">
        <dl className={s.status}>
          <div><dt>워커</dt><dd>{data ? <Badge variant="light" color={data.workerUp ? "teal" : "crimson"}>{data.workerUp ? "연결됨" : "연결 안 됨"}</Badge> : "–"}</dd></div>
          <div><dt>마지막 새 공지</dt><dd>{data?.lastCollectedAt ? formatTime(data.lastCollectedAt) : "–"}</dd></div>
          {power("crawl.enabled", "자동 수집")}
          {power("dlp.enabled", "AI DLP")}
          <div><dt>답변 모델</dt><dd><Link href="/admin/settings">{setting("chat.model")?.value ?? "–"}</Link></dd></div>
        </dl>
      </Panel>
      <Panel title="최근 바꾼 설정">
        {recent?.length ? (
          <ul className={s.recent}>
            {recent.map((x) => <li key={x.key}><strong>{x.label}</strong><span>{formatTime(x.updatedAt!)} · {x.updatedBy} 님</span></li>)}
          </ul>
        ) : <p className={s.empty}>{settings.data ? "설정을 바꾸면 여기에 보여요" : "–"}</p>}
      </Panel>

      <section className={s.charts}>
        {CHARTS.map(([name, title, label]) => (
          <Panel key={name} title={`최근 14일 ${title}`}>
            <BarChart h={CHART_HEIGHT} data={daily} dataKey="day" series={[{ name, label, color: "crimson.6" }]} valueFormatter={number} yAxisProps={{ allowDecimals: false, width: 36 }} maxBarWidth={28} />
          </Panel>
        ))}
      </section>
    </div>
  );
}
