"use client";

import { useCallback, useState } from "react";
import { Button } from "@/components/Button";
import { Avatar } from "@/components/Avatar";
import { adminPhotoUrl, deleteMemberPhoto, getProfileReports, handleProfileReport, type ReportedProfile } from "@/lib/api";
import { LINK_FIELDS } from "@/lib/introduction";
import { toast, toastError } from "@/lib/toast";
import { AdminLink as Link } from "../AdminLink";
import { refreshPending } from "../AdminNav";
import c from "../community/community.module.css";
import s from "../notices/review.module.css";
import { REASONS } from "../reports/ReportDetail";
import { ReporterLink } from "../reports/ReporterLink";
import { formatTime } from "../settings/formatTime";
import { useFail, useLoad } from "../useLoad";
import p from "./profiles.module.css";

const PAGE = 20;
type Run = (work: () => Promise<unknown>, done: string) => Promise<void>;

function Profile({ profile, open, busy, run }: { profile: ReportedProfile; open: boolean; busy: boolean; run: Run }) {
  const { memberId, introduction, reports, hidden } = profile;
  const links = LINK_FIELDS.flatMap(({ key, label }) => { const url = introduction[key]; return url ? [{ label, url }] : []; });
  return (
    <article className={p.card}>
      <div className={p.head}>
        <Avatar code={profile.avatar} photo={adminPhotoUrl(profile.photoUrl)} size={96} />
        <div>
          <h2><Link href={`/admin/members/${memberId}`}>{profile.name}</Link></h2>
          <p className={c.meta}>{profile.studentId}{profile.major ? ` · ${profile.major}` : ""}</p>
        </div>
      </div>
      {open && hidden ? <p className={s.done}>가려 둔 프로필이에요. 학생이 내용을 고쳤거나 새 신고가 있어요.</p> : null}
      <dl className={c.info}>
        {introduction.headline ? <div><dt>한 줄 소개</dt><dd>{introduction.headline}</dd></div> : null}
        {introduction.about ? <div><dt>자기소개</dt><dd className={p.about}>{introduction.about}</dd></div> : null}
        {links.length ? <div><dt>링크</dt><dd><ul>{links.map((l) => <li key={l.label}><a href={l.url} target="_blank" rel="noopener noreferrer nofollow">{l.url}</a></li>)}</ul></dd></div> : null}
        <div>
          <dt>신고 {reports.length}건</dt>
          <dd><ul>{reports.map((r, i) => <li key={i}>{REASONS[r.reason]}<small>신고한 학생 <ReporterLink reporter={r.reporter} /></small><small>{r.detail ? `${r.detail} · ` : ""}{formatTime(r.createdAt)}</small></li>)}</ul></dd>
        </div>
      </dl>
      {!open && profile.handledAt ? <p className={s.done}>{profile.handledBy} 님이 {formatTime(profile.handledAt)}에 처리했어요.{hidden ? " 지금은 학생에게 보이지 않아요." : ""}</p> : null}
      <div className={p.acts}>
        {profile.photoUrl ? <Button disabled={busy} onClick={() => void run(() => deleteMemberPhoto(memberId), "사진을 지웠어요")}>사진 지우기</Button> : null}
        {open && hidden ? <Button disabled={busy} onClick={() => void run(() => handleProfileReport(memberId, "HIDE"), "계속 가려 둬요")}>계속 가리기</Button> : null}
        {open && !hidden ? <Button disabled={busy} onClick={() => void run(() => handleProfileReport(memberId, "DISMISS"), "문제없음으로 뒀어요")}>문제없음</Button> : null}
        {hidden ? <Button disabled={busy} onClick={() => void run(() => handleProfileReport(memberId, "RESTORE"), "다시 보여요")}>다시 보이기</Button>
          : <Button variant="danger" disabled={busy} onClick={() => void run(() => handleProfileReport(memberId, "HIDE"), "가렸어요")}>가리기</Button>}
      </div>
    </article>
  );
}

export function ProfileReportList({ open }: { open: boolean }) {
  const [size, setSize] = useState(PAGE), [busy, setBusy] = useState(false);
  const load = useCallback(() => getProfileReports(open, size), [open, size]);
  const { data, error, reload } = useLoad(load);
  const fail = useFail();

  const run: Run = async (work, done) => {
    setBusy(true);
    try {
      await work();
      toast(done);
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    }
    refreshPending();
    await reload();
    setBusy(false);
  };

  if (error) return <div className={s.empty} role="alert"><p>{error}</p><Button onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  if (!data.content.length) return <p className={s.empty}>{open ? "확인할 신고를 모두 봤어요" : "처리한 신고가 여기에 모여요"}</p>;
  return (
    <>
      {data.content.map((profile) => <Profile key={profile.memberId} profile={profile} open={open} busy={busy} run={run} />)}
      {data.content.length < data.page.totalElements ? <Button onClick={() => setSize(size + PAGE)}>더 보기</Button> : null}
    </>
  );
}
