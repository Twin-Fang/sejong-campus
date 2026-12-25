"use client";

import { useRouter } from "next/navigation";
import { useCallback, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { SectionFailed } from "@/components/state/AppStates";
import { createPost, getBoards, putPost, type AuthorDisplay, type Board, type Post } from "@/lib/api";
import { attempt, BOARD_HOMES, DISPLAYS, myLabel, reasonOf } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { useMe } from "@/lib/me";
import { AttachmentField } from "./AttachmentField";
import s from "./community.module.css";

/** 글쓰기와 고치기. post를 주면 고친다. 이름 표시는 올린 뒤에 바꿀 수 없어서 새 글에서만 고른다. */
export function PostForm({ post, boardId }: { post?: Post; boardId?: string | null }) {
  const me = useMe(), router = useRouter();
  const [boards, setBoards] = useState<Board[]>([]);
  const [board, setBoard] = useKept("board", post?.boardId ?? boardId ?? null);
  const [title, setTitle] = useKept("title", post?.title ?? ""), [content, setContent] = useKept("content", post?.content ?? "");
  const [display, setDisplay] = useKept<AuthorDisplay>("display", "PARTIAL");
  const [files, setFiles] = useKept("files", post?.files ?? []), [uploading, setUploading] = useState(false);
  const [sending, setSending] = useState(false);
  const [boardsError, setBoardsError] = useState("");
  const loadBoards = useCallback(() => getBoards().then((found) => { setBoards(found.filter((b) => !BOARD_HOMES[b.id])); setBoardsError(""); }, (err) => setBoardsError(reasonOf(err))), []);
  useEffect(() => { void loadBoards(); }, [loadBoards]);
  // 해가 바뀌어 새로 쓸 수 없어도, 전에 쓴 글은 그 게시판에서 고친다
  const choices = boards.filter((b) => b.writable || b.id === post?.boardId);
  const ready = choices.some((b) => b.id === board) && title.trim() !== "" && content.trim() !== "" && !sending && !uploading;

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
  const hint = boards.find((b) => b.id === board)?.description;
  return (
    <form className={s.form} onSubmit={send}>
      <BackLink className={`${s.back} hit`} />
      <h1>{post ? "글 고치기" : "글쓰기"}</h1>
      {boardsError ? <SectionFailed message={`게시판을 불러오지 못했어요. ${boardsError}`} onRetry={() => void loadBoards()} /> : (
        <div className={s.chips} role="group" aria-label="게시판 고르기">
          {choices.map((b) => <Chip key={b.id} selected={b.id === board} onClick={() => setBoard(b.id)}>{b.name}</Chip>)}
        </div>
      )}
      <input className={s.title} aria-label="제목" placeholder="제목을 적어 보세요" maxLength={100} value={title} onChange={(e) => setTitle(e.target.value)} />
      <textarea className={s.body} aria-label="내용" placeholder={hint ?? "게시판을 고르고 내용을 적어 보세요"} maxLength={10000} value={content} onChange={(e) => setContent(e.target.value)} />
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
