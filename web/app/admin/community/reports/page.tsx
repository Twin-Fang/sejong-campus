"use client";

import { useState } from "react";
import { Chip } from "@/components/Chip";
import a from "../../admin.module.css";
import { REPORTS, useOpenCount } from "../../AdminNav";
import s from "../../notices/review.module.css";
import { ReportList } from "./ReportList";
import { RestrictionList } from "./RestrictionList";

const TABS = [["OPEN", "처리 전"], ["HANDLED", "처리함"], ["RESTRICTED", "이용 제한"]] as const;

export default function ReportsPage() {
  const [tab, setTab] = useState<(typeof TABS)[number][0]>("OPEN");
  const openCount = useOpenCount(REPORTS);
  return (
    <>
      <h1 className={a.title}>{openCount === null ? "신고" : openCount ? `확인할 신고가 ${openCount}건 있어요` : "모두 확인했어요"}</h1>
      <div className={`${a.chips} ${s.tabs}`}>
        {TABS.map(([key, label]) => (
          <Chip key={key} selected={tab === key} onClick={() => setTab(key)}>{label}{key === "OPEN" && openCount ? ` ${openCount}` : ""}</Chip>
        ))}
      </div>
      {/* 탭마다 새로 만들어 앞 탭의 늦은 응답이 섞이지 않는다 */}
      {tab === "RESTRICTED" ? <RestrictionList /> : <ReportList key={tab} open={tab === "OPEN"} />}
    </>
  );
}
