"use client";

import { useState } from "react";
import { Chip } from "@/components/Chip";
import { getInquiryCounts, type InquiryStatus, type InquiryType } from "@/lib/api";
import { TYPES } from "@/lib/inquiry";
import a from "../admin.module.css";
import s from "../notices/review.module.css";
import { useLoad } from "../useLoad";
import { InquiryList } from "./InquiryList";

const KINDS: { value: InquiryType | null; label: string }[] = [{ value: null, label: "전체" }, ...TYPES];
const TABS: { value: InquiryStatus; label: string }[] = [{ value: "OPEN", label: "처리 전" }, { value: "IN_PROGRESS", label: "처리 중" }, { value: "DONE", label: "처리함" }];

export default function InquiriesPage() {
  const [type, setType] = useState<InquiryType | null>(null), [status, setStatus] = useState<InquiryStatus>("OPEN");
  const { data: counts, reload } = useLoad(getInquiryCounts);
  /** 끝내지 않은 문의의 수. 주지 않은 조건은 모두 더한다 */
  const countOf = (kind: InquiryType | null, tab?: InquiryStatus) =>
    (counts ?? []).filter((it) => (!kind || it.type === kind) && (!tab || it.status === tab)).reduce((sum, it) => sum + it.count, 0);
  const total = countOf(null), named = (label: string, count: number) => (count ? `${label} ${count}` : label);
  return (
    <>
      <h1 className={a.title}>{total ? `답변할 문의가 ${total}건 있어요` : counts ? "모두 확인했어요" : "문의"}</h1>
      <div className={`${a.chips} ${s.tabs}`} role="group" aria-label="문의 종류">
        {KINDS.map((it) => <Chip key={it.label} selected={type === it.value} onClick={() => setType(it.value)}>{named(it.label, countOf(it.value))}</Chip>)}
      </div>
      <div className={`${a.chips} ${s.tabs}`} role="group" aria-label="처리 상태">
        {TABS.map((it) => <Chip key={it.value} selected={status === it.value} onClick={() => setStatus(it.value)}>{named(it.label, countOf(type, it.value))}</Chip>)}
      </div>
      {/* 고른 것마다 새로 만들어 앞의 늦은 응답이 섞이지 않는다 */}
      <InquiryList key={`${type} ${status}`} type={type} status={status} onHandled={reload} />
    </>
  );
}
