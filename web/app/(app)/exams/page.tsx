"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import e from "@/components/exam/exam.module.css";
import s from "@/components/review/review.module.css";
import { CourseRowsSkeleton } from "@/components/review/ReviewSkeleton";
import { Skeleton } from "@/components/Skeleton";
import sk from "@/components/Skeleton.module.css";
import { SectionFailed } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { ApiError, getExams, type ExamKind, type ExamSummary, type ExamView } from "@/lib/api";
import { KINDS, kindLabel, REFUND_STATUS } from "@/lib/exam";
import { toastError } from "@/lib/toast";

const TYPING_MS = 300;
const VIEWS: [ExamView, string, string][] = [
  ["ON_SALE", "모든 자료", "자료를 올리면 여기에서 다른 학생이 살 수 있어요."],
  ["PURCHASED", "내가 산 자료", "산 자료는 여기에 모여요. 몇 번이든 다시 받을 수 있어요."],
  ["MINE", "내가 올린 자료", "올린 자료와 팔린 수를 여기에서 볼 수 있어요."],
  ["REFUND", "환불 요청", "환불을 요청하면 결과를 여기에서 볼 수 있어요."],
];
const messageOf = (err: unknown) => (err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.");

function stateOf(it: ExamSummary, view: ExamView): string {
  if (view === "REFUND" && it.refundStatus) return REFUND_STATUS[it.refundStatus];
  if (it.hidden) return "확인하고 있어요";
  if (view === "MINE" && !it.onSale) return "판매를 멈췄어요";
  return `${it.salesCount}명이 샀어요 · 좋아요 ${it.likeCount} · 싫어요 ${it.dislikeCount}`;
}

/** 족보. 과목이나 교수로 찾고, 산 자료와 올린 자료를 따로 본다. 강의평에서 오면 q에 그 과목이 들어 있다. */
function Exams() {
  const [view, setView] = useState<ExamView>("ON_SALE");
  const [query, setQuery] = useState(useSearchParams().get("q") ?? "");
  const [kind, setKind] = useState<ExamKind | null>(null);
  const [found, setFound] = useState<{ total: number; pages: number; next: number; rows: ExamSummary[] } | null>(null);
  const [error, setError] = useState(""), [tries, setTry] = useState(0);
  useEffect(() => {
    let alive = true;
    const timer = setTimeout(() => {
      getExams(view, query, kind, 0).then(
        ({ content, page }) => { if (alive) { setFound({ total: page.totalElements, pages: page.totalPages, next: 1, rows: content }); setError(""); } },
        (err) => { if (alive) setError(messageOf(err)); });
    }, query ? TYPING_MS : 0);
    return () => { alive = false; clearTimeout(timer); };
  }, [view, query, kind, tries]);

  async function more() {
    if (!found) return;
    try {
      const { content } = await getExams(view, query, kind, found.next);
      setFound({ ...found, next: found.next + 1, rows: [...found.rows, ...content] });
    } catch (err) {
      toastError(messageOf(err));
    }
  }
  return (
    <div className={s.page}>
      <BackLink className={`${s.back} hit`} />
      <h1>족보</h1>
      <p className={s.about}>시험 자료를 크레딧으로 사고팔아요. 한 번 사면 계속 받을 수 있어요.</p>
      <p className={e.views} role="group" aria-label="볼 자료">{VIEWS.map(([key, label]) => <Chip key={key} selected={view === key} onClick={() => { setView(key); setFound(null); }}>{label}</Chip>)}</p>
      <TextField label="자료 찾기" type="search" placeholder="과목이나 교수 이름" value={query} onChange={(ev) => setQuery(ev.target.value)} />
      <p className={`${e.views} ${e.kinds}`} role="group" aria-label="자료 종류">{KINDS.map(([key, label]) => <Chip key={key} selected={kind === key} onClick={() => setKind(kind === key ? null : key)}>{label}</Chip>)}</p>
      <Link href="/exams/upload" className={`${ui.btn} ${ui.main} ${s.go}`}>자료 올리기</Link>
      <p className={s.count} role="status">
        {error ? null : !found ? <><span className={sk.status}>자료를 불러오고 있어요.</span><Skeleton w="5em" /></> : found.total ? `자료 ${found.total}개` : query || kind ? "맞는 자료를 찾지 못했어요. 다른 말로 찾아보세요." : VIEWS.find(([key]) => key === view)![2]}
      </p>
      {error ? <SectionFailed message={`자료를 불러오지 못했어요. ${error}`} onRetry={() => { setError(""); setFound(null); setTry((n) => n + 1); }} /> : !found ? <CourseRowsSkeleton lines={2} tail="3em" /> : null}
      <ul className={s.list}>
        {error ? null : found?.rows.map((it) => (
          <li key={it.id}>
            <Link className={s.course} href={`/exams/${it.id}`}>
              <span><b>{it.courseName}</b><small>{it.instructor} 교수님 · {it.termName}</small><small>{stateOf(it, view)}</small></span><small>{kindLabel(it.kind)}</small>
            </Link>
          </li>
        ))}
      </ul>
      {!error && found && found.next < found.pages ? <Button variant="link" onClick={() => void more()}>더 보기</Button> : null}
    </div>
  );
}

export default function ExamsPage() {
  return <Suspense><Exams /></Suspense>;
}
