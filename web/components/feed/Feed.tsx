"use client";

import { useMediaQuery } from "@mantine/hooks";
import Link from "next/link";
import { useState } from "react";
import { Avatar } from "@/components/Avatar";
import c from "@/components/community/community.module.css";
import { Clubs } from "@/components/community/home/Clubs";
import { Head } from "@/components/community/home/Head";
import h from "@/components/community/home/home.module.css";
import { loadLatest, PostRows } from "@/components/community/home/Posts";
import { Icon } from "@/components/Icon";
import { MyOfficials } from "@/components/official/MyOfficials";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getFeedPosts, getFriends, type FeedPost } from "@/lib/api";
import { useMe } from "@/lib/me";
import { useLoad } from "@/lib/useLoad";
import s from "./feed.module.css";
import { usePosts } from "./PhotoGrid";
import { Photos, PostActions, PostHead, PostUploader } from "./PostParts";
import { Stories } from "./Stories";

const LONG = 100;

function Card({ post }: { post: FeedPost }) {
  const [at, setAt] = useState(0), [open, setOpen] = useState(false), { content } = post;
  const long = content.length > LONG || content.split("\n").length > 3;
  return (
    <li>
      <article className={s.card}>
        <PostHead post={post} />
        <Photos post={post} at={at} onAt={setAt} href={`/community/feed/${post.id}`} />
        <PostActions post={post} at={at} />
        {content ? <p className={s.text} data-short={long && !open ? "" : undefined}>{content}</p> : null}
        {long && !open ? <button type="button" className={s.unfold} onClick={() => setOpen(true)}>더 보기</button> : null}
        <PostUploader post={post} />
      </article>
    </li>
  );
}

export function NoPhotos({ about }: { about: string }) {
  return <div className={s.none}><Icon name="photo" size={48} /><b>첫 사진을 올려 보세요</b><p>{about}</p><Link href="/community/upload" scroll={false} className={`${ui.btn} ${ui.danger}`}>사진 올리기</Link></div>;
}

function Posts() {
  const { posts, error, retry, more } = usePosts(getFeedPosts);
  if (error) return <SectionFailed className={c.none} message={`피드를 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!posts) return <Waiting><div className={s.card}><div className={s.by}><Skeleton w="36px" h="36px" /><span><b><Skeleton w="5em" /></b><small><Skeleton w="9em" /></small></span></div><div className={s.photos} style={{ "--ratio": 0.8 } as React.CSSProperties} /></div></Waiting>;
  if (!posts.length) return <NoPhotos about="학교에서 본 풍경이나 오늘 먹은 점심도 좋아요." />;
  return <><ul className={s.cards}>{posts.map((it) => <Card key={it.id} post={it} />)}</ul>{more}</>;
}

function Aside() {
  const me = useMe(), { value: friends } = useLoad(getFriends), { value: latest } = useLoad(loadLatest);
  return (
    <aside className={`${s.aside} ${h.home}`}>
      <Link href={`/members/${me.id}`} className={s.me}><Avatar code={me.avatar} size={48} /><span><b>{me.name}</b>{friends ? <small>친구 {friends.length}명</small> : null}</span></Link>
      <MyOfficials />
      <Clubs always={false} />
      {latest?.length ? <section className={h.side}><Head title="새 글" more="게시판" href="/community/boards" /><PostRows posts={latest.slice(0, 3)} /></section> : null}
    </aside>
  );
}

/** 사진 피드. 넓은 화면에서는 옆에 동아리와 새 글을 둔다 */
export function Feed() {
  const wide = useMediaQuery("(min-width: 1024px)");
  return (
    <div className={s.feed}>
      <div>
        <header className={s.head}><h1>피드</h1><Link href="/community/upload" scroll={false} className={s.add} onClick={(e) => e.currentTarget.focus({ preventScroll: true })}><Icon name="plus" size={22} /><span>사진 올리기</span></Link></header>
        <Stories />
        <Posts />
      </div>
      {wide ? <Aside /> : null}
    </div>
  );
}
