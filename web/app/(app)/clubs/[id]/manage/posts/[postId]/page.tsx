"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, use, useCallback, useState } from "react";
import { FormSkeleton } from "@/components/community/PostSkeleton";
import { LeaveGuard } from "@/components/LeaveGuard";
import m from "@/components/market/market.module.css";
import { Missing } from "@/components/state/AppStates";
import { StateScreen } from "@/components/state/StateScreen";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { clubApi, type Club, type ClubPost, type ClubPostType, type RecruitPeriod } from "@/lib/api";
import { APPLY_TYPES, checkPost, postFields, recruitPeriod, toPostInput } from "@/lib/club";
import { isSelecting, PROCESSES } from "@/lib/interview";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { ClubFailed } from "../../../../ClubFailed";
import { ClubForm } from "../../../../ClubForm";
import s from "../../../../clubs.module.css";
import { ImagePicker } from "../../../../ImagePicker";
import { Questions } from "../../../../Questions";
import { ManagedClub } from "../../ManagedClub";

const NEW = "new";

/** 모집 글과 소식 쓰기. old를 주면 고친다. locked면 이미 지원한 학생이 있어 지원 방법과 질문을 바꿀 수 없다. selecting이면 뽑기 시작해서 뽑는 방식을 바꿀 수 없다. leader(회장과 부회장)가 아니면 모집 기간을 바꿀 수 없다 */
function PostForm({ club, type, old, locked = false, selecting = false, leader }: { club: Club; type: ClubPostType; old?: ClubPost; locked?: boolean; selecting?: boolean; leader: boolean }) {
  const router = useRouter(), recruit = type === "RECRUIT";
  const [first] = useState(() => postFields(type, old));
  const [kept, setInput] = useKept("post", first), fixed = recruit && !leader;
  // 적어 두었던 글에 그사이 바뀐 기간이 남아 있을 수 있어 기간은 저장된 것을 쓴다
  const input = fixed ? { ...kept, startsOn: first.startsOn, startsTime: first.startsTime, endsOn: first.endsOn, endsTime: first.endsTime, always: first.always } : kept, { title, content, startsOn, startsTime, endsOn, endsTime, always, target, applyType, applyMethod, linkUrl, image, questions, recruitProcess } = input;
  const set = (next: Partial<typeof first>) => setInput((before) => ({ ...before, ...next }));
  const byLink = recruit && applyType === "LINK", { badUrl, badDates, ready } = checkPost(type, input);
  async function save() {
    await clubApi.savePost(club.id, old?.id ?? null, toPostInput(type, input));
    toast(old ? "글을 고쳤어요" : "글을 올렸어요");
    router.replace(`/clubs/${club.id}/manage/${recruit ? "recruits" : "posts"}`);
  }
  return (
    <ClubForm title={`${recruit ? "모집 글" : "소식"} ${old ? "고치기" : "쓰기"}`} submit={old ? "고친 글 저장하기" : recruit ? "모집 글 올리기" : "소식 올리기"} ready={ready} onSubmit={save}>
      <LeaveGuard now={[input]} from={[first]} />
      <p className={m.tip}>{club.name} 이름으로 올라가고 누구나 볼 수 있어요.</p>
      <TextField label="제목" maxLength={60} value={title} onChange={(e) => set({ title: e.target.value })} />
      {fixed ? <p className={m.tip}>모집 기간: {recruitPeriod(old as RecruitPeriod)}<br />모집 기간은 회장과 부회장이 바꿀 수 있어요.</p> : <div className={s.dates} style={{ marginTop: 20 }}>
        <TextField label={recruit ? "시작하는 날" : "열리는 날 (없어도 돼요)"} type="date" value={startsOn} onChange={(e) => set({ startsOn: e.target.value })} />
        {recruit ? <TextField label="시작하는 시각" type="time" value={startsTime} onChange={(e) => set({ startsTime: e.target.value })} /> : null}
        {always ? null : <TextField label={recruit ? "끝나는 날" : "끝나는 날 (없어도 돼요)"} type="date" min={startsOn} value={endsOn} onChange={(e) => set({ endsOn: e.target.value })} />}
        {recruit && !always ? <TextField label="끝나는 시각" type="time" value={endsTime} onChange={(e) => set({ endsTime: e.target.value })} /> : null}
      </div>}
      {badDates ? <p className={m.error} role="alert">{recruit ? "끝나는 때는 시작하는 때보다 뒤여야 해요." : "끝나는 날은 시작하는 날과 같거나 뒤여야 해요."}</p> : null}
      {recruit ? (
        <>
          {fixed ? null : <label className={s.check} style={{ marginTop: 8 }}><input type="checkbox" checked={always} onChange={(e) => set({ always: e.target.checked })} />언제든 지원할 수 있어요</label>}
          <TextField label="대상 (없어도 돼요)" placeholder="세종대 재학생 누구나" maxLength={100} value={target} onChange={(e) => set({ target: e.target.value })} />
          <fieldset className={s.options} style={{ marginTop: 20 }} disabled={locked}>
            <legend>지원을 어떻게 받을까요?</legend>
            {APPLY_TYPES.map((it) => <label key={it.value} className={s.option}><input type="radio" name="applyType" checked={applyType === it.value} onChange={() => set({ applyType: it.value })} /><span>{it.label}<small>{it.about}</small></span></label>)}
          </fieldset>
          {locked ? <p className={m.tip}>이미 지원한 학생이 있어서 지원 방법과 질문은 바꿀 수 없어요.</p> : null}
          {applyType === "IN_APP" ? (
            <>
              <fieldset className={s.options} style={{ marginTop: 20 }} disabled={selecting}>
                <legend>어떻게 뽑을까요?</legend>
                {PROCESSES.map((it) => <label key={it.value} className={s.option}><input type="radio" name="recruitProcess" checked={recruitProcess === it.value} onChange={() => set({ recruitProcess: it.value })} /><span>{it.label}<small>{it.about}</small></span></label>)}
              </fieldset>
              <p className={m.tip}>{selecting ? "이미 결과를 보냈거나 면접 시간을 열어서 뽑는 방식은 바꿀 수 없어요." : "첫 결과를 보내거나 면접 시간을 열기 전까지 바꿀 수 있어요."}</p>
              <Questions questions={questions} disabled={locked} onChange={(next) => set({ questions: next })} />
            </>
          )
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
function EditInApp({ club, old, leader }: { club: Club; old: ClubPost; leader: boolean }) {
  const { value: found, failure } = useLoad(useCallback(() => clubApi.getApplications(club.id, old.id), [club.id, old.id]));
  if (failure) return <ClubFailed failure={failure} what="모집 글을" />;
  return found ? <PostForm club={club} type={old.type} old={old} locked={found.summary.total > 0} selecting={isSelecting(found)} leader={leader} /> : <FormSkeleton />;
}

function PostPage({ id, postId }: { id: string; postId: string }) {
  const asked = useSearchParams().get("type") === "NEWS" ? "NEWS" : "RECRUIT";
  return (
    <ManagedClub id={id}>
      {(club, _, grade) => {
        const leader = grade !== "STAFF";
        if (postId === NEW && asked === "RECRUIT" && !leader) return <StateScreen tabs art="gone" title="모집 글은 회장과 부회장이 쓸 수 있어요" desc="올라온 모집 글의 내용은 함께 고칠 수 있어요." main={<Link href={`/clubs/${id}/manage/recruits`} className={`${ui.btn} ${ui.main}`}>모집과 지원서 보기</Link>} />;
        if (postId === NEW) return <PostForm club={club} type={asked} leader={leader} />;
        const old = club.posts.find((it) => it.id === postId);
        if (!old) return <Missing title="글을 찾지 못했어요" />;
        return old.applyType === "IN_APP" ? <EditInApp club={club} old={old} leader={leader} /> : <PostForm club={club} type={old.type} old={old} leader={leader} />;
      }}
    </ManagedClub>
  );
}

export default function ClubPostPage({ params }: { params: Promise<{ id: string; postId: string }> }) {
  const { id, postId } = use(params);
  return <Suspense><PostPage id={id} postId={postId} /></Suspense>;
}
