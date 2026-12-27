"use client";

import Link from "next/link";
import { useState, type ReactNode } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import type { FeedPageOf, FeedPost } from "@/lib/api";
import { attempt } from "@/lib/community";
import { settlePosts, useChanges, useFresh } from "@/lib/feed";
import s from "./feed.module.css";
import { Glyph } from "./Glyph";
import { Photo } from "./Photo";

/** 피드 글을 이어서 받는다. load는 렌더할 때마다 바뀌지 않는 함수여야 한다 */
export function usePosts(load: (cursor?: string | null) => Promise<FeedPageOf>) {
  const [first] = useState(() => () => load().then((page) => { settlePosts(page.posts); return page; }));
  const { value, setValue, error, retry } = useFresh(first), { livePosts } = useChanges(), [loading, setLoading] = useState(false);
  async function more() {
    if (!value) return;
    setLoading(true);
    await attempt(async () => {
      const next = await load(value.nextCursor);
      settlePosts(next.posts);
      setValue({ posts: [...value.posts, ...next.posts.filter((p) => !value.posts.some((q) => q.id === p.id))], nextCursor: next.nextCursor });
    });
    setLoading(false);
  }
  return { posts: value && livePosts(value.posts), error, retry, more: value?.nextCursor ? <div className={c.more}><Button disabled={loading} onClick={more}>사진 더 보기</Button></div> : null };
}

const Tile = ({ post }: { post: FeedPost }) => (
  <li>
    <Link href={`/community/feed/${post.id}`} scroll={false} onClick={(e) => e.currentTarget.focus({ preventScroll: true })}>
      {post.photos[0] ? <Photo photo={post.photos[0]} alt={post.content.slice(0, 60) || `${post.author.name} 님의 사진`} /> : null}
      {post.audience === "FRIENDS" ? <i className={s.left} role="img" aria-label="친구에게만"><Icon name="people" size={20} /></i> : null}
      {post.photos.length > 1 ? <i role="img" aria-label={`사진 ${post.photos.length}장`}><Icon name="layers" size={20} /></i> : null}
      <span className={s.shade}><span><Glyph name="heart" size={19} /><span className={s.unseen}>좋아요</span>{post.likeCount}</span>{post.commentCount ? <span><Glyph name="comment" size={19} /><span className={s.unseen}>댓글</span>{post.commentCount}</span> : null}</span>
    </Link>
  </li>
);

/** 프로필에서 사진을 모아 본다 */
export function PhotoGrid({ load, empty }: { load: (cursor?: string | null) => Promise<FeedPageOf>; empty: ReactNode }) {
  const { posts, error, retry, more } = usePosts(load);
  if (error) return <SectionFailed className={c.none} message={`사진을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!posts) return <Waiting><ul className={s.grid}>{THREE.map((i) => <li key={i}><Skeleton h="100%" /></li>)}</ul></Waiting>;
  return posts.length ? <><ul className={s.grid}>{posts.map((it) => <Tile key={it.id} post={it} />)}</ul>{more}</> : empty;
}
