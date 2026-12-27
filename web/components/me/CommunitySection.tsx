"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import account from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { PostRow } from "@/components/community/PostRow";
import s from "@/components/community/community.module.css";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { deleteBlock, getBlocks, getMyComments, getMyPosts, type Block, type MyComment, type PostSummary } from "@/lib/api";
import { ago, attempt, reasonOf } from "@/lib/community";
import { useMe } from "@/lib/me";

type Mine = { posts: PostSummary[]; comments: MyComment[]; blocks: Block[] };

/** 커뮤니티 활동: 내가 쓴 글, 내 댓글, 차단한 학생과 계정 */
export function CommunitySection() {
  const { communityConsented } = useMe();
  const [mine, setMine] = useState<Mine | null>(null), [error, setError] = useState("");
  useEffect(() => {
    if (!communityConsented) return;
    Promise.all([getMyPosts(), getMyComments(), getBlocks()]).then(
      ([posts, comments, blocks]) => setMine({ posts: posts.content, comments: comments.content, blocks }), (err) => setError(reasonOf(err)));
  }, [communityConsented]);
  if (!communityConsented) return <div className={s.none}><p>커뮤니티에 글을 쓰면 여기에 모여요.</p><Link href="/community" className={ui.btn}>커뮤니티 가기</Link></div>;
  if (error) return <SectionFailed className={s.none} message={`커뮤니티 활동을 불러오지 못했어요. ${error}`} />;
  if (!mine) return null;
  async function unblock(id: string) {
    if (await attempt(() => deleteBlock(id))) setMine((now) => now && { ...now, blocks: now.blocks.filter((b) => b.id !== id) });
  }
  return (
    <div className={s.mine}>
      <section>
        <h2>내가 쓴 글</h2>
        {mine.posts.length ? <ul className={s.rows}>{mine.posts.map((p) => <PostRow key={p.id} post={p} showBoard />)}</ul> : <p className={account.none}>글을 쓰면 여기에 모여요.</p>}
      </section>
      <section>
        <h2>내 댓글</h2>
        {mine.comments.length ? (
          <ul className={s.rows}>{mine.comments.map((c) => <li key={c.id}><Link href={`/community/${c.postId}`} className={s.row}><strong>{c.content}</strong><span className={s.meta}><span>{c.postTitle} · {ago(c.createdAt)}</span></span></Link></li>)}</ul>
        ) : <p className={account.none}>댓글을 쓰면 여기에 모여요.</p>}
      </section>
      <section>
        <h2>차단한 학생과 계정</h2>
        {mine.blocks.length ? <ul className={s.blocks}>{mine.blocks.map((b) => <li key={b.id}><span>{b.author}<small>{ago(b.createdAt)} 차단했어요</small></span><Button onClick={() => unblock(b.id)}>차단 풀기</Button></li>)}</ul>
          : <p className={account.none}>글이나 댓글의 점 세 개를 누르면 차단할 수 있어요.</p>}
      </section>
    </div>
  );
}
