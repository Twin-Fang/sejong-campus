"use client";

import Link from "next/link";
import { usePathname, useSearchParams } from "next/navigation";
import { Suspense, use, useCallback, useState, type ReactNode } from "react";
import { BackLink, useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { ContentMenu } from "@/components/community/ContentMenu";
import { Dialog } from "@/components/Dialog";
import { EventRows, EventRowsSkeleton } from "@/components/event/EventRows";
import { PhotoGrid } from "@/components/feed/PhotoGrid";
import { UploadCard } from "@/components/feed/Stories";
import { Icon } from "@/components/Icon";
import { OfficialGate } from "@/components/official/OfficialGate";
import { OfficialLogo, OfficialMark } from "@/components/official/OfficialLogo";
import s from "@/components/official/official.module.css";
import { AccountDeals } from "@/components/shop/AccountDeals";
import { NewsCell } from "@/components/studentNews/NewsCell";
import n from "@/components/studentNews/studentNews.module.css";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getClub, getMemberFeedPosts, getOfficialEvents, getStudentNewsList, setOfficialFollow, setOfficialNotified, type OfficialProfile } from "@/lib/api";
import { attempt } from "@/lib/community";
import { markGone, useOwn } from "@/lib/feed";
import { periodLabel } from "@/lib/notice";
import { ACCOUNTS } from "@/lib/official";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { FEED } from "../../service";

type Tab = "photos" | "events" | "deals" | "recruits" | "about";

/** 신청받는 행사와 그 단체의 이름으로 올린 학생 소식 */
function Events({ id }: { id: string }) {
  const { value, error, retry } = useLoad(useCallback(() => Promise.all([getOfficialEvents(id), getStudentNewsList()]), [id])), [now] = useState(Date.now);
  if (error) return <SectionFailed className={c.none} message={`행사를 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return <EventRowsSkeleton />;
  const [events, all] = value, news = all.filter(({ host }) => (host.club ?? host.group)?.id === id);
  if (!events.length && !news.length) return <p className={c.none}>행사를 열면 여기에서 신청할 수 있어요.</p>;
  return (
    <>
      {events.length ? <><h2 className={s.group}>신청받는 행사예요</h2><EventRows events={events} now={now} /></> : null}
      {news.length ? <><h2 className={s.group}>학생 소식에 올렸어요</h2><ul className={n.grid}>{news.map((it) => <li key={it.id}><NewsCell news={it} /></li>)}</ul></> : null}
    </>
  );
}

/** 동아리가 지금 모집하는 글 */
function Recruits({ id }: { id: string }) {
  const { value, error, retry } = useLoad(useCallback(() => getClub(id), [id]));
  if (error) return <SectionFailed className={c.none} message={`모집 글을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return null;
  const open = value.posts.filter((it) => it.type === "RECRUIT" && it.recruitStatus !== "CLOSED");
  return open.length ? <ul className={s.rows}>{open.map((it) => <li key={it.id}><Link href={`/clubs/${id}`} className={s.row}><Icon name="flag" /><span><b>{it.title}</b><small>{it.recruitStatus === "OPEN" ? "모집하고 있어요" : "곧 모집해요"} · {periodLabel(it.startsOn, it.endsOn)}</small></span><Icon name="next" size={20} /></Link></li>)}</ul>
    : <p className={c.none}>새 부원을 모집하면 여기에 보여요.</p>;
}

/** 팔로우와 새 글 알림. 둘은 따로 켠다 */
function Follow({ account, onCount }: { account: OfficialProfile; onCount: (change: number) => void }) {
  const [following, setFollowing] = useState(account.following), [notified, setNotified] = useState(account.notified), [busy, setBusy] = useState(false), [asking, setAsking] = useState(false);
  async function run(action: () => Promise<unknown>, after: () => void, done: string) {
    setBusy(true);
    if (await attempt(action)) { after(); toast(done); }
    setBusy(false);
  }
  const follow = () => run(() => setOfficialFollow(account.id, true), () => { setFollowing(true); onCount(1); }, "팔로우했어요. 새 글 알림은 따로 켤 수 있어요");
  const leave = () => run(() => setOfficialFollow(account.id, false), () => { setFollowing(false); setNotified(false); setAsking(false); onCount(-1); }, "팔로우를 끊었어요");
  const bell = () => run(() => setOfficialNotified(account.id, !notified), () => setNotified(!notified), notified ? "새 글 알림을 껐어요" : "새 글이 올라오면 알려 줄게요");
  if (!following) return <div className={s.acts}><Button variant="danger" disabled={busy} onClick={() => void follow()}>팔로우하기</Button></div>;
  return (
    <>
      <div className={s.acts} data-two="">
        <Button disabled={busy} onClick={() => setAsking(true)}>팔로우하고 있어요</Button>
        <Button variant={notified ? undefined : "danger"} disabled={busy} onClick={() => void bell()}><Icon name="bell" size={20} />{notified ? "새 글 알림 끄기" : "새 글 알림 받기"}</Button>
      </div>
      <Dialog open={asking} onClose={() => setAsking(false)} title="팔로우를 끊을까요?" actions={<><Button onClick={() => setAsking(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void leave()}>팔로우 끊기</Button></>}>{account.name}의 새 글 알림도 함께 꺼요.</Dialog>
    </>
  );
}

function Closed({ account }: { account: OfficialProfile }) {
  return (
    <div className={s.closed}>
      <OfficialLogo name={account.name} url={account.logoUrl} size={84} />
      {account.deleted ? (
        <>
          <h1>세종캠퍼스가 이 계정을 닫았어요</h1>
          <p>올린 글과 스토리, 학생 소식도 보이지 않아요. 궁금한 점은 문의해 주세요.</p>
        </>
      ) : (
        <>
          <h1>지금은 볼 수 없는 계정이에요</h1>
          {account.stopReason ? <p>까닭: {account.stopReason}</p> : null}
          <p>올린 글은 그대로 보관하고 있어요. 다시 열리면 알려 줄게요.</p>
        </>
      )}
      <Link href="/me/inquiries" className={`${ui.btn} ${ui.danger}`}>문의하기</Link>
    </div>
  );
}

function Profile({ account }: { account: OfficialProfile }) {
  const { id, type, name, logoUrl, role, hasStory, storySeen } = account, here = `${ACCOUNTS}/${id}`, club = type === "CLUB";
  const asked = useOwn(usePathname() === here, useSearchParams().get("tab")), goBack = useGoBack(FEED), [followers, setFollowers] = useState(account.followerCount);
  const load = useCallback((cursor?: string | null) => getMemberFeedPosts(id, cursor), [id]);
  const tabs: { value: Tab; label: string }[] = [{ value: "photos", label: `사진${account.postCount ? ` ${account.postCount}` : ""}` }, { value: "events", label: "행사" }, { value: "deals", label: "제휴" }, ...(club ? [{ value: "recruits" as const, label: "모집" }] : []), { value: "about", label: "소개" }];
  const tab = tabs.find((it) => it.value === asked)?.value ?? "photos", face = <OfficialLogo name={name} url={logoUrl} size={112} />;
  const panels: Record<Tab, () => ReactNode> = {
    photos: () => <PhotoGrid load={load} empty={<p className={c.none}>사진을 올리면 여기에 모여요.</p>} />,
    events: () => <Events id={id} />,
    deals: () => <AccountDeals id={id} managed={role !== null} />,
    recruits: () => <Recruits id={id} />,
    about: () => (
      <dl className={s.facts}>
        <div><dt>종류</dt><dd>{account.kind}</dd></div>
        <div><dt>공식 계정</dt><dd>세종캠퍼스가 확인한 단체예요</dd></div>
        {club ? <div><dt>동아리</dt><dd><Link href={`/clubs/${id}`}>동아리 화면으로 가기</Link></dd></div> : null}
      </dl>
    ),
  };
  return (
    <div className={s.profile}>
      <div className={s.top} data-own-bar="below">
        <BackLink className={`${c.back} hit`} home={FEED} />
        <b aria-hidden="true">{name}</b>
        {role ? null : <ContentMenu target={{ kind: "accounts", id }} mine={false} anonymous={false} official onGone={() => { markGone(id); goBack(); }} />}
      </div>
      <section className={s.side} aria-label="단체 소개">
        <div>{hasStory ? <Link href={`/community/stories/${id}`} scroll={false} className={s.story} data-seen={storySeen || undefined} aria-label={`${name}의 스토리 보기`} onClick={(e) => e.currentTarget.focus({ preventScroll: true })}>{face}</Link> : face}</div>
        <div><h1>{name}<OfficialMark size={22} /></h1><p className={s.about}>{account.kind} · 팔로워 {followers.toLocaleString("ko-KR")}명</p></div>
        {account.introduction ? <p className={s.intro}>{account.introduction}</p> : null}
        {role ? (
          <div className={s.acts} data-two="">
            <Link href={`${here}/operators`} className={ui.btn}>운영자 관리</Link>
            <Link href={`/community/upload?as=${id}`} scroll={false} className={`${ui.btn} ${ui.danger}`}>글 올리기</Link>
          </div>
        ) : <Follow account={account} onCount={(change) => setFollowers((now) => now + change)} />}
        {role ? <UploadCard /> : null}
      </section>
      <section>
        <div className={c.tabs} role="group" aria-label="프로필에서 볼 것 고르기">
          {tabs.map((it) => <button key={it.value} type="button" aria-pressed={it.value === tab} onClick={() => history.replaceState(null, "", it.value === "photos" ? here : `${here}?tab=${it.value}`)}>{it.label}</button>)}
        </div>
        {panels[tab]()}
      </section>
    </div>
  );
}

/** 단체의 프로필 */
export default function AccountPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  return <Suspense><OfficialGate key={id} id={id}>{(account) => (account.open ? <Profile account={account} /> : <Closed account={account} />)}</OfficialGate></Suspense>;
}
