"use client";

import { Pagination, Select } from "@mantine/core";
import { useEffect, useState } from "react";
import { searchCreditHistories, type CreditHistoryType, type CreditMember, type MemberCreditHistoryPage } from "@/lib/api";
import { useFail } from "../useLoad";
import s from "./credits.module.css";
import { HistoryTable, number } from "./HistoryTable";

const TYPES: { value: CreditHistoryType; label: string }[] = [
  { value: "SIGNUP", label: "가입 크레딧" }, { value: "DAILY", label: "일일 보상" }, { value: "QUESTION", label: "AI 질문" },
  { value: "QUESTION_REFUND", label: "AI 질문 돌려받음" }, { value: "REVIEW", label: "강의평 작성" }, { value: "REVIEW_DELETED", label: "강의평 삭제" },
  { value: "LIKE", label: "좋아요 받음" }, { value: "EXAM_UPLOAD", label: "족보 올리기" }, { value: "EXAM_LIKE", label: "족보 좋아요 받음" },
  { value: "EXAM_PURCHASE", label: "족보 구매" }, { value: "EXAM_SALE", label: "족보 판매" },
  { value: "EXAM_REFUND", label: "족보 환불" }, { value: "EXAM_TAKE_BACK", label: "족보 크레딧 회수" }, { value: "CHARGE", label: "크레딧 충전" }, { value: "CHARGE_REFUND", label: "충전 환불" }, { value: "MISSION", label: "미션 보상" }, { value: "STREAK", label: "연속 출석" }, { value: "EVENT", label: "이벤트 보상" }, { value: "INVITE", label: "친구 초대" }, { value: "INVITE_TAKE_BACK", label: "친구 초대 회수" }, { value: "ADMIN", label: "운영자 조정" },
];

/** 모든 회원의 크레딧 내역. query는 학번이나 이름의 앞부분이고, 비어 있으면 모두 보인다. */
export function AllHistories({ query, onPick }: { query: string; onPick: (member: CreditMember) => void }) {
  const fail = useFail();
  const [type, setType] = useState<CreditHistoryType | null>(null);
  const [page, setPage] = useState(0);
  const [found, setFound] = useState<MemberCreditHistoryPage | null>(null);
  const [error, setError] = useState("");

  useEffect(() => {
    let stale = false;
    searchCreditHistories(query, type, page).then((next) => { if (!stale) { setFound(next); setError(""); } }, (err) => { if (!stale) setError(fail(err)); });
    return () => { stale = true; };
  }, [query, type, page, fail]);

  return (
    <section className={s.member} aria-labelledby="credit-histories">
      <div className={s.head}>
        <h2 id="credit-histories">{query ? `"${query}"의 내역` : "전체 내역"}{found ? <small>{number(found.page.totalElements)}건</small> : null}</h2>
        <Select aria-label="내역 종류" placeholder="모든 종류" data={TYPES} value={type} onChange={(next) => { setType(next as CreditHistoryType | null); setPage(0); }} clearable />
      </div>
      {error ? <p role="alert">{error}</p>
        : !found ? <p role="status">불러오고 있어요</p>
        : found.content.length ? <HistoryTable rows={found.content} onPick={onPick} />
        : <p>조건에 맞는 내역을 찾지 못했어요.</p>}
      {found && found.page.totalPages > 1 ? <Pagination total={found.page.totalPages} value={page + 1} onChange={(next) => setPage(next - 1)} /> : null}
    </section>
  );
}
