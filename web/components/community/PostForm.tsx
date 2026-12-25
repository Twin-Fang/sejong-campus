"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { useGoBack } from "@/components/BackLink";
import { Chip } from "@/components/Chip";
import { Icon } from "@/components/Icon";
import { LeaveGuard } from "@/components/LeaveGuard";
import { SectionFailed } from "@/components/state/AppStates";
import { createPost, getBoards, putPost, type AuthorDisplay, type Board, type Post } from "@/lib/api";
import { attempt, canWrite, DISPLAYS, myLabel, SPACES, topicOf } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { useMe } from "@/lib/me";
import { useLoad } from "@/lib/useLoad";
import { AttachButtons, AttachmentList } from "./AttachmentField";
import s from "./community.module.css";
import f from "./postForm.module.css";
import { Sheet } from "./Sheet";

// 관리자가 공간을 정하지 않은 게시판도 글을 쓰고 고칠 수 있어야 한다
const NO_SPACE = "NONE", GROUPS = [...SPACES, { value: NO_SPACE, label: "그 밖" }];

/** 글쓰기와 고치기. post를 주면 고친다. boardId와 space는 보던 게시판과 공간이다. 이름 표시는 올린 뒤에 바꿀 수 없어서 새 글에서만 고른다. */
export function PostForm({ post, boardId, space }: { post?: Post; boardId?: string | null; space?: string | null }) {
  const me = useMe(), router = useRouter(), goBack = useGoBack("/community");
  const { value: boards = [], error, retry } = useLoad(getBoards);
  const [board, setBoard] = useKept("board", post?.boardId ?? boardId ?? null);
  const [title, setTitle] = useKept("title", post?.title ?? ""), [content, setContent] = useKept("content", post?.content ?? "");
  const [display, setDisplay] = useKept<AuthorDisplay>("display", "PARTIAL");
  const [files, setFiles] = useKept("files", post?.files ?? []), [uploading, setUploading] = useState(false);
  const [sending, setSending] = useState(false), [picking, setPicking] = useState<"board" | "name" | null>(null);
  // 해가 바뀌어 새로 쓸 수 없어도, 전에 쓴 글은 그 게시판에서 고친다
  const choices = boards.filter((b) => canWrite(b) || b.id === post?.boardId);
  const groupOf = (b: Board) => b.space ?? NO_SPACE, chosen = choices.find((b) => b.id === board);
  const group = chosen && groupOf(chosen);
  // 보던 공간의 게시판을 맨 위에 둔다
  const groups = [...GROUPS.filter((g) => g.value === space), ...GROUPS.filter((g) => g.value !== space)]
    .map((g) => ({ ...g, topics: choices.filter((b) => groupOf(b) === g.value) })).filter((g) => g.topics.length);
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
  const where = !chosen ? "어디에 올릴까요?" : group === NO_SPACE ? topicOf(chosen) : `${GROUPS.find((g) => g.value === group)?.label} · ${topicOf(chosen)}`;
  return (
    <form className={`${s.form} ${f.form}`} onSubmit={send}>
      {/* 새 글에서 게시판만 고른 것은 적은 것으로 보지 않는다 */}
      <LeaveGuard now={[title, content, files, post && board]} from={[post?.title ?? "", post?.content ?? "", post?.files ?? [], post?.boardId]} />
      <header className={f.head}>
        <button type="button" className={s.iconButton} aria-label="닫기" onClick={goBack}><Icon name="no" /></button>
        <h1>{post ? "글 고치기" : "글쓰기"}</h1>
        <button type="submit" disabled={!ready}>{sending ? "올리고 있어요" : "올리기"}</button>
      </header>
      {error ? <SectionFailed className={s.none} message={`게시판을 불러오지 못했어요. ${error}`} onRetry={retry} />
        : <button type="button" className={f.where} aria-haspopup="dialog" onClick={() => setPicking("board")}>{where}<Icon name="down" size={18} /></button>}
      <input className={`${s.title} ${f.title}`} aria-label="제목" placeholder="제목을 적어 보세요" maxLength={100} value={title} onChange={(e) => setTitle(e.target.value)} />
      <textarea className={`${s.body} ${f.body}`} aria-label="내용" placeholder={chosen?.description || "내용을 적어 보세요"} maxLength={10000} value={content} onChange={(e) => setContent(e.target.value)} />
      <div className={f.attached}><AttachmentList files={files} onChange={setFiles} busy={uploading} /></div>
      <div className={f.tools}>
        <AttachButtons files={files} onChange={setFiles} busy={uploading} onBusy={setUploading} />
        {post ? null : <button type="button" className={f.who} aria-haspopup="dialog" aria-label={`이름 표시 ${DISPLAYS.find((d) => d.value === display)?.label}`} onClick={() => setPicking("name")}>{DISPLAYS.find((d) => d.value === display)?.label}<Icon name="down" size={16} /></button>}
      </div>
      {picking === "board" ? (
        <Sheet title="어디에 올릴까요?" onClose={() => setPicking(null)}>
          <div className={f.topics}>
            {groups.map((g) => (
              <section key={g.value}>
                <h3>{g.label}</h3>
                <div role="group" aria-label={`${g.label} 게시판`}>{g.topics.map((b) => <Chip key={b.id} selected={b === chosen} onClick={() => { setBoard(b.id); setPicking(null); }}>{topicOf(b)}</Chip>)}</div>
              </section>
            ))}
          </div>
        </Sheet>
      ) : null}
      {picking === "name" ? (
        <Sheet title="이름을 어떻게 보여 줄까요?" desc="올린 뒤에는 이름 표시를 바꿀 수 없어요." onClose={() => setPicking(null)}>
          {DISPLAYS.map((d) => <button key={d.value} type="button" aria-pressed={d.value === display} onClick={() => { setDisplay(d.value); setPicking(null); }}><span>{d.label}<small>{myLabel(me, d.value)}</small></span>{d.value === display ? <Icon name="check" /> : null}</button>)}
        </Sheet>
      ) : null}
    </form>
  );
}
