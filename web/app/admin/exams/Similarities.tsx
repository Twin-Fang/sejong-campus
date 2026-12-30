"use client";

import { Button, Paper } from "@mantine/core";
import { useState } from "react";
import { adminExamPageUrl, dismissExamSimilarity, getExamSimilarities, type AdminExam, type ExamSummary } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { refreshPending } from "../AdminNav";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { useFail } from "../useLoad";
import { Material, Seller } from "./Material";
import e from "./exams.module.css";

/** 다른 학생이 먼저 올린 족보와 내용이 비슷한 족보. 처음 비슷한 쪽을 나란히 보인다. */
export function Similarities({ onRemove }: { onRemove: (exam: ExamSummary, reload: () => void) => void }) {
  const fail = useFail();
  const [busy, setBusy] = useState(false);

  async function dismiss(id: string, reload: () => void) {
    setBusy(true);
    try {
      await dismissExamSimilarity(id);
      toast("문제없음으로 뒀어요");
      reload();
      refreshPending();
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }
  const side = (title: string, x: AdminExam, fileId: string, page: number, reload: () => void) => (
    <section>
      <h2>{title}</h2>
      <div className={s.list}><Material of={x} /><Seller of={x} /><br />{fullTime(x.exam.createdAt)}에 올렸어요</div>
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img className={e.page} src={adminExamPageUrl(x.exam.id, fileId, page)} alt={`${title}의 ${page + 1}쪽`} loading="lazy" />
      <Button className={e.remove} size="compact-md" variant="default" disabled={busy} onClick={() => onRemove(x.exam, reload)}>이 자료 삭제 확정</Button>
    </section>
  );
  return (
    <PagedList load={getExamSimilarities} unit="건" empty="비슷한 자료를 모두 확인했어요">
      {(rows, reload) => rows.map(({ similarity: it, material, source }) => (
        <Paper key={it.id} withBorder component="article" className={s.panel}>
          <div className={s.row}>
            <strong>{it.similarPages}쪽이 비슷해요</strong>
            <Button size="compact-md" disabled={busy} onClick={() => void dismiss(it.id, reload)}>문제없음</Button>
          </div>
          <div className={e.pair}>
            {side("나중에 올린 자료", material, it.fileId, it.page, reload)}
            {side("먼저 올린 자료", source, it.sourceFileId, it.sourcePage, reload)}
          </div>
        </Paper>
      ))}
    </PagedList>
  );
}
