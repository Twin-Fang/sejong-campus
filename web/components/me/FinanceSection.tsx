"use client";

import s from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { SchoolConnect } from "@/components/classroom/SchoolConnect";
import { useSchool } from "@/components/classroom/useSchool";
import { Skeleton } from "@/components/Skeleton";
import { getSchoolFinance, type SchoolFinance } from "@/lib/api";
import f from "./finance.module.css";

const won = (value: number) => `${value.toLocaleString("ko-KR")}원`;
const day = (date: string) => { const [year, month, date_] = date.split("-").map(Number); return `${year}년 ${month}월 ${date_}일`; };

/** 학기마다의 등록금과 장학금. 저장하지 않아서 열 때마다 학교에서 받는다. */
export function FinanceSection() {
  const { data, error, disconnected, loading, reload } = useSchool(getSchoolFinance, "finance");
  if (disconnected) return <SchoolConnect inline onConnected={reload} />;
  if (loading) return <div className={f.waiting} role="status" aria-label="학교에서 받고 있어요"><Skeleton w="60%" h="46px" /><Skeleton h="64px" /><Skeleton h="64px" /></div>;
  if (!data) return <><p className={s.none}>{error}</p><p className={f.retry}><Button onClick={reload}>다시 시도하기</Button></p></>;
  if (!data.semesters.length) return <p className={s.none}>등록금을 내거나 장학금을 받으면 여기에 보여요.</p>;
  return (
    <>
      <dl className={`${s.nums} ${f.big}`}>
        <div><dt>지금까지 받은 장학금</dt><dd>{won(data.scholarshipTotal)}</dd></div>
        <div><dt>지금까지 낸 등록금</dt><dd>{won(data.semesters.reduce((sum, it) => sum + (it.payment?.paid ?? 0), 0))}</dd></div>
      </dl>
      <h2 className={f.title}>학기별 내역</h2>
      {data.semesters.map((it, i) => <Semester key={`${it.term.year}-${it.term.code}`} semester={it} open={i === 0} />)}
      <p className={f.note}>학사정보시스템에서 바로 받아 보여 드리고 저장하지 않아요.</p>
    </>
  );
}

function Semester({ semester: { term, payment, scholarships }, open }: { semester: SchoolFinance["semesters"][number]; open: boolean }) {
  const received = scholarships.reduce((sum, it) => sum + it.amount, 0);
  const covered = payment?.tuition ? Math.min(100, (payment.deducted / payment.tuition) * 100) : 0;
  return (
    <details className={f.term} open={open}>
      <summary>
        <b>{term.year}년 {term.name}</b>
        <strong><small>낸 돈</small>{payment ? won(payment.paid) : "–"}</strong>
        {received ? <span>장학금 {won(received)}</span> : null}
        {covered ? <i role="img" aria-label={`등록금의 ${Math.round(covered)}%를 장학금으로 냈어요`}><i style={{ width: `${covered}%` }} /></i> : null}
      </summary>
      {payment ? (
        <dl>
          <div><dt>등록금</dt><dd>{won(payment.tuition)}</dd></div>
          {payment.deducted ? <div><dt>장학금으로 미리 뺀 돈</dt><dd>−{won(payment.deducted)}</dd></div> : null}
          {payment.billed !== payment.paid ? <div><dt>고지서에 적힌 돈</dt><dd>{won(payment.billed)}</dd></div> : null}
          <div data-total=""><dt>낸 돈</dt><dd>{won(payment.paid)}</dd></div>
        </dl>
      ) : null}
      {scholarships.length ? (
        <>
          <h3>받은 장학금</h3>
          <ul>
            {scholarships.map((it, i) => (
              <li key={i}>
                <span>{it.name}<small>{[it.source, it.method, it.paidOn && day(it.paidOn)].filter(Boolean).join(" · ")}</small></span>
                <b>{won(it.amount)}</b>
              </li>
            ))}
          </ul>
        </>
      ) : null}
    </details>
  );
}
