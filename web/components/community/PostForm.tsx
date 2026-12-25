"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { SectionFailed } from "@/components/state/AppStates";
import { createPost, getBoards, putPost, type AuthorDisplay, type Board, type Post } from "@/lib/api";
import { attempt, canWrite, DISPLAYS, myLabel, SPACES, topicOf } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { useMe } from "@/lib/me";
import { useLoad } from "@/lib/useLoad";
import { AttachmentField } from "./AttachmentField";
import s from "./community.module.css";

// 관리자가 공간을 정하지 않은 게시판도 글을 쓰고 고칠 수 있어야 한다
const NO_SPACE = "NONE", GROUPS = [...SPACES, { value: NO_SPACE, label: "그 밖" }];

/** 글쓰기와 고치기. post를 주면 고친다. boardId와 space는 보던 게시판과 공간이다. 이름 표시는 올린 뒤에 바꿀 수 없어서 새 글에서만 고른다. */
export function PostForm({ post, boardId, space }: { post?: Post; boardId?: string | null; space?: string | null }) {
  const me = useMe(), router = useRouter();
  const { value: boards = [], error, retry } = useLoad(getBoards);
  const [board, setBoard] = useKept("board", post?.boardId ?? boardId ?? null);
  const [picked, setPicked] = useKept("picked", space ?? null);
  const [title, setTitle] = useKept("title", post?.title ?? ""), [content, setContent] = useKept("content", post?.content ?? "");
  const [display, setDisplay] = useKept<AuthorDisplay>("display", "PARTIAL");
  const [files, setFiles] = useKept("files", post?.files ?? []), [uploading, setUploading] = useState(false);
  const [sending, setSending] = useState(false);
  // 해가 바뀌어 새로 쓸 수 없어도, 전에 쓴 글은 그 게시판에서 고친다
  const choices = boards.filter((b) => canWrite(b) || b.id === post?.boardId);
  const groupOf = (b: Board) => b.space ?? NO_SPACE, chosen = choices.find((b) => b.id === board);
  // 고른 게시판이 있으면 그 공간이고, 없으면 방금 누른 공간이다
  const group = chosen ? groupOf(chosen) : picked, topics = choices.filter((b) => groupOf(b) === group);
  const ready = !!chosen && title.trim() !== "" && content.trim() !== "" && !sending && !uploading;

  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (!ready || board === null) return;
    setSending(true);
    const body = { boardId: board, title, content, fileIds: files.map((f) => f.id) };
    let id = post?.id;
    const ok = await attempt(async () => {
      if (id) await putPost(id, body);
      else ({ id } = await createPost({ ...body, authorDisplay: display }));
    });
    if (ok) router.replace(`/community/${id}`);
    else setSending(false);
  }
  return (
    <form className={s.form} onSubmit={send}>
      <BackLink className={`${s.back} hit`} />
      <h1>{post ? "글 고치기" : "글쓰기"}</h1>
      {error ? <SectionFailed className={s.none} message={`게시판을 불러오지 못했어요. ${error}`} onRetry={retry} /> : (
        <div className={s.pick}>
          <div className={s.chips} role="group" aria-label="공간 고르기">
            {GROUPS.filter((g) => choices.some((b) => groupOf(b) === g.value)).map((g) => <Chip key={g.value} selected={g.value === group} onClick={() => { if (g.value !== group) { setPicked(g.value); setBoard(null); } }}>{g.label}</Chip>)}
          </div>
          {topics.length ? (
            <div className={s.chips} role="group" aria-label="주제 고르기">
              {topics.map((b) => <Chip key={b.id} selected={b === chosen} onClick={() => setBoard(b.id)}>{topicOf(b)}</Chip>)}
            </div>
          ) : null}
        </div>
      )}
      <input className={s.title} aria-label="제목" placeholder="제목을 적어 보세요" maxLength={100} value={title} onChange={(e) => setTitle(e.target.value)} />
      <textarea className={s.body} aria-label="내용" placeholder={chosen?.description || "공간과 주제를 고르고 내용을 적어 보세요"} maxLength={10000} value={content} onChange={(e) => setContent(e.target.value)} />
      <AttachmentField files={files} onChange={setFiles} onBusy={setUploading} />
      {post ? null : (
        <section className={s.display}>
          <h2>이름을 어떻게 보여 줄까요?</h2>
          <div className={s.seg} role="group" aria-label="이름 표시 고르기">
            {DISPLAYS.map((d) => <button key={d.value} type="button" aria-pressed={d.value === display} onClick={() => setDisplay(d.value)}>{d.label}</button>)}
          </div>
          <b>{myLabel(me, display)}</b>
          <p>올린 뒤에는 이름 표시를 바꿀 수 없어요.</p>
        </section>
      )}
      <div className={s.dock}><Button type="submit" variant="main" disabled={!ready}>{sending ? "올리고 있어요" : post ? "고친 글 올리기" : "올리기"}</Button></div>
    </form>
  );
}
