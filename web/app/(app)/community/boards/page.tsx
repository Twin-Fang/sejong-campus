"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { PostRow } from "@/components/community/PostRow";
import s from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { SimilarPosts, useSimilar } from "@/components/Similar";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getBoards, getPosts, getSimilarPosts, type Board, type BoardSpace, type PageOf, type PostSummary } from "@/lib/api";
import { attempt, BOARD_HOMES, canWrite, reasonOf, SPACES, topicOf } from "@/lib/community";
import { useLoad } from "@/lib/useLoad";

const WaitingPosts = () => <ul className={s.rows} inert>{THREE.map((i) => <li key={i}><div className={s.row}><strong><Skeleton w="60%" /></strong><p><Skeleton /></p><span className={s.meta}><Skeleton w="45%" /></span></div></li>)}</ul>;

/** 고른 공간이나 게시판(없으면 전체)의 글. 고른 것이나 검색어가 바뀌면 key로 새로 그린다. */
function PostList({ space, board, query, boards, empty }: { space: BoardSpace | null; board: string | null; query: string; boards: Board[]; empty: string }) {
  const [found, setFound] = useState<PageOf<PostSummary> | null>(null);
  const [error, setError] = useState(""), [pages, setPages] = useState(1), [loading, setLoading] = useState(false);
  const similar = useSimilar(query, (q) => getSimilarPosts({ space, board }, q));
  useEffect(() => {
    let alive = true;
    getPosts({ space, board }, query, 0).then((page) => { if (alive) setFound(page); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [space, board, query]);
  async function more() {
    setLoading(true);
    await attempt(async () => {
      const next = await getPosts({ space, board }, query, pages);
      // 그사이 새 글이 올라오면 앞에서 본 글이 다음 쪽에 또 온다
      setFound((now) => ({ ...next, content: [...(now?.content ?? []), ...next.content.filter((p) => !now?.content.some((q) => q.id === p.id))] }));
      setPages(pages + 1);
    });
    setLoading(false);
  }
  if (error) return <SectionFailed className={s.none} message={`글을 불러오지 못했어요. ${error}`} />;
  if (!found || (!found.content.length && !similar)) return <WaitingPosts />;
  if (!found.content.length && !similar?.length) return <p className={s.none}>{query ? "맞는 글을 찾지 못했어요. 다른 낱말로 검색해 보세요." : empty}</p>;
  // 공간 안에서는 "대학원 자유"를 "자유"로 짧게 부른다
  const labelOf = (id: string) => { const its = space && boards.find((b) => b.id === id); return its ? topicOf(its) : undefined; };
  const rowsOf = (posts: PostSummary[]) => <ul className={s.rows}>{posts.map((p) => <PostRow key={p.id} post={p} showBoard={!board} boardLabel={labelOf(p.boardId)} />)}</ul>;
  return (
    <>
      {rowsOf(found.content)}
      {pages * 20 < found.page.totalElements ? <div className={s.more}><Button disabled={loading} onClick={more}>글 더 보기</Button></div> : null}
      <SimilarPosts items={similar ?? []} alone={!found.content.length}>{rowsOf}</SimilarPosts>
    </>
  );
}

function Boards() {
  const params = useSearchParams(), router = useRouter();
  const asked = params.get("board"), query = params.get("q") ?? "";
  const { value: boards, error, retry } = useLoad(getBoards);
  const [searching, setSearching] = useState(query !== "");
  // 책 장터와 연구실 모집은 따로 만든 화면에서 본다
  const home = asked ? BOARD_HOMES[asked] : undefined;
  useEffect(() => { if (home) router.replace(home); }, [home, router]);
  // 예전 주소에는 공간 없이 게시판만 있다. 숨겼거나 공간이 없는 게시판이면 고를 자리가 없으니 전체를 보인다
  const picked = boards?.find((b) => b.id === asked && b.space);
  const space = picked?.space ?? SPACES.find((it) => it.value === params.get("space"))?.value ?? null;
  // 게시판을 받지 못했어도 주소에 있는 게시판의 글은 보인다
  const board = picked?.id ?? (error ? asked : null);
  const topics = space ? (boards ?? []).filter((b) => b.space === space) : [];
  const writable = !boards || (picked ? canWrite(picked) : !space || topics.some(canWrite));
  const closed = space === "FRESHMAN" && topics.length > 0 && !writable;

  const hrefOf = (path: string, where: Record<string, string | null>) => {
    const next = new URLSearchParams(Object.entries(where).flatMap(([key, value]) => (value ? [[key, value]] : [])));
    return next.size ? `${path}?${next}` : path;
  };
  const show = (next: { space?: BoardSpace | null; board?: string | null; q?: string }) => router.replace(hrefOf("/community/boards", { space, board, q: query, ...next }), { scroll: false });
  function pickTopic(id: string) {
    const special = BOARD_HOMES[id];
    if (special) router.push(special);
    else show({ board: id });
  }
  function search(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    show({ q: String(new FormData(e.currentTarget).get("q")).trim() });
  }
  function toggleSearch() {
    if (searching && query) show({ q: "" });
    setSearching(!searching);
  }
  if (home) return null;
  return (
    <div className={`${s.page} ${s.boards}`}>
      <header className={s.head}>
        <h1>게시판</h1>
        <button type="button" className={`${s.iconButton} ${s.find}`} aria-label={searching ? "검색 닫기" : "글 검색"} aria-expanded={searching} onClick={toggleSearch}><Icon name={searching ? "no" : "search"} /></button>
        {writable ? <Link href={hrefOf("/community/write", { space, board })} className={s.write}><Icon name="pen" size={20} />글쓰기</Link> : null}
      </header>
      {searching ? <form className={s.search} role="search" onSubmit={search}><input name="q" type="search" autoFocus defaultValue={query} aria-label="검색할 낱말" placeholder="제목이나 내용으로 찾아보세요" /><Button type="submit">검색하기</Button></form> : null}
      <div className={s.tabs} role="group" aria-label="공간 고르기">
        {[{ value: null, label: "전체" }, ...SPACES].map((it) => <button key={it.label} type="button" aria-pressed={it.value === space} onClick={() => show({ space: it.value, board: null })}>{it.label}</button>)}
      </div>
      {error ? <div className={s.topicsFailed}><SectionFailed className={s.none} message={`게시판을 불러오지 못했어요. ${error}`} onRetry={retry} /></div> : null}
      {topics.length ? (
        <div className={s.chips} role="group" aria-label="주제 고르기">
          <Chip selected={!board} onClick={() => show({ board: null })}>전체</Chip>
          {topics.map((b) => <Chip key={b.id} selected={b.id === board} onClick={() => pickTopic(b.id)}>{topicOf(b)}</Chip>)}
        </div>
      ) : null}
      {closed ? <p className={s.boardNote}>올해 입학한 학번만 글을 쓸 수 있어요. 댓글은 누구나 달 수 있어요.</p> : null}
      <section className={s.list} aria-label="글 목록">
        {asked && !boards && !error ? <WaitingPosts /> : <PostList key={`${space}/${board}/${query}`} space={space} board={board} query={query} boards={boards ?? []} empty={writable ? "첫 글을 써 보세요." : "글이 올라오면 여기에 모여요."} />}
      </section>
    </div>
  );
}

// 공간, 주제, 검색어를 주소에 두어, 글을 보고 뒤로 오면 보던 목록이 그대로다
export default function BoardsPage() {
  return <Suspense><Boards /></Suspense>;
}
