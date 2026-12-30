"use client";

import { Badge, Button, Paper } from "@mantine/core";
import { useParams, useRouter } from "next/navigation";
import { useCallback, useState, type ReactNode } from "react";
import { Poster } from "@/components/studentNews/Poster";
import { adminStudentNewsPosterUrl, getAdminStudentNews, getAdminStudentNewsList, handleStudentNews, type StudentNewsAction, type StudentNewsContent } from "@/lib/api";
import { hostName, kindLabel, periodText, REASONS } from "@/lib/studentNews";
import { toast } from "@/lib/toast";
import { AdminLink as Link } from "../../AdminLink";
import { refreshPending } from "../../AdminNav";
import { useAct } from "../../clubs/useAct";
import { fullTime } from "../../members/format";
import m from "../../members/members.module.css";
import { ReporterLink } from "../../reports/ReporterLink";
import { useLoad } from "../../useLoad";
import { contentOf, HOME, isEdited, ReasonModal, StateBadge, type ReasonedAction } from "../parts";
import s from "../studentNews.module.css";

const DONE: Record<StudentNewsAction, string> = { APPROVE: "승인했어요", REJECT: "돌려보냈어요", TAKE_DOWN: "내렸어요", RESTORE: "되돌렸어요", DELETE: "지웠어요", PURGE: "완전히 지웠어요", REPORT_DISMISS: "신고를 문제없음으로 뒀어요" };
const LOGS: Record<string, string> = { ...Object.fromEntries(Object.entries(DONE).map(([key, value]) => [`STUDENT_NEWS_${key}`, value])), STUDENT_NEWS_CREATE: "만들었어요", STUDENT_NEWS_UPDATE: "고쳤어요" };

const Panel = ({ title, children }: { title: ReactNode; children: ReactNode }) => <Paper withBorder component="section" className={m.panel}><h2>{title}</h2>{children}</Paper>;

/** 소식 하나를 확인하고 처리한다 */
export default function StudentNewsAdminOnePage() {
  const { id } = useParams<{ id: string }>(), router = useRouter(), { data: it, error, reload } = useLoad(useCallback(() => getAdminStudentNews(id), [id]));
  const { busy, act } = useAct(), [asking, setAsking] = useState<ReasonedAction | null>(null);
  if (error) return <div role="alert"><p>{error}</p><Button component={Link} href={HOME} variant="default">학생 소식 목록으로</Button></div>;
  if (!it) return <p role="status">불러오고 있어요</p>;
  const { detail: { news, status, reason }, applicant, deletedAt } = it, shown = contentOf(it), edited = isEdited(it), waiting = !deletedAt && (status === "PENDING" || edited), why = deletedAt ? it.deleteReason : reason;
  // 고친 신청이면 전에 확인한 것과 다른 곳을 알린다
  const changed = (...keys: (keyof StudentNewsContent)[]) => edited && keys.some((key) => JSON.stringify(shown[key]) !== JSON.stringify(news[key])) ? <em className={s.changed}>바뀌었어요</em> : null;
  async function run(action: StudentNewsAction, why: string | null = null) {
    const ok = await act(() => handleStudentNews(id, { action, reason: why, version: it!.version }));
    setAsking(null);
    refreshPending();
    if (!ok) return void reload();
    // 승인하면 다음 신청을 이어서 본다
    const next = action === "APPROVE" ? (await getAdminStudentNewsList("PENDING", 0).catch(() => null))?.content[0] : null;
    toast(next ? "승인했어요. 다음 신청을 보여 드려요." : DONE[action]);
    if (next) router.replace(`${HOME}/${next.detail.news.id}`);
    else if (action === "APPROVE" || action === "PURGE" || action === "REJECT") router.replace(HOME);
    else await reload();
  }
  const ask = (action: ReasonedAction, label: string) => <Button variant="default" disabled={busy} onClick={() => setAsking(action)}>{label}</Button>;
  return (
    <>
      <Link href={HOME} className={m.back}>학생 소식 목록으로</Link>
      <div className={m.head}>
        <h1>{shown.title}</h1><StateBadge it={it} />
        <div className={m.acts}>
          {deletedAt ? null : <Button component={Link} href={`${HOME}/${id}/edit`} variant="default">고치기</Button>}
          {deletedAt ? <>{ask("PURGE", "바로 완전히 지우기")}<Button disabled={busy} onClick={() => void run("RESTORE")}>되돌리기</Button></>
            : waiting ? <>{ask("REJECT", "돌려보내기")}{edited ? ask("TAKE_DOWN", "내리기") : null}<Button disabled={busy} onClick={() => void run("APPROVE")}>승인하기</Button></>
            : <>{ask("DELETE", "지우기")}{status === "APPROVED" && !news.ended ? ask("TAKE_DOWN", "내리기") : null}{status === "HIDDEN" ? <Button disabled={busy} onClick={() => void run("RESTORE")}>다시 올리기</Button> : null}</>}
        </div>
      </div>
      {why || deletedAt ? <Panel title="까닭"><p style={{ margin: 0 }}>{why ?? "올린 학생이 지웠어요."}{it.purgeAt ? <><br />{fullTime(it.purgeAt)}에 완전히 지워요.</> : null}</p></Panel> : null}
      <div className={s.cols}>
        <div>
          <Panel title={<>포스터 {shown.posterIds.length}장{changed("posterIds")}</>}>
            <ul className={s.posters}>{shown.posterIds.map((poster, i) => <li key={poster}><a href={adminStudentNewsPosterUrl(id, poster)} target="_blank" rel="noopener noreferrer"><Poster src={adminStudentNewsPosterUrl(id, poster)} alt={`${shown.title} 포스터 ${i + 1}`} /></a></li>)}</ul>
          </Panel>
          <Panel title="내용">
            <dl className={s.lines}>
              <div><dt>종류</dt><dd>{kindLabel(shown.kind)}{changed("kind")}</dd></div>
              <div><dt>제목</dt><dd>{shown.title}{changed("title")}</dd></div>
              <div><dt>기간</dt><dd>{periodText(shown)}{changed("startsAt", "endsAt")}</dd></div>
              <div><dt>장소</dt><dd>{shown.place ?? "적지 않았어요"}{changed("place")}</dd></div>
              <div><dt>내용</dt><dd>{shown.description}{changed("description")}</dd></div>
              <div><dt>링크</dt><dd>{shown.linkUrl ? <a href={shown.linkUrl} target="_blank" rel="noopener noreferrer nofollow">{shown.linkUrl}</a> : "적지 않았어요"}{changed("linkUrl")}</dd></div>
            </dl>
          </Panel>
        </div>
        <div>
          <Panel title="신청한 학생">
            {it.hostOpen ? null : <p>공식 계정을 멈추거나 지워서 학생에게 보이지 않아요. 계정을 다시 연 뒤에 승인할 수 있어요.</p>}
            {applicant ? <p style={{ margin: 0 }}><Link href={`/admin/members/${applicant.memberId}`}>{applicant.studentId} {applicant.name}</Link></p> : null}
            <p className={m.meta}>{news.host.club ? <><Link href={`/admin/accounts/${news.host.club.id}`}>{news.host.club.name}</Link> 이름으로 올려요</> : news.host.group ? <><Link href={`/admin/accounts/${news.host.group.id}`}>{news.host.group.name}</Link> 이름으로 올려요. 실제로 올린 학생은 다른 학생에게 보이지 않아요</> : news.host.member ? `${hostName(news.host)}, 자기 이름으로 올려요` : "세종캠퍼스 이름으로 올려요"}</p>
          </Panel>
          {it.reports.length ? (
            <Panel title={`신고 ${it.reports.length}건`}>
              <ul className={m.list}>{it.reports.map((r, i) => <li key={i}>{REASONS.find(({ value }) => value === r.reason)!.label} {r.handledAt ? null : <Badge color="orange">처리 전</Badge>}<p className={m.meta}>신고한 학생 <ReporterLink reporter={r.reporter} /> · {fullTime(r.createdAt)}{r.handledAt ? ` · ${r.handledBy} 님이 ${fullTime(r.handledAt)}에 처리했어요` : ""}</p></li>)}</ul>
              {it.openReports ? <Button variant="default" disabled={busy} onClick={() => void run("REPORT_DISMISS")}>문제없음</Button> : null}
            </Panel>
          ) : null}
          <Panel title="관리 기록">
            <ul className={m.list}>
              {it.actions.map((a, i) => <li key={i}>{fullTime(a.createdAt)} · {a.adminName} 님이 {LOGS[a.type] ?? a.type}<p className={m.meta}>{a.detail}</p></li>)}
              {applicant ? <li>{fullTime(it.appliedAt)} · {applicant.name} 님이 신청했어요</li> : null}
            </ul>
          </Panel>
        </div>
      </div>
      {asking ? <ReasonModal action={asking} busy={busy} onClose={() => setAsking(null)} onDo={(text) => void run(asking, text)} /> : null}
    </>
  );
}
