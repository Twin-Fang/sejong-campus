"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import s from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { ApiError, getCredit, getCreditRewards, type Credit, type CreditRewards } from "@/lib/api";
import { toast } from "@/lib/toast";
import { ChargeLink } from "./ChargeLink";
import c from "./credit.module.css";

const number = (n: number) => n.toLocaleString("ko-KR");
const day = (iso: string) => new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", month: "long", day: "numeric" }).format(new Date(iso));

const ways = (it: CreditRewards) => [
  { label: "매일 처음 들어오기", detail: "하루에 한 번", amount: it.daily },
  { label: "족보 올리기", detail: "과목마다 한 번", amount: it.examUpload, href: "/exams/upload" },
  { label: "내 족보가 팔릴 때", detail: "팔릴 때마다", amount: it.examSale, href: "/exams" },
  { label: "내 족보가 좋아요를 받을 때", detail: "산 학생이 누를 때마다", amount: it.examLike, href: "/exams" },
  { label: "강의평 쓰기", detail: "과목마다 한 번", amount: it.review, href: "/reviews" },
  { label: "글, 댓글, 강의평이 좋아요를 받을 때", detail: `하루에 ${number(it.likeDailyLimit)}까지`, amount: it.like, href: "/community" },
].filter((way) => way.amount > 0);

/** 크레딧: 잔액과 받고 쓴 내역. 첫 쪽은 내 정보가 받아 온 것을 쓴다. */
export function CreditSection({ first }: { first: Credit }) {
  const [pages, setPages] = useState([first]);
  const [busy, setBusy] = useState(false);
  const [rewards, setRewards] = useState<CreditRewards | null>(null);
  const [failed, setFailed] = useState(false);
  useEffect(() => { getCreditRewards().then(setRewards, () => setFailed(true)); }, []);
  const { balance, paid, earned } = first;
  const rows = pages.flatMap((it) => it.histories.content);

  async function more() {
    setBusy(true);
    try {
      setPages([...pages, await getCredit(pages.length)]);
    } catch (err) {
      toast(err instanceof ApiError ? err.message : "지금은 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.");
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
      <p className={s.sub}>AI에게 질문하거나 <Link href="/exams">족보</Link>를 살 때 써요.</p>
      <ChargeLink />
      <section className={s.sec}>
        <h2>크레딧 받는 방법</h2>
        {rewards ? (
          <ul className={c.rows}>
            {ways(rewards).map((it) => (
              <li key={it.label}>
                <span><b>{it.href ? <Link href={it.href}>{it.label}</Link> : it.label}</b><small>{it.detail}</small></span>
                <span className={c.amount}><b>+{number(it.amount)}</b></span>
              </li>
            ))}
          </ul>
        ) : failed ? <p className={s.none}>받는 방법을 불러오지 못했어요. 잠시 뒤 다시 열어 주세요.</p> : null}
      </section>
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
