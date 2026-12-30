"use client";

import { Badge, Button, Paper, Switch } from "@mantine/core";
import { BarChart } from "@mantine/charts";
import { useState, type ReactNode } from "react";
import type { AdminPermission } from "@/lib/adminPermissions";
import { getAdminCampusEvents, getAdminDashboard, getSettings, putSetting, type AdminPending, type Setting } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { useAdmin } from "./adminMe";
import { AdminLink as Link } from "./AdminLink";
import { refreshPending, usePending } from "./AdminNav";
import s from "./dashboard.module.css";
import { formatTime } from "./settings/formatTime";
import { settingValue } from "./settings/settingValue";
import { useFail, useLoad } from "./useLoad";

const RECENT = 4;
const CHART_HEIGHT = 220;
const CHARTS = [["visitors", "접속한 학생", "접속"], ["questions", "AI 질문", "질문"], ["members", "가입", "가입"], ["notices", "게시된 공지", "공지"]] as const;
const TODOS: [keyof AdminPending, string, string, AdminPermission][] = [
  ["inquiries", "문의", "/admin/inquiries", "INQUIRY"], ["supportReplies", "학생의 새 답장", "/admin/support", "SUPPORT"], ["communityReports", "커뮤니티 신고", "/admin/reports", "COMMUNITY_REPORT"], ["chatReports", "채팅 신고", "/admin/reports?kind=CHAT", "CHAT_REPORT"], ["feedReports", "피드 신고", "/admin/reports?kind=FEED", "FEED_REPORT"], ["answerReports", "AI 답변 신고", "/admin/reports?kind=ANSWER", "ANSWER_REPORT"],
  ["courseReviewReports", "강의평 신고", "/admin/course-reviews", "COURSE_REVIEW"], ["examReports", "족보 신고", "/admin/exams", "EXAM_REPORT"], ["examRefunds", "족보 환불 요청", "/admin/exams?tab=refunds", "EXAM_REFUND"], ["profileReports", "프로필 신고", "/admin/profiles", "PROFILE_REPORT"],
  ["officialReports", "공식 계정 신고", "/admin/accounts", "OFFICIAL"], ["clubApplications", "동아리 운영진 신청", "/admin/clubs", "CLUB"], ["clubLeaderMessages", "동아리 회장단의 새 메시지", "/admin/club-leaders?tab=rooms", "CLUB_LEADER"], ["showcaseApplications", "세종 앱 모음 신청", "/admin/services", "SHOWCASE"], ["emoticonApplications", "이모티콘 신청", "/admin/emoticons", "EMOTICON"],
  ["studentNewsApplications", "학생 소식 신청", "/admin/student-news", "STUDENT_NEWS"], ["studentNewsReports", "학생 소식 신고", "/admin/reports?kind=STUDENT_NEWS", "STUDENT_NEWS_REPORT"], ["gameReports", "미니게임 신고", "/admin/games", "GAME"], ["quizReports", "퀴즈 신고", "/admin/quizzes", "QUIZ"], ["shopReports", "학교 주변 신고", "/admin/shops?tab=reports", "SHOP"], ["noticeReviews", "의심 공지", "/admin/notices", "NOTICE_REVIEW"], ["eventsWithoutBuilding", "건물이 없는 행사", "/admin/campus", "CAMPUS"],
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

// 볼 수 없는 것은 묻지 않는다
const nothing = async () => null;

export default function DashboardPage() {
  const board = useLoad(getAdminDashboard);
  const { owner, can } = useAdmin();
  const events = useLoad(can("CAMPUS") ? getAdminCampusEvents : nothing);
  const settings = useLoad(owner ? getSettings : nothing);
  const todos = TODOS.filter((it) => can(it[3]));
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
      {todos.length ? <section className={s.work} aria-labelledby="work">
        <h2 id="work">처리할 일</h2>
        <ul className={s.todo}>{todos.map(([key, label, href]) => <Todo key={key} label={label} count={pending?.[key]} href={href} />)}</ul>
      </section> : null}
      <Stat label="회원" value={number(data?.memberCount)} note={`오늘 가입 ${number(data?.todayMemberCount)}명`} href={can("MEMBER_VIEW") ? "/admin/members" : undefined} />
      <Stat label="오늘 접속한 학생" value={number(today?.visitors)} note={`어제 ${number(yesterday?.visitors)}명`} />
      <Stat label="오늘 AI 질문" value={number(today?.questions)} note={`어제 ${number(yesterday?.questions)}건`} href={can("QUESTION_VIEW") ? "/admin/activity" : undefined} />
      <Stat label="모은 공지" value={number(data?.noticeCount)} note={`오늘 새로 모은 공지 ${number(data?.todayNoticeCount)}건`} />
      {can("CAMPUS") ? <Stat label="다가오는 행사" value={number(visible?.length)} note={`지도에서 뺀 행사 ${number(events.data ? events.data.length - visible!.length : undefined)}건`} href="/admin/campus" /> : null}
      <Stat label="정지 중인 학생" value={number(data?.suspendedCount)} note="지금 유효한 정지가 있는 학생이에요" href={can("MEMBER_VIEW") ? "/admin/members" : undefined} />

      <Panel title="상태">
        <dl className={s.status}>
          <div><dt>워커</dt><dd>{data ? <Badge variant="light" color={data.workerUp ? "teal" : "crimson"}>{data.workerUp ? "연결됨" : "연결 안 됨"}</Badge> : "–"}</dd></div>
          <div><dt>마지막 새 공지</dt><dd>{data?.lastCollectedAt ? formatTime(data.lastCollectedAt) : "–"}</dd></div>
          {owner ? <>
            {power("crawl.enabled", "자동 수집")}
            {power("dlp.enabled", "AI DLP")}
            <div><dt>답변 모델</dt><dd><Link href="/admin/settings">{setting("chat.model")?.value ?? "–"}</Link></dd></div>
          </> : null}
        </dl>
      </Panel>
      {owner ? <Panel title="최근 바꾼 설정">
        {recent?.length ? (
          <ul className={s.recent}>
            {recent.map((x) => <li key={x.key}><strong>{x.label}</strong><span>{formatTime(x.updatedAt!)} · {x.updatedBy} 님</span></li>)}
          </ul>
        ) : <p className={s.empty}>{settings.data ? "설정을 바꾸면 여기에 보여요" : "–"}</p>}
      </Panel> : null}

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
