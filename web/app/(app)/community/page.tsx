"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { Button } from "@/components/Button";
import s from "@/components/community/community.module.css";
import { PostRow } from "@/components/community/PostRow";
import { Icon, type IconName } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import ui from "@/components/ui.module.css";
import { getPopularPosts, getPosts, type PostSummary } from "@/lib/api";
import { BOARD_HOMES, reasonOf } from "@/lib/community";

const NEW_POSTS = 4;
const DOORS: { href: string; label: string; about: string; icon: IconName }[] = [
  { href: "/clubs", label: "동아리", about: "모집 소식과 동아리를 둘러봐요", icon: "flag" },
  { href: "/market", label: "책 장터", about: "다 쓴 책을 학생끼리 사고팔아요", icon: "book" },
];

function NewPosts({ posts }: { posts: PostSummary[] }) {
  if (!posts.length) return <div className={s.none}><p>첫 글을 써 보세요.</p><Link href="/community/write" className={ui.btn}>글쓰기</Link></div>;
  return <ul className={s.rows}>{posts.map((p) => <PostRow key={p.id} post={p} showBoard />)}</ul>;
}

/** 커뮤니티 첫 화면. 인기 글과 새 글을 보고 동아리와 책 장터로 들어간다. */
export default function CommunityPage() {
  const [popular, setPopular] = useState<PostSummary[]>([]), [latest, setLatest] = useState<PostSummary[] | null>(null), [error, setError] = useState("");
  useEffect(() => {
    let alive = true;
    // 인기 글만 받지 못하면 그 구역만 뺀다. 인기 글에 나온 글은 새 글에서 뺀다
    Promise.all([getPosts(null, "", 0), getPopularPosts().catch(() => [])]).then(([page, best]) => {
      if (!alive) return;
      setPopular(best);
      setLatest(page.content.filter((p) => !BOARD_HOMES[p.boardId] && !best.some((it) => it.id === p.id)).slice(0, NEW_POSTS));
    }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, []);
  return (
    <div className={`${s.page} ${s.home}`}>
      <header className={s.head}>
        <h1>커뮤니티</h1>
        <Link href="/community/write" className={s.write}><Icon name="pen" size={20} />글쓰기</Link>
      </header>
      {popular.length ? (
        <section className={s.popular}>
          <h2>인기 글</h2>
          <ol>{popular.map((p) => <li key={p.id}><Link href={`/community/${p.id}`}><span>{p.title}</span><small>좋아요 {p.likeCount}</small></Link></li>)}</ol>
        </section>
      ) : null}
      {latest && !latest.length && popular.length ? null : (
        <section className={s.latest}>
          <h2><Link href="/community/boards" className="hit">새 글<Icon name="arrow" size={20} /></Link></h2>
          {error ? <div className={s.none}><p>글을 불러오지 못했어요. {error}</p><Button onClick={() => location.reload()}>다시 시도하기</Button></div>
            : latest ? <NewPosts posts={latest} />
            : <ul className={s.rows} inert>{THREE.map((i) => <li key={i}><div className={s.row}><strong><Skeleton w="60%" /></strong><p><Skeleton /></p><span className={s.meta}><Skeleton w="45%" /></span></div></li>)}</ul>}
        </section>
      )}
      <section className={s.doors} aria-label="더 둘러보기">
        <ul className={s.rows}>
          {DOORS.map((it) => <li key={it.href}><Link href={it.href} className="hit"><Icon name={it.icon} /><span><strong>{it.label}</strong><small>{it.about}</small></span><Icon name="arrow" size={20} /></Link></li>)}
        </ul>
      </section>
    </div>
  );
}
