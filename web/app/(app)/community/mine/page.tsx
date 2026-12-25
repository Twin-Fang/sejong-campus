"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { Suspense, useState } from "react";
import { Button } from "@/components/Button";
import s from "@/components/community/community.module.css";
import { PostRow } from "@/components/community/PostRow";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getCommunityNotifications, getMyPosts, type CommunityNotification, type PageOf } from "@/lib/api";
import { ago, attempt } from "@/lib/community";
import { useLoad } from "@/lib/useLoad";
import { ACTIVITY } from "../service";
import { markAllRead, markRead, useUnread } from "../unread";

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

function PostsTab() {
  const { value, error, retry } = useLoad(getMyPosts);
  if (error) return <SectionFailed className={s.none} message={`내가 쓴 글을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return <Waiting><ul className={s.rows}>{THREE.map((i) => <li key={i}><div className={s.row}><strong><Skeleton w="60%" /></strong><p><Skeleton /></p><span className={s.meta}><Skeleton w="45%" /></span></div></li>)}</ul></Waiting>;
  if (!value.content.length) return <div className={s.none}><p>첫 글을 써 보세요.</p><Link href="/community/write" className={ui.btn}>글쓰기</Link></div>;
  return <ul className={s.rows}>{value.content.map((p) => <PostRow key={p.id} post={p} showBoard />)}</ul>;
}

function Activity() {
  const posts = useSearchParams().get("tab") === "posts", unread = useUnread();
  // 고른 탭을 주소에 두어, 글을 보고 뒤로 오면 보던 탭이 그대로다
  const show = (next: string) => history.replaceState(null, "", next);
  return (
    <div className={s.notices}>
      <header><h1>내 활동</h1></header>
      <div className={s.tabs} role="group" aria-label="내 활동 고르기">
        <button type="button" aria-pressed={!posts} onClick={() => show(ACTIVITY)}>알림{unread ? ` ${unread}` : ""}</button>
        <button type="button" aria-pressed={posts} onClick={() => show(`${ACTIVITY}?tab=posts`)}>내가 쓴 글</button>
      </div>
      {posts ? <PostsTab /> : <AlertsTab />}
    </div>
  );
}

export default function ActivityPage() {
  return <Suspense><Activity /></Suspense>;
}
