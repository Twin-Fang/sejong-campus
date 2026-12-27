"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useCallback } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import ui from "@/components/ui.module.css";
import { clubApi } from "@/lib/api";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import { whenLabel } from "@/lib/when";
import s from "../../../clubs.module.css";
import { ClubFailed } from "../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../ClubSkeleton";
import { People, Remind } from "../../../People";
import { useConfirm } from "../../../useConfirm";
import { useMemberPage } from "../../../useMemberPage";

export default function NoticePage({ params }: { params: Promise<{ id: string; noticeId: string }> }) {
  const { id, noticeId } = use(params), router = useRouter(), { ask, dialog } = useConfirm(), base = `/clubs/${id}/notices`;
  const { found, failure, busy, run } = useMemberPage(id, useCallback((club: string) => clubApi.getNotice(club, noticeId), [noticeId]));
  if (failure) return <ClubFailed failure={failure} what="공지를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { data: notice, managed } = found;
  const remind = () => run(async () => { const { reminded } = await clubApi.remind(id, "notices", noticeId); toast(`${reminded}명에게 다시 알렸어요`); });
  const drop = () => ask({ title: "이 공지를 지울까요?", desc: "지우면 되돌릴 수 없어요.", label: "지우기", run: () => attempt(async () => { await clubApi.deleteNotice(id, noticeId); toast("공지를 지웠어요"); router.replace(base); }) });
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={base} />
      <h1>{notice.title}</h1>
      <p className={s.note}>{[notice.author, whenLabel(notice.createdAt), notice.updatedAt && "고친 공지예요"].filter(Boolean).join(" · ")}</p>
      <p className={s.text}>{notice.content}</p>
      {managed && notice.unread ? (
        <section className={s.section}>
          <h2>{notice.total}명 중 {notice.readCount}명이 읽었어요</h2>
          <People title="아직 읽지 않은 사람" people={notice.unread} />
          <div className={s.acts}>
            <Remind waiting={notice.unread.length} remindedOn={notice.remindedOn} busy={busy} onRemind={() => void remind()} />
            <Link href={`${base}/${noticeId}/edit`} className={ui.btn}>고치기</Link><Button onClick={drop}>지우기</Button>
          </div>
        </section>
      ) : null}
      {dialog}
    </div>
  );
}
