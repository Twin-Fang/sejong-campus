"use client";

import Link from "next/link";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { Suspense, use, useCallback, useEffect, useState } from "react";
import { Avatar } from "@/components/Avatar";
import { BackLink, useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { NoPhotos } from "@/components/feed/Feed";
import feed from "@/components/feed/feed.module.css";
import { Glyph } from "@/components/feed/Glyph";
import { PhotoGrid } from "@/components/feed/PhotoGrid";
import { FeedMenu } from "@/components/feed/PostParts";
import { UploadCard } from "@/components/feed/Stories";
import { MyOfficials } from "@/components/official/MyOfficials";
import { ProfileReport } from "@/components/ProfileReport";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { acceptFriend, ApiError, getFeedProfile, getMemberFeedPosts, getPublicProfile, getSavedFeedPosts, openFriendChat, requestFriend, type FeedProfile, type FriendRelation, type Introduction } from "@/lib/api";
import { CHAT } from "@/lib/chat";
import { attempt } from "@/lib/community";
import { markGone, useOwn } from "@/lib/feed";
import { LINK_FIELDS } from "@/lib/introduction";
import { useMe } from "@/lib/me";
import { toast } from "@/lib/toast";
import n from "../../notice.module.css";
import s from "./member.module.css";

type Tab = "photos" | "saved" | "about";
const RELATIONS: Record<FriendRelation, { label: string; send?: (memberId: string) => Promise<{ relation: FriendRelation }>; done?: string }> = {
  NONE: { label: "친구 추가하기", send: requestFriend, done: "친구 요청을 보냈어요" },
  RECEIVED: { label: "친구 요청 받기", send: acceptFriend, done: "친구가 됐어요" },
  REQUESTED: { label: "친구 요청을 보냈어요" },
  FRIEND: { label: "친구예요" },
};

/** 친구이면 채팅방을 열고, 아니면 친구 요청을 보내거나 받는다 */
function FriendButton({ memberId, first }: { memberId: string; first: FriendRelation }) {
  const router = useRouter(), [relation, setRelation] = useState(first), [busy, setBusy] = useState(false), { label, send, done } = RELATIONS[relation];
  async function talk() {
    setBusy(true);
    if (!await attempt(async () => router.push(`${CHAT}/${(await openFriendChat(memberId)).id}`))) setBusy(false);
  }
  if (relation === "FRIEND") return <><p className={s.relation}>{label}</p><Button variant="danger" disabled={busy} onClick={() => void talk()}>채팅하기</Button></>;
  if (!send) return <p className={s.relation}>{label}</p>;
  async function press() {
    setBusy(true);
    if (await attempt(async () => setRelation((await send!(memberId)).relation))) toast(done!);
    setBusy(false);
  }
  return <Button variant="danger" disabled={busy} onClick={press}>{label}</Button>;
}

function About({ introduction, interests, memberId, mine }: { introduction: Introduction | null; interests: string[]; memberId: string; mine: boolean }) {
  const links = introduction ? LINK_FIELDS.flatMap(({ key, label }) => { const url = introduction[key]; return url ? [{ label, url }] : []; }) : [];
  const empty = !links.length && !introduction?.about && !interests.length;
  return (
    <>
      {empty ? <p className={c.none}>{mine ? "프로필을 고쳐서 나를 소개해 보세요." : "소개를 공개하면 여기에서 볼 수 있어요."}</p> : null}
      {links.length > 0 ? (
        <ul className={s.links}>
          {links.map(({ label, url }) => <li key={label}><a href={url} target="_blank" rel="noopener noreferrer nofollow">{label}</a></li>)}
        </ul>
      ) : null}
      {introduction?.about ? <section className={s.sec}><h2>자기소개</h2><p className={s.about}>{introduction.about}</p></section> : null}
      {interests.length > 0 ? <section className={s.sec}><h2>관심 분야</h2><p>{interests.join(" · ")}</p></section> : null}
      {mine || !introduction ? null : <ProfileReport memberId={memberId} />}
    </>
  );
}

/** 휴대폰의 머리줄 */
function Bar({ name }: { name?: string }) {
  const goBack = useGoBack();
  return <header className={feed.bar} data-own-bar=""><button type="button" aria-label="뒤로" onClick={goBack}><Glyph name="back" /></button><b aria-hidden="true">{name}</b></header>;
}

function Profile({ profile, photos }: { profile: FeedProfile; photos: boolean }) {
  const { member, mine, relation, introduction, interests, postCount, hasStory, storySeen } = profile, id = member.memberId;
  const path = usePathname(), here = `/members/${id}`, asked = useOwn(path === here, useSearchParams().get("tab")), goBack = useGoBack();
  const tabs: { value: Tab; label: string; glyph: "grid" | "bookmark" | "card" }[] = [{ value: "photos", label: "사진", glyph: "grid" }, ...(mine ? [{ value: "saved" as const, label: "저장", glyph: "bookmark" as const }] : []), { value: "about", label: "소개", glyph: "card" }];
  const tab = tabs.find((it) => it.value === asked)?.value ?? "photos";
  const load = useCallback((cursor?: string | null) => getMemberFeedPosts(id, cursor), [id]);
  const face = <span className={feed.face}><Avatar code={member.avatar} photo={member.photoUrl} size={102} /></span>;
  return (
    <div className={`${n.page} ${feed.tone} ${photos ? s.wide : ""}`}>
      <div className={s.top}><BackLink className={`${n.back} hit`} /></div>
      {photos ? <Bar name={member.name} /> : null}
      <header className={s.head}>
        <div className={s.avatar}>{hasStory ? <Link href={`/community/stories/${id}`} scroll={false} className={feed.ring} data-seen={storySeen || undefined} aria-label={mine ? "내 스토리 보기" : `${member.name} 님의 스토리 보기`} onClick={(e) => e.currentTarget.focus({ preventScroll: true })}>{face}</Link> : face}</div>
        <div className={s.title}><h1>{member.name}</h1>{photos && !mine ? <FeedMenu target={{ kind: "members", id }} mine={false} anonymous={false} reportable={introduction !== null} onGone={() => { markGone(id); goBack(); }} /> : null}</div>
        <p className={s.school}>{[member.admissionYear && `${member.admissionYear}학번`, member.major].filter(Boolean).join(" · ")}</p>
        {photos ? <p className={s.count}>게시물 <b>{postCount.toLocaleString("ko-KR")}</b></p> : null}
        {introduction?.headline ? <p className={s.headline}>{introduction.headline}</p> : null}
        {photos ? <div className={s.acts}>{mine ? <><Link href="/me#profile" className={ui.btn}>프로필 고치기</Link><Link href="/community/upload" scroll={false} className={ui.btn}>사진 올리기</Link></> : <FriendButton memberId={id} first={relation} />}</div> : null}
      </header>
      {photos ? (
        <>
          {mine ? <><MyOfficials /><UploadCard /></> : null}
          <div className={s.tabs} role="group" aria-label="프로필에서 볼 것 고르기">
            {/* 고른 탭을 주소에 두어, 사진을 보고 뒤로 오면 보던 탭이 그대로다 */}
            {tabs.map((it) => <button key={it.value} type="button" aria-label={it.label} title={it.label} aria-pressed={it.value === tab} onClick={() => history.replaceState(null, "", it.value === "photos" ? here : `${here}?tab=${it.value}`)}><Glyph name={it.glyph} /></button>)}
          </div>
          {tab === "photos" ? <PhotoGrid load={load} empty={mine ? <NoPhotos about="올린 사진이 여기에 모여요." /> : <p className={c.none}>사진을 올리면 여기에 모여요.</p>} /> : null}
          {tab === "saved" ? <PhotoGrid load={getSavedFeedPosts} empty={<p className={c.none}>마음에 드는 사진을 저장해 보세요. 저장한 사진은 나만 볼 수 있어요.</p>} /> : null}
          {tab === "photos" && !mine && relation !== "FRIEND" ? <p className={s.hint}>친구가 되면 친구에게만 보인 사진도 볼 수 있어요.</p> : null}
        </>
      ) : null}
      {!photos || tab === "about" ? <About introduction={introduction} interests={interests} memberId={id} mine={mine} /> : null}
    </div>
  );
}

/** 학생의 프로필. 커뮤니티 이용에 동의했으면 올린 사진도 모아 보고, 아니면 공개한 소개만 본다 */
export default function MemberPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const me = useMe(), photos = me.communityConsented;
  const [profile, setProfile] = useState<FeedProfile | null>(null);
  const [error, setError] = useState<{ missing: boolean; message: string } | null>(null);
  useEffect(() => {
    let alive = true;
    const load = photos ? getFeedProfile(id) : getPublicProfile(id).then(({ introduction, interests, ...member }): FeedProfile => ({ member: { memberId: id, ...member }, mine: me.id === id, relation: "NONE", introduction, interests, postCount: 0, hasStory: false, storySeen: true }));
    load.then(
      (found) => { if (alive) setProfile(found); },
      (err) => {
        // 주소가 회원 번호 모양이 아니면 400이다
        const known = err instanceof ApiError;
        if (alive) setError({ missing: known && (err.status === 404 || err.status === 400), message: known ? err.message : "잠시 뒤 다시 시도해 주세요." });
      });
    return () => { alive = false; };
  }, [id, me.id, photos]);

  if (error) return error.missing ? <Missing title="프로필을 찾지 못했어요" /> : <LoadFailed title="프로필을 불러오지 못했어요" desc={error.message} />;
  if (!profile) return (
    <div className={`${n.page} ${photos ? s.wide : ""}`} aria-busy="true">
      <div className={s.top}><BackLink className={`${n.back} hit`} /></div>
      {photos ? <Bar /> : null}
      <Waiting>
        <div className={s.head}>
          <div className={s.avatar}><Skeleton w="100%" h="100%" radius="full" /></div>
          <div className={s.title}><Skeleton w="7em" /></div>
          <p className={s.school}><Skeleton w="12em" /></p>
        </div>
      </Waiting>
    </div>
  );
  return <Suspense><Profile key={id} profile={profile} photos={photos} /></Suspense>;
}
