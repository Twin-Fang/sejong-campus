"use client";

import { useState } from "react";
import { Chip } from "@/components/Chip";
import a from "../admin.module.css";
import { ANSWER_REPORTS, CHAT_REPORTS, REPORTS, useOpenCount } from "../AdminNav";
import s from "../notices/review.module.css";
import { AnswerReportList } from "./AnswerReportList";
import { ReportList } from "./ReportList";

const KINDS = [["COMMUNITY", "커뮤니티"], ["CHAT", "채팅"], ["ANSWER", "AI 답변"]] as const;
const TABS = [["OPEN", "처리 전"], ["HANDLED", "처리함"]] as const;

export default function ReportsPage() {
  const [kind, setKind] = useState<(typeof KINDS)[number][0]>("COMMUNITY");
  const [tab, setTab] = useState<(typeof TABS)[number][0]>("OPEN");
  const counts = { COMMUNITY: useOpenCount(REPORTS), CHAT: useOpenCount(CHAT_REPORTS), ANSWER: useOpenCount(ANSWER_REPORTS) };
  const all = Object.values(counts), known = all.every((n) => n !== null), total = all.reduce<number>((sum, n) => sum + (n ?? 0), 0);
  return (
    <>
      <h1 className={a.title}>{total ? `확인할 신고가 ${total}건 있어요` : known ? "모두 확인했어요" : "신고"}</h1>
      <div className={`${a.chips} ${s.tabs}`} role="group" aria-label="신고 종류">
        {KINDS.map(([key, label]) => <Chip key={key} selected={kind === key} onClick={() => { setKind(key); setTab("OPEN"); }}>{label}{counts[key] ? ` ${counts[key]}` : ""}</Chip>)}
      </div>
      <div className={`${a.chips} ${s.tabs}`} role="group" aria-label="처리 상태">
        {TABS.map(([key, label]) => <Chip key={key} selected={tab === key} onClick={() => setTab(key)}>{label}</Chip>)}
      </div>
      {/* 탭마다 새로 만들어 앞 탭의 늦은 응답이 섞이지 않는다 */}
      {kind === "ANSWER" ? <AnswerReportList key={tab} open={tab === "OPEN"} /> : <ReportList key={`${kind} ${tab}`} kind={kind} open={tab === "OPEN"} />}
    </>
  );
}
