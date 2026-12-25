"use client";

import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, use, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { LeaveGuard } from "@/components/LeaveGuard";
import m from "@/components/market/market.module.css";
import { Missing } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import { saveClubPost, type Club, type ClubPost, type ClubPostType } from "@/lib/api";
import { seoulToday } from "@/lib/club";
import { attempt } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";
import s from "../../../../clubs.module.css";
import { ImagePicker } from "../../../../ImagePicker";
import { ManagedClub } from "../../ManagedClub";

const NEW = "new";

/** 모집 글과 소식 쓰기. old를 주면 고친다 */
function PostForm({ club, type, old }: { club: Club; type: ClubPostType; old?: ClubPost }) {
  const router = useRouter(), recruit = type === "RECRUIT";
  const [today] = useState(seoulToday);
  const [title, setTitle] = useKept("title", old?.title ?? ""), [content, setContent] = useKept("content", old?.content ?? "");
  const [startsOn, setStartsOn] = useKept("startsOn", old?.startsOn ?? (recruit ? today : "")), [endsOn, setEndsOn] = useKept("endsOn", old?.endsOn ?? "");
  const [always, setAlways] = useKept("always", recruit && !!old && !old.endsOn);
  const [target, setTarget] = useKept("target", old?.target ?? ""), [applyMethod, setApplyMethod] = useKept("applyMethod", old?.applyMethod ?? ""), [linkUrl, setLinkUrl] = useKept("linkUrl", old?.linkUrl ?? "");
  const [image, setImage] = useKept("image", old?.image ?? null), [sending, setSending] = useState(false);
  const link = linkUrl.trim(), last = always ? "" : endsOn, badUrl = !!link && !link.startsWith("https://"), badDates = !!startsOn && !!last && last < startsOn;
  const filled = recruit ? !!startsOn && (always || !!last) && (!!applyMethod.trim() || !!link) : !!content.trim();
  const ready = !!title.trim() && filled && !badUrl && !badDates && !sending;
  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (!ready) return;
    setSending(true);
    const body = {
      type, title: title.trim(), content: content.trim(), startsOn: startsOn || null, endsOn: last || null, target: recruit ? target.trim() || null : null,
      applyMethod: recruit ? applyMethod.trim() || null : null, linkUrl: link || null, imageFileId: image?.id ?? null,
    };
    if (await attempt(() => saveClubPost(club.id, old?.id ?? null, body))) {
      toast(old ? "글을 고쳤어요" : "글을 올렸어요");
      router.replace(`/clubs/${club.id}/manage`);
    } else setSending(false);
  }
  return (
    <form className={`${c.form} ${m.form}`} onSubmit={send}>
      <LeaveGuard now={[title, content, startsOn, endsOn, always, target, applyMethod, linkUrl, image]}
        from={[old?.title ?? "", old?.content ?? "", old?.startsOn ?? (recruit ? today : ""), old?.endsOn ?? "", recruit && !!old && !old.endsOn, old?.target ?? "", old?.applyMethod ?? "", old?.linkUrl ?? "", old?.image ?? null]} />
      <BackLink className={`${c.back} hit`} />
      <h1>{recruit ? "모집 글" : "소식"} {old ? "고치기" : "쓰기"}</h1>
      <p className={m.tip}>{club.name} 이름으로 올라가고 누구나 볼 수 있어요.</p>
      <TextField label="제목" maxLength={60} value={title} onChange={(e) => setTitle(e.target.value)} />
      <div className={s.dates} style={{ marginTop: 20 }}>
        <TextField label={recruit ? "시작하는 날" : "열리는 날 (없어도 돼요)"} type="date" value={startsOn} onChange={(e) => setStartsOn(e.target.value)} />
        {always ? null : <TextField label={recruit ? "끝나는 날" : "끝나는 날 (없어도 돼요)"} type="date" min={startsOn} value={endsOn} onChange={(e) => setEndsOn(e.target.value)} />}
      </div>
      {badDates ? <p className={m.error} role="alert">끝나는 날은 시작하는 날과 같거나 뒤여야 해요.</p> : null}
      {recruit ? (
        <>
          <label className={s.check} style={{ marginTop: 8 }}><input type="checkbox" checked={always} onChange={(e) => setAlways(e.target.checked)} />언제든 지원할 수 있어요</label>
          <TextField label="대상 (없어도 돼요)" placeholder="세종대 재학생 누구나" maxLength={100} value={target} onChange={(e) => setTarget(e.target.value)} />
          <label className={m.area}>지원 방법<textarea maxLength={300} rows={3} placeholder="구글폼을 내면 문자로 알려 드려요" value={applyMethod} onChange={(e) => setApplyMethod(e.target.value)} /></label>
        </>
      ) : null}
      <TextField label={recruit ? "지원 링크" : "링크 (없어도 돼요)"} type="url" placeholder="https://" maxLength={500} value={linkUrl} onChange={(e) => setLinkUrl(e.target.value)} />
      {badUrl ? <p className={m.error} role="alert">https://로 시작하는 주소를 적어 주세요.</p> : recruit ? <p className={m.tip}>지원 방법과 지원 링크 가운데 하나만 있어도 돼요.</p> : null}
      <label className={m.area}>{recruit ? "내용 (없어도 돼요)" : "내용"}<textarea maxLength={3000} rows={8} value={content} onChange={(e) => setContent(e.target.value)} /></label>
      <h2>포스터</h2>
      <ImagePicker label="포스터" purpose="CLUB_POST_IMAGE" image={image} onChange={setImage} />
      <div className={c.dock}><Button type="submit" variant="main" disabled={!ready}>{sending ? "보내고 있어요" : old ? "고친 글 저장하기" : recruit ? "모집 글 올리기" : "소식 올리기"}</Button></div>
    </form>
  );
}

function PostPage({ id, postId }: { id: string; postId: string }) {
  const asked = useSearchParams().get("type") === "NEWS" ? "NEWS" : "RECRUIT";
  return (
    <ManagedClub id={id}>
      {(club) => {
        if (postId === NEW) return <PostForm club={club} type={asked} />;
        const old = club.posts.find((it) => it.id === postId);
        return old ? <PostForm club={club} type={old.type} old={old} /> : <Missing title="글을 찾지 못했어요" />;
      }}
    </ManagedClub>
  );
}

export default function ClubPostPage({ params }: { params: Promise<{ id: string; postId: string }> }) {
  const { id, postId } = use(params);
  return <Suspense><PostPage id={id} postId={postId} /></Suspense>;
}
