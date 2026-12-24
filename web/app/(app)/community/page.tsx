"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { PostRow } from "@/components/community/PostRow";
import { CommunityTabs } from "@/components/community/CommunityTabs";
import s from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import { getBoards, getPopularPosts, getPosts, getUnreadCount, type Board, type PageOf, type PostSummary } from "@/lib/api";
import { attempt, BOARD_HOMES, reasonOf } from "@/lib/community";

/** 한 게시판(없으면 전체)의 글. 게시판이나 검색어가 바뀌면 key로 새로 그린다. */
function PostList({ board, query }: { board: string | null; query: string }) {
  const [found, setFound] = useState<PageOf<PostSummary> | null>(null);
  const [error, setError] = useState(""), [pages, setPages] = useState(1), [loading, setLoading] = useState(false);
  useEffect(() => {
    let alive = true;
    getPosts(board, query, 0).then((page) => { if (alive) setFound(page); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [board, query]);
  async function more() {
    setLoading(true);
    await attempt(async () => {
      const next = await getPosts(board, query, pages);
      // 그사이 새 글이 올라오면 앞에서 본 글이 다음 쪽에 또 온다
      setFound((now) => ({ ...next, content: [...(now?.content ?? []), ...next.content.filter((p) => !now?.content.some((q) => q.id === p.id))] }));
      setPages(pages + 1);
    });
    setLoading(false);
  }
  if (error) return <div className={s.none}><p>글을 불러오지 못했어요. {error}</p><Button onClick={() => location.reload()}>다시 시도하기</Button></div>;
  if (!found) return <ul className={s.rows} inert>{THREE.map((i) => <li key={i}><div className={s.row}><strong><Skeleton w="60%" /></strong><p><Skeleton /></p><span className={s.meta}><Skeleton w="45%" /></span></div></li>)}</ul>;
  if (!found.content.length) return <p className={s.none}>{query ? "맞는 글을 찾지 못했어요. 다른 낱말로 검색해 보세요." : "첫 글을 써 보세요."}</p>;
  return (
    <>
      <ul className={s.rows}>{found.content.map((p) => <PostRow key={p.id} post={p} showBoard={!board} />)}</ul>
      {pages * 20 < found.page.totalElements ? <div className={s.more}><Button disabled={loading} onClick={more}>글 더 보기</Button></div> : null}
    </>
  );
}

function Community() {
  const params = useSearchParams(), router = useRouter();
  const board = params.get("board"), query = params.get("q") ?? "";
  const [boards, setBoards] = useState<Board[]>([]), [popular, setPopular] = useState<PostSummary[]>([]), [unread, setUnread] = useState(0);
  const [searching, setSearching] = useState(query !== "");
  useEffect(() => {
    void attempt(() => Promise.all([getBoards().then(setBoards), getPopularPosts().then(setPopular), getUnreadCount().then((r) => setUnread(r.count))]));
  }, []);
  const writable = boards.find((b) => b.id === board)?.writable ?? true;
  function show(nextBoard: string | null, nextQuery: string) {
    // 책 장터와 연구실 모집은 따로 만든 화면에서 본다
    const home = nextBoard && BOARD_HOMES[nextBoard];
    if (home) return router.push(home);
    const next = new URLSearchParams();
    if (nextBoard) next.set("board", nextBoard);
    if (nextQuery) next.set("q", nextQuery);
    router.replace(next.size ? `/community?${next}` : "/community", { scroll: false });
  }
  function search(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    show(board, String(new FormData(e.currentTarget).get("q")).trim());
  }
  function toggleSearch() {
    if (searching && query) show(board, "");
    setSearching(!searching);
  }
  return (
    <div className={s.page}>
      <CommunityTabs current="/community" />
      <header className={s.head}>
        <h1>커뮤니티</h1>
        <button type="button" className={s.iconButton} aria-label={searching ? "검색 닫기" : "글 검색"} aria-expanded={searching} onClick={toggleSearch}><Icon name={searching ? "no" : "search"} /></button>
        <Link href="/community/notifications" className={s.iconButton} data-new={unread ? "" : undefined} aria-label={unread ? `알림함, 읽지 않은 알림 ${unread}개` : "알림함"}><Icon name="bell" /></Link>
        {writable ? <Link href={board ? `/community/write?board=${board}` : "/community/write"} className={s.write}><Icon name="pen" size={20} />글쓰기</Link> : null}
      </header>
      {searching ? <form className={s.search} role="search" onSubmit={search}><input name="q" type="search" autoFocus defaultValue={query} aria-label="검색할 낱말" placeholder="제목이나 내용으로 찾아보세요" /><Button type="submit">검색하기</Button></form> : null}
      <div className={s.chips} role="group" aria-label="게시판 고르기">
        <Chip selected={!board} onClick={() => show(null, query)}>전체</Chip>
        {boards.map((b) => <Chip key={b.id} selected={b.id === board} onClick={() => show(b.id, query)}>{b.name}</Chip>)}
      </div>
      {writable ? null : <p className={s.boardNote}>올해 입학한 학번만 글을 쓸 수 있어요. 댓글은 누구나 달 수 있어요.</p>}
      {popular.length && !board && !query ? (
        <section className={s.popular}>
          <h2>인기 글</h2>
          <ol>{popular.map((p) => <li key={p.id}><Link href={`/community/${p.id}`}><span>{p.title}</span><small>좋아요 {p.likeCount}</small></Link></li>)}</ol>
        </section>
      ) : null}
      <section className={s.list} aria-label="글 목록"><PostList key={`${board}/${query}`} board={board} query={query} /></section>
    </div>
  );
}

// 게시판과 검색어를 주소에 두어, 글을 보고 뒤로 오면 보던 목록이 그대로다
export default function CommunityPage() {
  return <Suspense><Community /></Suspense>;
}
