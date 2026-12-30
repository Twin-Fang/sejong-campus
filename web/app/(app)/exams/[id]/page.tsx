"use client";

import { useParams } from "next/navigation";
import { useCallback, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Dialog } from "@/components/Dialog";
import e from "@/components/exam/exam.module.css";
import { Icon } from "@/components/Icon";
import s from "@/components/review/review.module.css";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, examFileUrl, examPreviewUrl, getExam, purchaseExam, reportExam, requestExamRefund, setExamRating, setExamOnSale, type ExamDetail, type ExamRefundReason, type ExamRefundStatus } from "@/lib/api";
import { sizeLabel } from "@/lib/attachments";
import { kindLabel, REFUND_REASONS, REFUND_STATUS } from "@/lib/exam";
import { toast, toastError } from "@/lib/toast";

const REASONS = ["시험과 상관없는 자료예요", "파일이 열리지 않아요", "내용이 부실해요", "저작권에 문제가 있어요", "개인정보가 있어요"];
const REFUND_NOTE: Record<ExamRefundStatus, string> = {
  REQUESTED: "결과가 나오면 알려 드릴게요.", APPROVED: "쓴 크레딧을 돌려받았어요. 파일은 더 받을 수 없어요.", REJECTED: "산 자료는 그대로 볼 수 있어요.",
};
const MAX_DETAIL = 200;
const deadline = (iso: string) => new Date(iso).toLocaleString("ko-KR", { timeZone: "Asia/Seoul", month: "long", day: "numeric", hour: "2-digit", minute: "2-digit", hourCycle: "h23" });

/** 족보 하나. 사기 전에는 흐린 첫 장과 설명만 보이고, 사면 파일을 받는다. */
export default function ExamPage() {
  const { id } = useParams<{ id: string }>();
  const [found, setFound] = useState<ExamDetail | null>(null);
  const [error, setError] = useState<{ status: number; message: string } | null>(null);
  const [asking, setAsking] = useState<"buy" | "report" | "refund" | null>(null);
  const [reason, setReason] = useState<ExamRefundReason | null>(null), [detail, setDetail] = useState("");
  const [busy, setBusy] = useState(false);
  const load = useCallback(() => getExam(id).then(setFound, (err) => setError(err instanceof ApiError ? { status: err.status, message: err.message } : { status: 0, message: "잠시 뒤 다시 시도해 주세요." })), [id]);
  useEffect(() => { void load(); }, [load]);

  if (error) return error.status === 404 || error.status === 400 ? <Missing title="자료를 찾지 못했어요" /> : <LoadFailed title="자료를 불러오지 못했어요" desc={error.message} />;
  if (!found) return (
    <div className={s.page} aria-busy="true">
      <BackLink className={`${s.back} hit`} />
      <Waiting>
        <h1><Skeleton w="60%" /><small><Skeleton w="13em" /></small></h1>
        <p className={s.count}><Skeleton w="16em" /></p>
        <p className={s.content}><Skeleton /><Skeleton w="70%" /></p>
        <Skeleton h="320px" radius="16" style={{ marginTop: 20 }} />
        <div className={e.buy}><Skeleton h="56px" radius="16" /></div>
      </Waiting>
    </div>
  );
  const { exam, refund } = found, readable = found.mine || found.owned;

  async function run(work: () => Promise<unknown>, done: string) {
    setBusy(true);
    try {
      await work();
      if (done) toast(done);
      await load();
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (err instanceof ApiError && err.reason === "CREDIT_PRICE_CHANGED") await load();
    } finally {
      setAsking(null);
      setBusy(false);
    }
  }
  return (
    <div className={s.page}>
      <BackLink className={`${s.back} hit`} />
      <h1>{exam.courseName}<small>{exam.instructor} 교수님 · {exam.termName} · {kindLabel(exam.kind)}</small></h1>
      <p className={s.count}>{exam.salesCount}명이 샀어요 · 좋아요 {exam.likeCount} · 싫어요 {exam.dislikeCount} · 파일 {found.fileCount}개</p>
      {exam.hidden ? <p className={s.hidden}>신고나 저작권 삭제 요청을 받아 확인하고 있어요. 확인하는 동안에는 산 학생도 파일을 받을 수 없어요.</p> : null}
      {refund?.status ? <p className={s.hidden}><b>{REFUND_STATUS[refund.status]}</b><br />{REFUND_NOTE[refund.status]}</p> : null}
      <p className={s.content}>{found.description}</p>
      {!readable && found.hasPreview ? (
        <div className={e.preview}>
          {/* 로그인 쿠키로 받는 그림이라 next/image를 쓸 수 없다 */}
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={examPreviewUrl(exam.id)} alt="" /><span>사면 볼 수 있어요</span>
        </div>
      ) : null}
      {found.files.length ? (
        <ul className={e.files}>
          {found.files.map((it) => <li key={it.id}><a href={examFileUrl(exam.id, it.id)} target="_blank" rel="noopener"><Icon name="inbox" size={22} /><span>{it.originalName}</span><small>{sizeLabel(it.sizeBytes)}</small></a></li>)}
        </ul>
      ) : null}
      {!readable && exam.onSale ? <div className={e.buy}><Button variant="main" disabled={busy} onClick={() => setAsking("buy")}>{found.price.toLocaleString("ko-KR")}크레딧으로 사기</Button></div> : null}
      <p className={s.acts}>
        {found.owned ? <>
          <Button aria-pressed={found.liked} disabled={busy} onClick={() => void run(() => setExamRating(exam.id, "like", !found.liked), "")}>{found.liked ? "좋아요 눌렀어요" : "좋아요"} {exam.likeCount}</Button>
          <Button aria-pressed={found.disliked} disabled={busy} onClick={() => void run(() => setExamRating(exam.id, "dislike", !found.disliked), "")}>{found.disliked ? "싫어요 눌렀어요" : "싫어요"} {exam.dislikeCount}</Button>
        </> : null}
        {found.mine ? (exam.hidden ? null : <Button disabled={busy} onClick={() => void run(() => setExamOnSale(exam.id, !exam.onSale), exam.onSale ? "판매를 멈췄어요. 이미 산 학생은 계속 받을 수 있어요." : "다시 팔아요")}>{exam.onSale ? "판매 멈추기" : "다시 팔기"}</Button>)
          : <Button variant="link" onClick={() => setAsking("report")}>신고하기</Button>}
      </p>
      {refund?.until ? <p className={s.count}>{deadline(refund.until)}까지 환불을 요청할 수 있어요. <Button variant="link" onClick={() => setAsking("refund")}>환불 요청하기</Button></p> : null}
      <Dialog open={asking === "buy"} onClose={() => setAsking(null)} title="이 자료를 살까요?" actions={<>
        <Button onClick={() => setAsking(null)}>닫기</Button>
        <Button variant="danger" disabled={busy} onClick={() => void run(() => purchaseExam(exam.id, found.price), "자료를 샀어요. 바로 받을 수 있어요.")}>사기</Button>
      </>}>{found.price.toLocaleString("ko-KR")}크레딧을 써요. {found.refundRequestDays ? `파일이 열리지 않거나 설명과 다르면 ${found.refundRequestDays}일 안에 환불을 요청할 수 있어요.` : "산 뒤에는 마음이 바뀌어도 돌려받을 수 없어요."}</Dialog>
      <Dialog open={asking === "refund"} onClose={() => setAsking(null)} title="왜 환불을 요청해요?" actions={<>
        <Button onClick={() => setAsking(null)}>닫기</Button>
        <Button variant="danger" disabled={busy || !reason || (reason === "OTHER" && !detail.trim())} onClick={() => { if (reason) void run(() => requestExamRefund(exam.id, reason, detail), "환불을 요청했어요. 확인할게요."); }}>환불 요청하기</Button>
      </>}>
        <span className={s.reasons}>
          {REFUND_REASONS.map(([key, label]) => <Chip key={key} selected={reason === key} onClick={() => setReason(key)}>{label}</Chip>)}
          {reason === "OTHER" ? <label className={s.text}>어떤 점이 문제였어요?<textarea rows={3} maxLength={MAX_DETAIL} value={detail} onChange={(ev) => setDetail(ev.target.value)} /></label> : null}
        </span>
      </Dialog>
      <Dialog open={asking === "report"} onClose={() => setAsking(null)} title="왜 신고해요?" actions={<Button onClick={() => setAsking(null)}>닫기</Button>}>
        <span className={s.reasons}>{REASONS.map((reason) => <Button key={reason} disabled={busy} onClick={() => void run(() => reportExam(exam.id, reason), "신고했어요. 확인할게요.")}>{reason}</Button>)}</span>
      </Dialog>
    </div>
  );
}
