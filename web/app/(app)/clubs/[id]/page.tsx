"use client";

import Link from "next/link";
import { use, useEffect, useState, type ReactNode } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { SaveButton } from "@/components/SaveButton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { NewsCell } from "@/components/studentNews/NewsCell";
import n from "@/components/studentNews/studentNews.module.css";
import ui from "@/components/ui.module.css";
import { ApiError, getClub, getMyClubs, getStudentNewsList, type Club, type ClubPost, type ClubRecruit, type MyClubs, type RecruitPeriod, type StudentNews } from "@/lib/api";
import { divisionLabel, kindLabel, recruitLabel, recruitPeriod, saveClub, seoulToday } from "@/lib/club";
import { reasonOf } from "@/lib/community";
import { useMaybeMe } from "@/lib/me";
import { ACCOUNTS } from "@/lib/official";
import { md, pastDateLabel, periodLabel } from "@/lib/notice";
import { seoulDate } from "@/lib/when";
import { ClubLogo } from "../ClubLogo";
import s from "../clubs.module.css";
import { ClubSkeleton } from "../ClubSkeleton";
import { MemberHome } from "../MemberHome";
import { NextClubs } from "../NextClubs";

const HALL = "학생회관";

function Facts({ rows }: { rows: [string, ReactNode][] }) {
  const filled = rows.filter(([, value]) => value);
  return filled.length ? <dl className={s.facts}>{filled.map(([name, value]) => <div key={name}><dt>{name}</dt><dd>{value}</dd></div>)}</dl> : null;
}

function PostBody({ post }: { post: ClubPost }) {
  return (
    <>
      {/* eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */}
      {post.image ? <img src={post.image.url} alt={`${post.title} 포스터`} className={s.poster} loading="lazy" /> : null}
      {post.content ? <p className={s.text}>{post.content}</p> : null}
      <Facts rows={[["대상", post.target], ["지원 방법", post.applyType === "IN_APP" ? null : post.applyMethod]]} />
    </>
  );
}

/** 지원서를 세종캠퍼스로 받으면 지원 화면으로, 아니면 바깥 링크로 간다 */
const Apply = ({ clubId, post, className }: { clubId: string; post: ClubPost; className: string }) => post.applyType === "IN_APP"
  ? <Link href={`/clubs/${clubId}/recruits/${post.id}`} className={className}>지원하러 가기</Link>
  : <a href={post.linkUrl!} target="_blank" rel="noopener noreferrer" className={className}>지원하러 가기</a>;

export default function ClubPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), me = useMaybeMe(), signedIn = !!me;
  const [found, setFound] = useState<{ club: Club; mine: MyClubs | null; /** 학생 소식에 올라가 있는 것 */ shared: StudentNews[] } | null>(null), [error, setError] = useState<unknown>(null), [today] = useState(seoulToday);
  useEffect(() => {
    let alive = true;
    Promise.all([getClub(id), signedIn ? getMyClubs() : null, signedIn ? getStudentNewsList().catch(() => []) : []]).then(([club, mine, shared]) => { if (alive) setFound({ club, mine, shared: shared.filter((it) => it.host.club?.id === id) }); }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [id, signedIn]);
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="동아리를 찾지 못했어요" />;
  if (error) return <LoadFailed title="동아리를 불러오지 못했어요" desc={reasonOf(error)} />;
  if (!found) return <ClubSkeleton />;
  const { club, mine, shared } = found, recruits = club.posts.filter((it) => it.type === "RECRUIT"), news = club.posts.filter((it) => it.type === "NEWS");
  const managed = !!mine?.managed.some((it) => it.clubId === id), member = managed || !!mine?.joined.some((it) => it.clubId === id);
  const live = recruits.filter((it) => it.recruitStatus !== "CLOSED"), past = recruits.filter((it) => it.recruitStatus === "CLOSED");
  // 부원은 세종캠퍼스 지원서를 낼 수 없다. 받는 글이 여럿이면 아래에 붙는 버튼은 첫 글의 것이고 나머지는 글마다 둔다
  const [apply, ...others] = live.filter((it) => it.recruitStatus === "OPEN" && (it.applyType === "IN_APP" ? !member : it.linkUrl));
  const facts: [string, ReactNode][] = [
    ["하는 일", club.activity], ["모임", club.meeting], ["회비", club.fee],
    ["방", club.room ? <>{club.room}{club.room.startsWith(HALL) ? <><br /><Link href={`/map?building=${encodeURIComponent(HALL)}`}>지도에서 보기</Link></> : null}</> : null],
    ["채널", club.channelUrl ? <a href={club.channelUrl} target="_blank" rel="noopener noreferrer">{new URL(club.channelUrl).host}</a> : null],
  ];
  return (
    <div className={s.page}>
      <div className={s.top}>
        <BackLink className={`${c.back} hit`} />
        <SaveButton documentId={club.id} initial={!!mine?.saved.includes(club.id)} change={saveClub} />
      </div>
      <div className={s.name}><ClubLogo name={club.name} logo={club.logo} large /><div><h1>{club.name}</h1><p>{divisionLabel(club.division)}분과 · {kindLabel(club.kind)}</p></div>{managed ? <Link href={`/clubs/${id}/manage`} className={`${ui.btn} ${s.toManage}`}>관리하기</Link> : null}</div>
      {club.summary ? <p className={s.lead}>{club.summary}</p> : null}
      {me?.communityConsented ? <p className={s.note}><Link href={`${ACCOUNTS}/${id}`}>공식 계정에서 사진 보기</Link></p> : null}
      {member ? <MemberHome clubId={id} /> : null}
      {live.map((it) => (
        <section key={it.id} className={s.section}>
          <h2>{it.title}</h2>
          <p className={`${s.when} ${it.recruitStatus === "OPEN" ? s.hot : ""}`} style={{ margin: "2px 0 0" }}>
            {recruitLabel({ ...it, status: it.recruitStatus } as ClubRecruit, today)}{it.endsOn ? ` · ${recruitPeriod(it as RecruitPeriod)}` : ""}
          </p>
          <PostBody post={it} />
          {others.includes(it) ? <div className={s.acts}><Apply clubId={id} post={it} className={ui.btn} /></div> : null}
        </section>
      ))}
      <section className={s.section}>
        <h2>동아리 소개</h2>
        {club.description ? <p className={s.text}>{club.description}</p> : null}
        <Facts rows={facts} />
        {!club.summary && !managed ? <p className={s.note}>동아리가 직접 쓴 소개를 기다리고 있어요. 운영진이면 <Link href={`/clubs/apply?club=${id}`}>운영진으로 신청해</Link> 보세요.</p> : null}
      </section>
      {shared.length ? <section className={s.section}><h2>학생 소식에 올렸어요</h2><ul className={n.rail} style={{ marginTop: 12 }}>{shared.map((it) => <li key={it.id}><NewsCell news={it} /></li>)}</ul></section> : null}
      {news.length ? (
        <section className={s.section}>
          <h2>소식</h2>
          {news.map((it) => <details key={it.id} className={s.past}><summary>{it.title}<small>{it.startsOn ? periodLabel(it.startsOn, it.endsOn === it.startsOn ? null : it.endsOn).replace(/부터$/, "") : `${md(seoulDate(it.createdAt))}에 올렸어요`}</small></summary><div><PostBody post={it} />{it.linkUrl ? <p className={s.note}><a href={it.linkUrl} target="_blank" rel="noopener noreferrer">자세히 보기</a></p> : null}</div></details>)}
        </section>
      ) : null}
      {past.length ? (
        <section className={s.section}>
          <h2>지난 모집</h2>
          {past.map((it) => <details key={it.id} className={s.past}><summary>{it.title}<small>{it.startsOn!.slice(0, 4)}년 {recruitPeriod(it as RecruitPeriod)}</small></summary><div><PostBody post={it} /></div></details>)}
        </section>
      ) : null}
      {club.sourceUrl && club.checkedOn ? <p className={s.note}>이름, 분과, 하는 일, 방은 <a href={club.sourceUrl} target="_blank" rel="noopener noreferrer">학교 페이지</a>에서 {pastDateLabel(club.checkedOn)}에 확인했어요.</p> : null}
      <NextClubs club={club} saved={mine?.saved ?? []} today={today} />
      {apply ? <div className={s.dock}><Apply clubId={id} post={apply} className={`${ui.btn} ${ui.main}`} /></div> : null}
    </div>
  );
}
