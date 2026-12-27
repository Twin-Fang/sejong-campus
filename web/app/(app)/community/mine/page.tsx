"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { Suspense, useState, type ReactNode } from "react";
import { Button } from "@/components/Button";
import s from "@/components/community/community.module.css";
import { PostRow, PostRowsSkeleton } from "@/components/community/PostRow";
import { GatherRow, RowsSkeleton } from "@/components/gather/GatherRow";
import g from "@/components/gather/gather.module.css";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getCommunityNotifications, getMyGatherings, getMyPosts, getScraps, type CommunityNotification, type Gathering, type PageOf, type PostSummary } from "@/lib/api";
import { ago, attempt } from "@/lib/community";
import { GATHER, hasMet, isFull } from "@/lib/gather";
import { useLoad } from "@/lib/useLoad";
import { ACTIVITY } from "../service";
import { markAllRead, markRead, useUnread } from "../unread";

const loadGather = () => Promise.all([getMyGatherings("mine"), getMyGatherings("joined")]).then((pages) => pages.map((it) => it.content));
const loadFirst = () => getCommunityNotifications(0);

function Alerts({ first }: { first: PageOf<CommunityNotification> }) {
  const [found, setFound] = useState(first), [pages, setPages] = useState(1), unread = useUnread();
  const rows = found.content;
  const more = () => attempt(async () => {
    const next = await getCommunityNotifications(pages);
    setFound({ ...next, content: [...rows, ...next.content.filter((n) => !rows.some((r) => r.id === n.id))] });
    setPages(pages + 1);
  });
  async function readAll() {
    if (await markAllRead()) setFound((now) => ({ ...now, content: now.content.map((n) => ({ ...n, read: true })) }));
  }
  if (!rows.length) return <p className={s.none}>내 글이나 댓글에 답이 달리면 여기에 모여요.</p>;
  return (
    <>
      {unread || rows.some((n) => !n.read) ? <div className={s.readAll}><Button variant="link" onClick={readAll}>모두 읽기</Button></div> : null}
      <ul className={s.alerts}>
        {rows.map((n) => (
          <li key={n.id} data-new={n.read ? undefined : ""}>
            <Link href={`/community/${n.postId}`} onClick={() => { if (!n.read) markRead(n.id); }}>
              <strong>{n.author} 님이 {n.type === "REPLY" ? "내 댓글에 답글을" : "내 글에 댓글을"} 남겼어요</strong>
              <p>{n.content}</p>
              <small>{n.postTitle} · {ago(n.createdAt)}</small>
            </Link>
          </li>
        ))}
      </ul>
      {pages * 20 < found.page.totalElements ? <div className={s.more}><Button onClick={more}>알림 더 보기</Button></div> : null}
    </>
  );
}

function AlertsTab() {
  const { value, error, retry } = useLoad(loadFirst);
  if (error) return <SectionFailed className={s.none} message={`알림을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return <Waiting><ul className={s.alerts}>{[...THREE, 3, 4].map((i) => <li key={i}><a><strong><Skeleton w="65%" /></strong><p><Skeleton w="85%" /></p><small><Skeleton w="10em" /></small></a></li>)}</ul></Waiting>;
  return <Alerts first={value} />;
}

/** 내가 쓴 글이나 스크랩한 글. name은 불러오지 못했을 때 부르는 이름이고, children은 글이 없을 때 보인다 */
function PostsTab({ load, name, children }: { load: () => Promise<PageOf<PostSummary>>; name: string; children: ReactNode }) {
  const { value, error, retry } = useLoad(load);
  if (error) return <SectionFailed className={s.none} message={`${name}을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return <Waiting><PostRowsSkeleton /></Waiting>;
  if (!value.content.length) return <div className={s.none}>{children}</div>;
  return <ul className={s.rows}>{value.content.map((p) => <PostRow key={p.id} post={p} showBoard />)}</ul>;
}

/** 참여한 글에서 지금 어떤지. 끝난 글은 줄이 까닭을 적는다 */
const joinedNote = (item: Gathering) => (item.applied ? (item.finished || isFull(item) ? "글쓴이가 다른 학생과 함께하기로 했어요" : "글쓴이가 고르고 있어요") : undefined);
/** 올린 글에서 지금 할 일 */
const mineNote = (item: Gathering) => (item.applicantCount && !item.finished && !hasMet(item) && !isFull(item) ? `${item.applicantCount}명이 지원했어요. 함께할 학생을 골라 주세요` : undefined);

function GatherTab() {
  const { value, error, retry } = useLoad(loadGather);
  if (error) return <SectionFailed className={s.none} message={`같이 하기의 글을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return <RowsSkeleton />;
  const [mine, joined] = value;
  if (!mine.length && !joined.length) return <div className={s.none}><p>올린 글과 참여한 글을 여기에서 모아 봐요.</p><Link href={GATHER} className={ui.btn}>같이 하기 보기</Link></div>;
  return [{ title: "올린 글", items: mine, note: mineNote }, { title: "참여한 글", items: joined, note: joinedNote }].filter(({ items }) => items.length).map(({ title, items, note }) => (
    <section key={title} className={g.mine}><h2>{title}</h2><ul className={g.rows}>{items.map((it) => <li key={it.id}><GatherRow item={it} note={note(it)} /></li>)}</ul></section>
  ));
}

function Activity() {
  const tab = useSearchParams().get("tab"), posts = tab === "posts", scraps = tab === "scraps", gather = tab === "gather", unread = useUnread();
  // 고른 탭을 주소에 두어, 글을 보고 뒤로 오면 보던 탭이 그대로다
  const show = (next: string) => history.replaceState(null, "", next);
  return (
    <div className={s.notices}>
      <header><h1>내 활동</h1></header>
      <div className={s.tabs} role="group" aria-label="내 활동 고르기">
        <button type="button" aria-pressed={!posts && !scraps && !gather} onClick={() => show(ACTIVITY)}>알림{unread ? ` ${unread}` : ""}</button>
        <button type="button" aria-pressed={posts} onClick={() => show(`${ACTIVITY}?tab=posts`)}>내가 쓴 글</button>
        <button type="button" aria-pressed={scraps} onClick={() => show(`${ACTIVITY}?tab=scraps`)}>스크랩한 글</button>
        <button type="button" aria-pressed={gather} onClick={() => show(`${ACTIVITY}?tab=gather`)}>같이 하기</button>
      </div>
      {gather ? <GatherTab />
        : posts ? <PostsTab key="posts" load={getMyPosts} name="내가 쓴 글"><p>첫 글을 써 보세요.</p><Link href="/community/write" className={ui.btn}>글쓰기</Link></PostsTab>
        : scraps ? <PostsTab key="scraps" load={getScraps} name="스크랩한 글"><p>글 아래의 스크랩을 누르면 여기에 모여요.</p><Link href="/community/boards" className={ui.btn}>게시판 보기</Link></PostsTab>
        : <AlertsTab />}
    </div>
  );
}

export default function ActivityPage() {
  return <Suspense><Activity /></Suspense>;
}
