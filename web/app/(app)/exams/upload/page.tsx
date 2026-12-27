"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useState, type FormEvent } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { AttachmentField } from "@/components/community/AttachmentField";
import e from "@/components/exam/exam.module.css";
import { LeaveGuard } from "@/components/LeaveGuard";
import { InstructorField } from "@/components/review/InstructorField";
import s from "@/components/review/review.module.css";
import { CoursePickSkeleton } from "@/components/review/ReviewSkeleton";
import { LoadFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, createExam, getCreditRewards, getWritableCourses, type Attachment, type CreditRewards, type ExamKind, type WritableCourses } from "@/lib/api";
import { KINDS } from "@/lib/exam";
import { useKept } from "@/lib/kept";
import { toast, toastError } from "@/lib/toast";

const ACCEPT = ".pdf,.jpg,.jpeg,.png";

/** 족보 올리기. 들은 과목을 고른 다음 종류, 교수, 설명, 파일을 넣는다. */
export default function UploadExamPage() {
  const router = useRouter();
  const [found, setFound] = useState<WritableCourses | null>(null);
  const [error, setError] = useState("");
  const [picked, setPicked] = useKept<WritableCourses["courses"][number] | null>("picked", null);
  const [kind, setKind] = useKept<ExamKind | null>("kind", null);
  const [instructor, setInstructor] = useKept("instructor", "");
  const [description, setDescription] = useKept("description", "");
  const [files, setFiles] = useKept<Attachment[]>("files", []);
  const [uploading, setUploading] = useState(false);
  const [busy, setBusy] = useState(false);
  const [rewards, setRewards] = useState<CreditRewards | null>(null);
  // 금액은 안내일 뿐이라 받지 못하면 보이지 않고, 올리기는 그대로 할 수 있다
  useEffect(() => { getCreditRewards().then(setRewards, () => setRewards(null)); }, []);
  useEffect(() => { getWritableCourses().then(setFound, (err) => setError(err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.")); }, []);

  const reward = rewards && (rewards.examUpload || rewards.examLike) ? (
    <p className={s.about}>{[
      rewards.examUpload ? `올리면 ${rewards.examUpload.toLocaleString("ko-KR")}크레딧을 받아요. 과목마다 한 번 받을 수 있어요.` : "",
      rewards.examLike ? `산 학생이 좋아요를 누를 때마다 ${rewards.examLike.toLocaleString("ko-KR")}크레딧을 더 받아요.` : "",
    ].filter(Boolean).join(" ")}</p>
  ) : null;

  const guard = <LeaveGuard now={[kind, description, files]} from={[null, "", []]} />;
  if (error) return <LoadFailed title="들은 과목을 불러오지 못했어요" desc={error} />;
  if (!found) return <CoursePickSkeleton title="어떤 과목의 자료예요?" />;
  if (!picked) {
    return (
      <div className={s.page}>
        {guard}
        <BackLink className={`${s.back} hit`} />
        <h1>어떤 과목의 자료예요?</h1>
        {reward}
        {!found.received ? <>
          <p className={s.about}>학교에서 성적과 시간표를 받으면 들은 과목의 자료를 올릴 수 있어요.</p>
          <Link href="/me#grades" className={`${ui.btn} ${ui.main} ${s.go}`}>성적과 시간표 받기</Link>
        </> : found.courses.length ? (
          <ul className={s.list}>
            {found.courses.map((it) => <li key={it.courseNumber}><button type="button" className={s.course} onClick={() => { setPicked(it); setInstructor(""); }}><span><b>{it.name}</b><small>{it.termName}</small></span></button></li>)}
          </ul>
        ) : <p className={s.about}>수업을 들으면 여기에서 고를 수 있어요.</p>}
      </div>
    );
  }
  async function submit(ev: FormEvent) {
    ev.preventDefault();
    if (!picked || !kind) return;
    setBusy(true);
    try {
      const { id } = await createExam({ kind, courseNumber: picked.courseNumber, instructor: instructor.trim(), description: description.trim(), fileIds: files.map((it) => it.id) });
      toast("자료를 올렸어요");
      router.replace(`/exams/${id}`);
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 올리지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setBusy(false);
    }
  }
  const ready = kind && instructor.trim() && description.trim() && files.length && !uploading;
  return (
    <div className={s.page}>
      {guard}
      <h1>{picked.name}<small>{picked.termName}</small></h1>
      {reward}
      <form className={s.form} onSubmit={(ev) => void submit(ev)}>
        <fieldset><legend>자료 종류</legend><p>{KINDS.map(([key, label]) => <Chip key={key} selected={kind === key} onClick={() => setKind(key)}>{label}</Chip>)}</p></fieldset>
        <InstructorField courseNumber={picked.courseNumber} value={instructor} onChange={setInstructor} />
        <label className={s.text}>어떤 자료예요?<textarea rows={4} maxLength={500} placeholder="중간고사인지 기말고사인지, 풀이가 있는지 적어 주세요" value={description} onChange={(ev) => setDescription(ev.target.value)} /><small>{description.length} / 500</small></label>
        <AttachmentField purpose="EXAM_MATERIAL" accept={ACCEPT} files={files} onChange={setFiles} onBusy={setUploading} />
        <p className={e.notice}>PDF와 사진을 올릴 수 있어요. 첫 파일의 첫 장은 흐리게 미리 보여요. 저작권자가 삭제를 요청하면 바로 숨기고, 삭제가 확정되면 올리기 보상과 번 크레딧을 회수해요.</p>
        <Button variant="main" type="submit" disabled={!ready || busy}>자료 올리기</Button>
        <Button variant="link" onClick={() => setPicked(null)}>다른 과목 고르기</Button>
      </form>
    </div>
  );
}
