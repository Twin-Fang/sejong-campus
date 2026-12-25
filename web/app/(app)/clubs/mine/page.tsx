"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getClubs, getMyClubs, type ClubSummary, type MyClubs } from "@/lib/api";
import { APPLICATION_LABELS } from "@/lib/club";
import { reasonOf } from "@/lib/community";
import { toast, toastError } from "@/lib/toast";
import { ClubLogo } from "../ClubLogo";
import s from "../clubs.module.css";
import { ClubRowsSkeleton } from "../ClubSkeleton";
import { MemberLinks } from "../MemberLinks";

export default function MyClubsPage() {
  const [found, setFound] = useState<{ mine: MyClubs; clubs: Map<string, ClubSummary> } | null>(null), [error, setError] = useState("");
  useEffect(() => {
    let alive = true;
    Promise.all([getMyClubs(), getClubs()]).then(([mine, clubs]) => { if (alive) setFound({ mine, clubs: new Map(clubs.map((it) => [it.id, it])) }); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, []);
  const copy = (code: string) => navigator.clipboard.writeText(code).then(() => toast("코드를 복사했어요"), () => toastError("코드를 길게 눌러 복사해 주세요."));
  if (error) return <div className={s.page}><h1 className={s.title}>내 동아리</h1><SectionFailed className={c.none} message={`내 동아리를 불러오지 못했어요. ${error}`} /></div>;
  if (!found) return <ClubRowsSkeleton mine />;
  const { mine, clubs } = found, saved = mine.saved.map((id) => clubs.get(id)).filter((it) => it !== undefined), waiting = mine.applications.filter((it) => it.status !== "APPROVED");
  return (
    <div className={s.page}>
      <h1 className={s.title}>내 동아리</h1>
      {mine.joined.length ? (
        <section className={s.section}>
          <h2>내가 속한 동아리</h2>
          <ul className={s.rows}>
            {mine.joined.map((it) => (
              <li key={it.clubId}>
                <div className={s.post}>
                  <Link href={`/clubs/${it.clubId}`} className={s.club} style={{ padding: 0 }}><ClubLogo name={it.name} logo={clubs.get(it.clubId)?.logo ?? null} /><span><strong>{it.name}</strong><small>{clubs.get(it.clubId)?.activity}</small></span></Link>
                  <MemberLinks clubId={it.clubId} />
                </div>
              </li>
            ))}
          </ul>
        </section>
      ) : null}
      <section className={s.section}>
        <h2>저장한 동아리</h2>
        {saved.length ? <ul className={s.rows}>{saved.map((it) => <li key={it.id}><Link href={`/clubs/${it.id}`} className={s.club}><ClubLogo name={it.name} logo={it.logo} /><span><strong>{it.name}</strong><small>{it.activity}</small></span></Link></li>)}</ul>
          : <p className={s.note}>마음에 드는 동아리를 저장해 보세요. 앱에서 모집 시작과 마감을 알려 드려요.</p>}
      </section>
      <section className={s.section}>
        <h2>내가 운영하는 동아리</h2>
        {mine.managed.length ? <ul className={s.rows}>{mine.managed.map((it) => <li key={it.clubId}><Link href={`/clubs/${it.clubId}/manage`} className={s.club}><ClubLogo name={it.name} logo={clubs.get(it.clubId)?.logo ?? null} /><span><strong>{it.name}</strong><small>{it.role}</small></span></Link></li>)}</ul>
          : <p className={s.note}>운영진으로 신청하면 소개를 고치고 모집 글을 올릴 수 있어요.</p>}
        {waiting.length ? <ul className={s.rows}>{waiting.map((it) => <li key={it.id}><div className={s.post}><strong>{clubs.get(it.clubId)?.name}</strong><small>{it.role} 신청 · {APPLICATION_LABELS[it.status]}</small>{it.rejectReason ? <small>이유: {it.rejectReason}</small> : null}</div></li>)}</ul> : null}
        <div className={s.acts}><Link href="/clubs/apply" className={ui.btn}>운영진으로 신청하기</Link></div>
      </section>
      <section className={s.section}>
        <h2>내 코드</h2>
        <p className={s.note}>지금 운영진에게 알려 주면 동아리를 넘겨받을 수 있어요.</p>
        <p className={s.code}>{mine.transferCode}</p>
        <Button onClick={() => void copy(mine.transferCode)}>코드 복사하기</Button>
      </section>
    </div>
  );
}
