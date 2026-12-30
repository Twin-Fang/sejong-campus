"use client";

import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useState } from "react";
import { Chip } from "@/components/Chip";
import { useAdmin } from "../adminMe";
import a from "../admin.module.css";
import { usePending } from "../AdminNav";
import s from "../notices/review.module.css";
import { AnswerReportList } from "./AnswerReportList";
import { ReportList } from "./ReportList";
import { StudentNewsReportList } from "./StudentNewsReportList";

const KINDS = [["COMMUNITY", "커뮤니티", "COMMUNITY_REPORT"], ["CHAT", "채팅", "CHAT_REPORT"], ["FEED", "피드와 스토리", "FEED_REPORT"], ["ANSWER", "AI 답변", "ANSWER_REPORT"], ["STUDENT_NEWS", "학생 소식", "STUDENT_NEWS_REPORT"]] as const;
const TABS = [["OPEN", "처리 전"], ["HANDLED", "처리함"]] as const;

function Reports() {
  // 대시보드에서 바로 올 수 있게 고른 종류를 주소에 둔다
  const { can } = useAdmin(), kinds = KINDS.filter((it) => can(it[2]));
  const router = useRouter(), asked = useSearchParams().get("kind"), kind = (kinds.find(([key]) => key === asked) ?? kinds[0])[0];
  const [tab, setTab] = useState<(typeof TABS)[number][0]>("OPEN");
  const pending = usePending();
  const counts = { COMMUNITY: pending?.communityReports ?? 0, CHAT: pending?.chatReports ?? 0, FEED: pending?.feedReports ?? 0, ANSWER: pending?.answerReports ?? 0, STUDENT_NEWS: pending?.studentNewsReports ?? 0 };
  const total = counts.COMMUNITY + counts.CHAT + counts.FEED + counts.ANSWER + counts.STUDENT_NEWS;
  return (
    <>
      <h1 className={a.title}>{total ? `확인할 신고가 ${total}건 있어요` : pending ? "모두 확인했어요" : "신고"}</h1>
      <div className={`${a.chips} ${s.tabs}`} role="group" aria-label="신고 종류">
        {kinds.map(([key, label]) => <Chip key={key} selected={kind === key} onClick={() => { router.replace(`/admin/reports?kind=${key}`, { scroll: false }); setTab("OPEN"); }}>{label}{counts[key] ? ` ${counts[key]}` : ""}</Chip>)}
      </div>
      <div className={`${a.chips} ${s.tabs}`} role="group" aria-label="처리 상태">
        {TABS.map(([key, label]) => <Chip key={key} selected={tab === key} onClick={() => setTab(key)}>{label}</Chip>)}
      </div>
      {/* 탭마다 새로 만들어 앞 탭의 늦은 응답이 섞이지 않는다 */}
      {kind === "ANSWER" ? <AnswerReportList key={tab} open={tab === "OPEN"} /> : kind === "STUDENT_NEWS" ? <StudentNewsReportList key={tab} open={tab === "OPEN"} /> : <ReportList key={`${kind} ${tab}`} kind={kind} open={tab === "OPEN"} />}
    </>
  );
}

export default function ReportsPage() {
  return <Suspense><Reports /></Suspense>;
}
