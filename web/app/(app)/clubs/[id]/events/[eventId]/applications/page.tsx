"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { use, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { Face } from "@/components/Face";
import ui from "@/components/ui.module.css";
import { clubApi, type ClubApplicant, type ClubEventApplications, type RecruitQuestion } from "@/lib/api";
import { seoulToday } from "@/lib/club";
import { applicantWhen, filterApplicants, isCash, PAYMENT_FILTERS, PAYMENT_LABELS, toFilter, unpaidCount, won } from "@/lib/eventForm";
import { toast } from "@/lib/toast";
import s from "../../../../clubs.module.css";
import { ClubFailed } from "../../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../../ClubSkeleton";
import { useMemberPage } from "../../../../useMemberPage";

const COLUMNS = 3;
const answerText = ({ answers }: ClubApplicant, { id, kind }: RecruitQuestion) => { const values = answers.find((it) => it.questionId === id)?.values ?? []; return kind === "PHOTO" ? values.length ? "사진 있음" : "" : values.join(", "); };

/** 내지 않은 사람과 답하지 않은 사람을 나눠 하루 한 번씩 다시 알린다 */
function RemindSheet({ data, busy, onRemind, onClose }: { data: ClubEventApplications; busy: boolean; onRemind: (kind: "FEE" | "ANSWER") => void; onClose: () => void }) {
  const rows = [
    { kind: "FEE" as const, title: "내지 않은 사람", count: data.form.fee ? unpaidCount(data.applicants) : null, on: data.feeRemindedOn, about: "참가비와 보내는 기한을 알려요" },
    { kind: "ANSWER" as const, title: "답하지 않은 사람", count: data.answerOpen ? data.unanswered : null, on: data.remindedOn, about: "신청서를 써 달라고 알려요" },
  ].filter((it) => it.count !== null);
  return (
    <Sheet title="누구에게 다시 알릴까요?" onClose={onClose}>
      {rows.map(({ kind, title, count, on, about }) => { const done = on === seoulToday(); return <button key={kind} type="button" disabled={busy || done || !count} onClick={() => onRemind(kind)}><span>{title} {count}명<small>{done ? "오늘 다시 알렸어요" : count ? about : "알릴 사람이 없어요"}</small></span></button>; })}
    </Sheet>
  );
}

/** 행사에 신청한 사람. 넓은 화면에서는 표, 좁으면 목록이다 */
export default function ApplicantsPage({ params }: { params: Promise<{ id: string; eventId: string }> }) {
  const { id, eventId } = use(params), router = useRouter(), filter = toFilter(useSearchParams().get("state")), [reminding, setReminding] = useState(false), home = `/clubs/${id}/events/${eventId}`;
  const { found, failure, busy, run } = useMemberPage(id, useCallback((club: string) => clubApi.getApplicants(club, eventId), [eventId]));
  if (failure) return <ClubFailed failure={failure} what="신청서를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { data } = found, { applicants, form: { fee, questions } } = data, shown = filterApplicants(applicants, fee ? filter : "ALL"), count = (value: typeof filter) => filterApplicants(applicants, value).length;
  const remind = async (kind: "FEE" | "ANSWER") => { if (await run(async () => { const { reminded } = await (kind === "FEE" ? clubApi.remindFee(id, eventId) : clubApi.remind(id, "events", eventId)); toast(`${reminded}명에게 다시 알렸어요`); })) setReminding(false); };
  const unanswered = data.answerOpen && data.unanswered ? ` · 답하지 않은 사람 ${data.unanswered}명` : "";
  return (
    <div className={`${s.page} ${s.wide}`}>
      <BackLink className={`${c.back} hit`} home={home} />
      <h1>{data.name}</h1>
      {fee ? <div className={s.sum}><p>모인 금액</p><strong>{won(data.collected)}</strong><p>{applicants.length}명 가운데 {count("PAID")}명이 냈어요{unanswered}</p></div> : <p className={s.note}>{applicants.length}명이 신청했어요{unanswered}</p>}
      <div className={s.acts}>
        {data.canceled || (!fee && !data.answerOpen) ? null : <Button onClick={() => setReminding(true)}>다시 알리기</Button>}
        {applicants.length ? <a href={clubApi.applicantsFileUrl(id, eventId)} download className={ui.btn}>엑셀로 받기</a> : null}
      </div>
      {fee ? <div className={s.chips} role="group" aria-label="참가비 상태">{PAYMENT_FILTERS.map((it) => <Chip key={it.value} selected={filter === it.value} onClick={() => router.replace(`${home}/applications?state=${it.value}`, { scroll: false })}>{it.label} {count(it.value)}</Chip>)}</div> : null}
      {shown.length ? (
        <table className={`${s.table} ${s.applicants}`}>
          <thead><tr><th scope="col">이름</th><th scope="col">신청한 때</th>{fee ? <th scope="col">참가비</th> : null}{questions.slice(0, COLUMNS).map((it) => <th key={it.id} scope="col">{it.content}</th>)}</tr></thead>
          <tbody>
            {shown.map((it) => (
              <tr key={it.id}>
                <td><i>{it.avatar ? <Face code={it.avatar} photo={it.photoUrl} size={40} /> : null}</i><Link href={`${home}/applications/${it.id}?state=${filter}`}>{it.name}</Link></td>
                <td>{applicantWhen(it)}{isCash(it, data) ? " · 캡처 없음" : ""}{it.payment?.reason ? <small>{it.payment.reason}</small> : null}</td>
                {fee ? <td className={s.paid} data-state={it.payment?.status}>{it.payment ? PAYMENT_LABELS[it.payment.status] : ""}</td> : null}
                {questions.slice(0, COLUMNS).map((question) => <td key={question.id}>{answerText(it, question)}</td>)}
              </tr>
            ))}
          </tbody>
        </table>
      ) : <p className={s.quiet}>{!applicants.length ? "신청하면 여기에 보여요." : filter === "WAITING" ? "모두 확인했어요. 새로 캡처를 올리면 여기에 보여요." : "여기에 해당하는 사람이 없어요. 다른 상태를 골라 보세요."}</p>}
      {reminding ? <RemindSheet data={data} busy={busy} onRemind={(kind) => void remind(kind)} onClose={() => setReminding(false)} /> : null}
    </div>
  );
}
