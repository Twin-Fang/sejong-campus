"use client";

import Link from "next/link";
import { Icon } from "@/components/Icon";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getBoards, getPopularPosts, getPosts, type PostSummary } from "@/lib/api";
import { ago, postHref } from "@/lib/community";
import { GATHER_BOARD_ID } from "@/lib/gather";
import { MARKET_BOARD_ID } from "@/lib/market";
import { useLoad } from "@/lib/useLoad";
import community from "../community.module.css";
import { Head } from "./Head";
import h from "./home.module.css";

const NEW_POSTS = 4, FEW = 4;
// 장터와 같이 하기의 글은 그 구역에 나온다. 빼고도 새 글이 남도록 넉넉히 받는다
const withoutMarket = (posts: PostSummary[]) => posts.filter((p) => p.boardId !== MARKET_BOARD_ID && p.boardId !== GATHER_BOARD_ID);
export const loadLatest = () => getPosts({}, "", 0, 50).then((page) => withoutMarket(page.content));
const loadPopular = () => getPopularPosts().then(withoutMarket);

function Lead({ post, label }: { post: PostSummary; label: string }) {
  return (
    <>
      <h2 className={h.label}>{label}</h2>
      <Link href={postHref(post)} className={h.lead}>
        <strong>{post.title}</strong>
        <p>{post.preview}</p>
        <span>
          <span>{post.boardName} · {post.author} · {ago(post.createdAt)}</span>
          <span aria-label={`좋아요 ${post.likeCount}개`}><Icon name="heart" size={16} />{post.likeCount}</span>
          <span aria-label={`댓글 ${post.commentCount}개`}><Icon name="chat" size={16} />{post.commentCount}</span>
        </span>
      </Link>
    </>
  );
}

export function PostRows({ posts }: { posts: PostSummary[] }) {
  return (
    <ul className={h.rows}>
      {posts.map((p) => (
        <li key={p.id}>
          <Link href={postHref(p)}>
            <span><strong>{p.title}</strong><small>{p.boardName} · {ago(p.createdAt)}</small></span>
            <span aria-label={`댓글 ${p.commentCount}개`}><Icon name="chat" size={16} />{p.commentCount}</span>
          </Link>
        </li>
      ))}
    </ul>
  );
}

/** 글이 적을 때만 보인다. 누르면 그 게시판을 고른 글쓰기가 열린다. */
function Starters() {
  const { value, error, retry } = useLoad(getBoards);
  return (
    <section>
      <h2 className={h.title}>이야기를 시작해 보세요</h2>
      {error ? <SectionFailed className={community.none} message={`게시판을 불러오지 못했어요. ${error}`} onRetry={retry} /> : (
        <ul className={h.rows}>
          {value ? value.filter((b) => b.writable && b.space === "UNIVERSITY").slice(0, 2).map((b) => (
            <li key={b.id}><Link href={`/community/write?board=${b.id}`}><span><strong>{b.name}</strong><small>{b.description}</small></span><Icon name="pen" size={22} /></Link></li>
          )) : <WaitingRows count={2} />}
        </ul>
      )}
    </section>
  );
}

const WaitingRows = ({ count }: { count: number }) => Array.from({ length: count }, (_, i) => <li key={i}><div><span><strong><Skeleton w="60%" /></strong><small><Skeleton w="35%" /></small></span></div></li>);

/** 인기 글과 새 글. 인기 글이 없으면 가장 새 글이 큰 자리에 온다. */
export function Posts() {
  const popular = useLoad(loadPopular), latest = useLoad(loadLatest);
  if (popular.error && latest.error) return <SectionFailed className={community.none} message={`글을 불러오지 못했어요. ${latest.error}`} onRetry={() => { popular.retry(); latest.retry(); }} />;
  if ((!popular.value && !popular.error) || (!latest.value && !latest.error)) {
    return (
      <Waiting>
        <section><p className={h.label}><Skeleton w="7em" /></p><div className={h.lead}><strong><Skeleton w="80%" /></strong><p><Skeleton /></p><span><Skeleton w="45%" /></span></div></section>
        <section><ul className={h.rows}><WaitingRows count={NEW_POSTS} /></ul></section>
      </Waiting>
    );
  }
  const best = popular.value ?? [], fresh = (latest.value ?? []).filter((p) => !best.some((it) => it.id === p.id));
  // 인기 글을 받지 못했으면 그 자리에 안내를 두고, 새 글을 인기 글 자리로 올리지 않는다
  const raised = !best.length && !popular.error, rest = fresh.slice(raised ? 1 : 0).slice(0, NEW_POSTS);
  return (
    <>
      {popular.error ? <section><SectionFailed className={community.none} message={`인기 글을 불러오지 못했어요. ${popular.error}`} onRetry={popular.retry} /></section> : null}
      {best.length ? (
        <section>
          <Lead post={best[0]} label="이번 주 인기 글" />
          {best.length > 1 ? <ol className={h.ranks} start={2}>{best.slice(1).map((p, i) => <li key={p.id}><Link href={postHref(p)}><b>{i + 2}</b><span>{p.title}</span><small>좋아요 {p.likeCount}</small></Link></li>)}</ol> : null}
        </section>
      ) : null}
      {raised && fresh.length ? <section><Lead post={fresh[0]} label="새 글" />{rest.length ? <PostRows posts={rest} /> : null}</section> : null}
      {latest.error || (!raised && rest.length) ? (
        <section>
          <Head title="새 글" more="게시판" href="/community/boards" />
          {latest.error ? <SectionFailed className={community.none} message={`새 글을 불러오지 못했어요. ${latest.error}`} onRetry={latest.retry} /> : <PostRows posts={rest} />}
        </section>
      ) : null}
      {latest.value && best.length + fresh.length < FEW ? <Starters /> : null}
    </>
  );
}
