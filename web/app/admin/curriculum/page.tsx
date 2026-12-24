"use client";

import { Button, FileButton } from "@mantine/core";
import { useState } from "react";
import { getCurriculum, getCurriculumFile, uploadCurriculum } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import credits from "../credits/credits.module.css";
import { useFail, useLoad } from "../useLoad";
import s from "./curriculum.module.css";

/** 시간표 마법사가 쓰는 수강편람 자료. 학기마다 한 번 AI로 정리한 파일을 올린다. 올리면 바로 추천에 쓰인다. */
export default function CurriculumPage() {
  const fail = useFail();
  const { data, error, reload } = useLoad(getCurriculum);
  const [busy, setBusy] = useState(false);
  const [problems, setProblems] = useState<string[]>([]);

  async function run(action: () => Promise<void>, otherwise: string) {
    setBusy(true);
    try {
      await action();
    } catch (err) {
      const message = fail(err, otherwise);
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }
  const download = () => run(async () => {
    const url = URL.createObjectURL(new Blob([JSON.stringify(await getCurriculumFile(), null, 1)], { type: "application/json" }));
    Object.assign(document.createElement("a"), { href: url, download: "curriculum.json" }).click();
    URL.revokeObjectURL(url);
  }, "지금은 파일을 받지 못했어요. 잠시 뒤 다시 시도해 주세요.");
  const upload = (file: File | null) => file && run(async () => {
    const result = await uploadCurriculum(await file.text());
    setProblems(result.problems);
    if (result.saved) { toast("올렸어요. 지금부터 추천에 쓰여요."); await reload(); }
  }, "지금은 파일을 올리지 못했어요. 잠시 뒤 다시 시도해 주세요.");

  if (error) return <p role="alert">{error}</p>;
  if (!data) return <p role="status">불러오고 있어요.</p>;
  return (
    <>
      <p className={credits.lead}>시간표 마법사가 들어야 할 과목을 추천할 때 쓰는 자료예요. 새 수강편람이 나오면 지금 파일과 편람 PDF를 AI에 함께 주고 같은 모양으로 정리해 달라고 한 뒤 올려 주세요.</p>
      <dl className={s.facts}>
        <div><dt>편람</dt><dd>{data.source}</dd></div>
        <div><dt>입학년도</dt><dd>{data.years.join(", ")}</dd></div>
        <div><dt>과목</dt><dd>{data.courseCount}줄 · 학과별 학점 {data.checkCount}개와 맞아요</dd></div>
        <div><dt>올린 사람</dt><dd>{data.uploadedBy && data.uploadedAt ? `${data.uploadedBy} · ${new Date(data.uploadedAt).toLocaleString("ko-KR", { dateStyle: "medium", timeStyle: "short" })}` : "처음부터 있던 자료예요"}</dd></div>
      </dl>
      {data.unmatched.length ? <p className={s.warn}>이번 학기와 다음 학기 개설 강의에서 찾지 못한 과목이에요: {data.unmatched.join(", ")}</p> : null}
      <p className={s.acts}>
        <Button variant="default" loading={busy} onClick={download}>지금 파일 받기</Button>
        <FileButton accept="application/json,.json" onChange={upload}>{(props) => <Button {...props} loading={busy}>새 파일 올리기</Button>}</FileButton>
      </p>
      {problems.length ? <div role="alert"><h2 className={s.title}>고칠 곳이 있어 올리지 않았어요</h2><ul className={s.problems}>{problems.map((it) => <li key={it}>{it}</li>)}</ul></div> : null}
    </>
  );
}
