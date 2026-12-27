"use client";

import Link from "next/link";
import { Icon } from "@/components/Icon";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getBoards, getPopularPosts, getPosts, getRecentCourseReviews, type Board, type CourseReview, type PostSummary } from "@/lib/api";
import { StarRow } from "@/components/review/StarRow";
import { ago, BOARD_HOMES, postHref } from "@/lib/community";
import { coursePath } from "@/lib/courseReview";
import { GATHER_BOARD_ID } from "@/lib/gather";
import { MARKET_BOARD_ID } from "@/lib/market";
import { useLoad } from "@/lib/useLoad";
import community from "../community.module.css";
import { WriterFace } from "../WriterFace";
import { Head } from "./Head";
import h from "./home.module.css";
import s from "./posts.module.css";

const BOARD_ROWS = 6, FEW = 4, REVIEWS = 3;
// 장터와 같이 하기의 글은 그 구역에 나온다. 빼고도 새 글이 남도록 넉넉히 받는다
const withoutMarket = (posts: PostSummary[]) => posts.filter((p) => p.boardId !== MARKET_BOARD_ID && p.boardId !== GATHER_BOARD_ID);
export const loadLatest = () => getPosts({}, "", 0, 50).then((page) => withoutMarket(page.content));
const loadReviews = () => getRecentCourseReviews(0).then(({ content }) => content.slice(0, REVIEWS));
const loadPopular = () => getPopularPosts().then(withoutMarket);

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

/** 게시판마다 한 줄. 새 글의 제목이 옆에 붙고, 누르면 그 게시판으로 간다. 요즘 글이 없으면 게시판 설명이 대신한다. */
function Boards({ boards, latest }: { boards: Board[]; latest: PostSummary[] }) {
  return (
    <ul className={s.boards}>
      {boards.filter((b) => b.space && !BOARD_HOMES[b.id]).map((b) => <li key={b.id}><Link href={`/community/boards?board=${b.id}`}><strong>{b.name}</strong><span>{latest.find((p) => p.boardId === b.id)?.title ?? b.description}</span></Link></li>)}
    </ul>
  );
}

function PopularCard({ post }: { post: PostSummary }) {
  return (
    <li>
      <Link href={postHref(post)} className={s.card}>
        <span className={s.by}><WriterFace size={20} /><b>{post.author}</b><small>{ago(post.createdAt)}</small></span>
        <strong>{post.title}</strong>
        <p>{post.preview}</p>
        <span className={s.under}>
          <small>{post.boardName}</small>
          {post.likeCount ? <span data-like="" aria-label={`좋아요 ${post.likeCount}개`}><Icon name="heart" size={15} />{post.likeCount}</span> : null}
          {post.commentCount ? <span aria-label={`댓글 ${post.commentCount}개`}><Icon name="chat" size={15} />{post.commentCount}</span> : null}
        </span>
      </Link>
    </li>
  );
}

const ReviewCard = ({ review }: { review: CourseReview }) => (
  <li><Link href={coursePath(review.courseNumber, review.instructor)} className={s.card}><StarRow value={review.rating} /><strong>{review.courseName} : {review.instructor}</strong><p>{review.content}</p></Link></li>
);

/** 게시판 바로 가기, 인기 글, 최근 강의평. */
export function Posts() {
  const boards = useLoad(getBoards), latest = useLoad(loadLatest), popular = useLoad(loadPopular), reviews = useLoad(loadReviews);
  const retryBoards = () => { boards.retry(); latest.retry(); };
  return (
    <>
      <section className={s.part}>
        <Head title="게시판" more="더 보기" href="/community/boards" />
        {boards.error ? <SectionFailed className={community.none} message={`게시판을 불러오지 못했어요. ${boards.error}`} onRetry={retryBoards} />
          : boards.value && (latest.value || latest.error) ? <Boards boards={boards.value} latest={latest.value ?? []} />
          : <Waiting><ul className={s.boards}>{Array.from({ length: BOARD_ROWS }, (_, i) => <li key={i}><a><strong><Skeleton w="5em" /></strong><span><Skeleton w="70%" /></span></a></li>)}</ul></Waiting>}
      </section>
      {popular.error ? <section><SectionFailed className={community.none} message={`인기 글을 불러오지 못했어요. ${popular.error}`} onRetry={popular.retry} /></section>
        : popular.value?.length ? <section className={s.part}><h2 className={h.title}>이번 주 인기 글</h2><ul className={s.cards}>{popular.value.map((p) => <PopularCard key={p.id} post={p} />)}</ul></section> : null}
      {reviews.error ? <section><SectionFailed className={community.none} message={`최근 강의평을 불러오지 못했어요. ${reviews.error}`} onRetry={reviews.retry} /></section>
        : reviews.value?.length ? <section className={s.part}><Head title="최근 강의평" more="더 보기" href="/reviews" /><ul className={s.cards}>{reviews.value.map((it) => <ReviewCard key={it.id} review={it} />)}</ul></section> : null}
      {latest.value && latest.value.length < FEW ? <Starters /> : null}
    </>
  );
}
