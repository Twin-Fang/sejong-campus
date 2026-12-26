"use client";

import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, use, useCallback, useState } from "react";
import { FormSkeleton } from "@/components/community/PostSkeleton";
import m from "@/components/market/market.module.css";
import { Missing } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import { clubApi, saveClubPost, type Club, type ClubPost, type ClubPostType, type RecruitQuestionInput } from "@/lib/api";
import { APPLY_TYPES, isChoice, seoulToday } from "@/lib/club";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { ClubFailed } from "../../../../ClubFailed";
import { ClubForm } from "../../../../ClubForm";
import s from "../../../../clubs.module.css";
import { ImagePicker } from "../../../../ImagePicker";
import { areQuestionsReady, Questions } from "../../../../Questions";
import { ManagedClub } from "../../ManagedClub";

const NEW = "new";

/** 모집 글과 소식 쓰기. old를 주면 고친다. locked면 이미 지원한 학생이 있어 지원 방법과 질문을 바꿀 수 없다 */
function PostForm({ club, type, old, locked = false }: { club: Club; type: ClubPostType; old?: ClubPost; locked?: boolean }) {
  const router = useRouter(), recruit = type === "RECRUIT";
  const [first] = useState({
    title: old?.title ?? "", content: old?.content ?? "", startsOn: old?.startsOn ?? (recruit ? seoulToday() : ""), endsOn: old?.endsOn ?? "", always: recruit && !!old && !old.endsOn, target: old?.target ?? "",
    applyType: old?.applyType ?? "IN_APP", applyMethod: old?.applyType === "IN_APP" ? "" : old?.applyMethod ?? "", linkUrl: old?.linkUrl ?? "", image: old?.image ?? null,
    questions: old?.questions?.map(({ content, kind, options, required }): RecruitQuestionInput => ({ content, kind, options: options.length ? options : ["", ""], required })) ?? [],
  });
  const [input, setInput] = useKept("post", first), { title, content, startsOn, endsOn, always, target, applyType, applyMethod, linkUrl, image, questions } = input;
  const set = (next: Partial<typeof first>) => setInput((before) => ({ ...before, ...next }));
  const byLink = recruit && applyType === "LINK", link = !recruit || byLink ? linkUrl.trim() : "", last = always ? "" : endsOn, badUrl = !!link && !link.startsWith("https://"), badDates = !!startsOn && !!last && last < startsOn;
  const applicable = applyType === "IN_APP" ? areQuestionsReady(questions) : byLink ? !!link : !!applyMethod.trim();
  const filled = recruit ? !!startsOn && (always || !!last) && applicable : !!content.trim();
  async function save() {
    const inApp = recruit && applyType === "IN_APP";
    await saveClubPost(club.id, old?.id ?? null, {
      type, title: title.trim(), content: content.trim(), startsOn: startsOn || null, endsOn: last || null, target: recruit ? target.trim() || null : null,
      applyType: recruit ? applyType : null, applyMethod: recruit && !inApp ? applyMethod.trim() || null : null, linkUrl: link || null, imageFileId: image?.id ?? null,
      questions: inApp ? questions.map((it) => ({ ...it, content: it.content.trim(), options: isChoice(it.kind) ? it.options.map((option) => option.trim()) : [] })) : [],
    });
    toast(old ? "글을 고쳤어요" : "글을 올렸어요");
    router.replace(`/clubs/${club.id}/manage/${recruit ? "recruits" : "posts"}`);
  }
  return (
    <ClubForm title={`${recruit ? "모집 글" : "소식"} ${old ? "고치기" : "쓰기"}`} submit={old ? "고친 글 저장하기" : recruit ? "모집 글 올리기" : "소식 올리기"} dirty={JSON.stringify(input) !== JSON.stringify(first)} ready={!!title.trim() && filled && !badUrl && !badDates} onSubmit={save}>
      <p className={m.tip}>{club.name} 이름으로 올라가고 누구나 볼 수 있어요.</p>
      <TextField label="제목" maxLength={60} value={title} onChange={(e) => set({ title: e.target.value })} />
      <div className={s.dates} style={{ marginTop: 20 }}>
        <TextField label={recruit ? "시작하는 날" : "열리는 날 (없어도 돼요)"} type="date" value={startsOn} onChange={(e) => set({ startsOn: e.target.value })} />
        {always ? null : <TextField label={recruit ? "끝나는 날" : "끝나는 날 (없어도 돼요)"} type="date" min={startsOn} value={endsOn} onChange={(e) => set({ endsOn: e.target.value })} />}
      </div>
      {badDates ? <p className={m.error} role="alert">끝나는 날은 시작하는 날과 같거나 뒤여야 해요.</p> : null}
      {recruit ? (
        <>
          <label className={s.check} style={{ marginTop: 8 }}><input type="checkbox" checked={always} onChange={(e) => set({ always: e.target.checked })} />언제든 지원할 수 있어요</label>
          <TextField label="대상 (없어도 돼요)" placeholder="세종대 재학생 누구나" maxLength={100} value={target} onChange={(e) => set({ target: e.target.value })} />
          <fieldset className={s.options} style={{ marginTop: 20 }} disabled={locked}>
            <legend>지원을 어떻게 받을까요?</legend>
            {APPLY_TYPES.map((it) => <label key={it.value} className={s.option}><input type="radio" name="applyType" checked={applyType === it.value} onChange={() => set({ applyType: it.value })} /><span>{it.label}<small>{it.about}</small></span></label>)}
          </fieldset>
          {locked ? <p className={m.tip}>이미 지원한 학생이 있어서 지원 방법과 질문은 바꿀 수 없어요.</p> : null}
          {applyType === "IN_APP" ? <Questions questions={questions} disabled={locked} onChange={(next) => set({ questions: next })} />
            : <label className={m.area}>{byLink ? "지원 방법 (없어도 돼요)" : "지원 방법"}<textarea maxLength={300} rows={3} placeholder={byLink ? "구글폼을 내면 문자로 알려 드려요" : "학생회관 동아리방으로 와 주세요"} value={applyMethod} onChange={(e) => set({ applyMethod: e.target.value })} /></label>}
        </>
      ) : null}
      {!recruit || byLink ? <TextField label={recruit ? "지원 링크" : "링크 (없어도 돼요)"} type="url" placeholder="https://" maxLength={500} value={linkUrl} onChange={(e) => set({ linkUrl: e.target.value })} /> : null}
      {badUrl ? <p className={m.error} role="alert">https://로 시작하는 주소를 적어 주세요.</p> : null}
      <label className={m.area}>{recruit ? "내용 (없어도 돼요)" : "내용"}<textarea maxLength={3000} rows={8} value={content} onChange={(e) => set({ content: e.target.value })} /></label>
      <h2>포스터</h2>
      <ImagePicker label="포스터" purpose="CLUB_POST_IMAGE" image={image} onChange={(next) => set({ image: next })} />
    </ClubForm>
  );
}

/** 세종캠퍼스로 받는 글을 고칠 때는 이미 지원한 학생이 있는지 먼저 본다 */
function EditInApp({ club, old }: { club: Club; old: ClubPost }) {
  const { value: found, failure } = useLoad(useCallback(() => clubApi.getApplications(club.id, old.id), [club.id, old.id]));
  if (failure) return <ClubFailed failure={failure} what="모집 글을" />;
  return found ? <PostForm club={club} type={old.type} old={old} locked={found.summary.total > 0} /> : <FormSkeleton />;
}

function PostPage({ id, postId }: { id: string; postId: string }) {
  const asked = useSearchParams().get("type") === "NEWS" ? "NEWS" : "RECRUIT";
  return (
    <ManagedClub id={id}>
      {(club) => {
        if (postId === NEW) return <PostForm club={club} type={asked} />;
        const old = club.posts.find((it) => it.id === postId);
        if (!old) return <Missing title="글을 찾지 못했어요" />;
        return old.applyType === "IN_APP" ? <EditInApp club={club} old={old} /> : <PostForm club={club} type={old.type} old={old} />;
      }}
    </ManagedClub>
  );
}

export default function ClubPostPage({ params }: { params: Promise<{ id: string; postId: string }> }) {
  const { id, postId } = use(params);
  return <Suspense><PostPage id={id} postId={postId} /></Suspense>;
}
