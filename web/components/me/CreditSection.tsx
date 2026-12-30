"use client";

import Link from "next/link";
import { useState } from "react";
import s from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { MissionSection } from "@/components/me/MissionSection";
import ui from "@/components/ui.module.css";
import { ApiError, getCredit, type Credit } from "@/lib/api";
import { toastError } from "@/lib/toast";
import { ChargeLink } from "./ChargeLink";
import c from "./credit.module.css";

const number = (n: number) => n.toLocaleString("ko-KR");
const day = (iso: string) => new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", month: "long", day: "numeric" }).format(new Date(iso));

/** 크레딧: 잔액과 받고 쓴 내역. 첫 쪽은 내 정보가 받아 온 것을 쓴다. */
export function CreditSection({ first }: { first: Credit }) {
  const [pages, setPages] = useState([first]);
  const [busy, setBusy] = useState(false);
  const { balance, paid, earned, examDebt } = first;
  const rows = pages.flatMap((it) => it.histories.content);

  async function more() {
    setBusy(true);
    try {
      setPages([...pages, await getCredit(pages.length)]);
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  return (
    <>
      <dl className={s.nums}>
        <div><dt>남은 크레딧</dt><dd className={c.balance}><Icon name="coin" size={36} />{number(balance)}</dd></div>
      </dl>
      {paid ? <p className={s.sub}>받은 크레딧 {number(earned)} · 산 크레딧 {number(paid)}</p> : null}
      {examDebt ? <p className={s.sub}>환불한 족보에서 회수하지 못한 {number(examDebt)}크레딧은 다음 판매 크레딧에서 빼요.</p> : null}
      <p className={s.sub}>AI에게 질문하거나 <Link href="/exams">족보</Link>를 살 때 써요.</p>
      <Link href="/me/invite" className={`${ui.btn} ${c.invite}`}>친구 초대하기</Link>
      <ChargeLink />
      <MissionSection />
      <section className={s.sec}>
        <h2>받고 쓴 내역</h2>
        {rows.length ? (
          <ul className={c.rows}>
            {rows.map((it) => (
              <li key={it.id}>
                <span><b>{it.label}</b><small>{day(it.createdAt)}{it.reason ? ` · ${it.reason}` : ""}</small></span>
                <span className={c.amount}><b>{it.amount > 0 ? "+" : ""}{number(it.amount)}</b><small>남은 크레딧 {number(it.balance)}</small></span>
              </li>
            ))}
          </ul>
        ) : <p className={s.none}>크레딧을 받으면 여기에 내역이 쌓여요.</p>}
        {pages.length < first.histories.page.totalPages ? <Button variant="link" disabled={busy} onClick={() => void more()}>더 보기</Button> : null}
      </section>
    </>
  );
}
