"use client";

import Link from "next/link";
import { useState } from "react";
import { Button } from "@/components/Button";
import { SaveButton } from "@/components/SaveButton";
import { SectionFailed } from "@/components/state/AppStates";
import { recordView, type ContestRecommendation } from "@/lib/api";
import { contestHref } from "@/lib/gather";
import { daysLeft, leftLabel, periodLabel } from "@/lib/notice";
import { localDate } from "@/lib/saves";
import h from "@/app/(app)/home.module.css";
import s from "./contests.module.css";

/** null은 불러오는 중, "failed"는 불러오지 못함 */
export type ContestRows = ContestRecommendation[] | null | "failed";
export type OutsideKind = "contest" | "activity";

const COPY: Record<OutsideKind, Record<"title" | "sub" | "wait" | "empty" | "failed", string>> = {
  contest: {
    title: "학교 밖 공모전",
    sub: "링커리어와 데이콘에서 골랐어요. 지원 조건은 원문에서 확인해 주세요.",
    wait: "나에게 맞는 공모전을 고르고 있어요. 오늘 처음이면 10초쯤 걸려요.",
    empty: "내 전공이나 관심 분야에 맞는 공모전이 올라오면 여기에 보여요.",
    failed: "지금은 공모전을 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.",
  },
  activity: {
    title: "학교 밖 대외활동",
    sub: "링커리어에서 골랐어요. 지원 조건은 원문에서 확인해 주세요.",
    wait: "나에게 맞는 대외활동을 고르고 있어요. 오늘 처음이면 10초쯤 걸려요.",
    empty: "내 전공이나 관심 분야에 맞는 대외활동이 올라오면 여기에 보여요.",
    failed: "지금은 대외활동을 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.",
  },
};

/** 학교 밖 공모전과 대외활동: 섞지 않고 따로, 넓은 화면은 두 단으로 나란히 둔다. */
export function Outside({ rows, onRetry }: { rows: Record<OutsideKind, ContestRows>; onRetry: (kind: OutsideKind) => void }) {
  return (
    <div className={s.duo} id="outside">
      <Picks kind="contest" rows={rows.contest} onRetry={() => onRetry("contest")} />
      <Picks kind="activity" rows={rows.activity} onRetry={() => onRetry("activity")} />
    </div>
  );
}

/** 한 단: 첫 건만 크게, 나머지는 목록. 지원 자격은 판정하지 않으므로 크림슨은 마감이 가까울 때만 쓴다. */
function Picks({ kind, rows, onRetry }: { kind: OutsideKind; rows: ContestRows; onRetry: () => void }) {
  const copy = COPY[kind];
  const [more, setMore] = useState(false);
  const today = localDate();
  const left = ({ notice }: ContestRecommendation) => (notice.applyEnd ? daysLeft(notice.applyEnd, today) : null);
  const soon = (n: number | null) => (n !== null && n >= 0 && n <= 3 ? "" : undefined);
  // 학교 안 공지와 달리 출처를 늘 보인다. 주최 기관이 비면 서버가 출처를 넣어 주므로 두 번 적지 않는다
  const meta = ({ notice: n }: ContestRecommendation) => [n.source, n.organization === n.source ? "" : n.organization, periodLabel(null, n.applyEnd)].filter(Boolean).join(" · ");
  const link = ({ notice: n }: ContestRecommendation) => (
    <a className={s.out} href={n.url} target="_blank" rel="noopener noreferrer" onClick={() => recordView(n.id)}>원문 보기<span aria-hidden="true">↗</span></a>
  );

  /** 공모전이면 제목과 마감을 채운 모집 글로 이어진다 */
  const together = (r: ContestRecommendation) => (kind === "contest" && (left(r) ?? 0) >= 0 ? <Link className={s.out} href={contestHref(r.notice.title, r.notice.applyEnd)}>같이 나갈 사람 찾기</Link> : null);

  function body() {
    if (rows === null) return <><p className={`${h.none} ${s.wait}`} role="status">{copy.wait}</p><div className={s.loading} aria-hidden="true"><i /><i /><i /></div></>;
    if (rows === "failed") return <SectionFailed className={h.none} message={copy.failed} onRetry={onRetry} />;
    if (rows.length === 0) return <p className={h.none}>{copy.empty}</p>;
    const [first, ...rest] = rows, days = left(first);
    return (
      <>
        <article className={s.first}>
          <b className={s.day} data-soon={soon(days)}>{days !== null && days > 0 ? `마감이 ${days}일 남았어요` : leftLabel(first.notice.applyEnd, today)}</b>
          <h3>{first.notice.title}</h3>
          <p className={s.why}>{first.why}</p>
          <span className={s.meta}>{meta(first)}</span>
          <div className={s.go}>{link(first)}{together(first)}<SaveButton documentId={first.notice.id} initial={first.saved} /></div>
        </article>
        <ul className={s.list}>
          {(more ? rest : rest.slice(0, 2)).map((r) => {
            const n = left(r);
            return (
              <li key={r.notice.id}>
                <b className={s.day} data-soon={soon(n)}>
                  {n === null ? <small>마감일은 원문에 있어요</small> : n > 0 ? <>{n}일<small>남았어요</small></> : n === 0 ? <>오늘<small>까지예요</small></> : <small>마감됐어요</small>}
                </b>
                <div>
                  <h3>{r.notice.title}</h3>
                  <p>{r.why}</p>
                  <span className={s.meta}>{meta(r)}</span>
                  {link(r)} {together(r)}
                </div>
                <SaveButton documentId={r.notice.id} initial={r.saved} />
              </li>
            );
          })}
        </ul>
        {!more && rest.length > 2 ? <Button className={s.after} onClick={() => setMore(true)}>{rest.length - 2}개 더 보기</Button> : null}
      </>
    );
  }

  return (
    <section className={h.sec}>
      <h2 className={s.title}>{copy.title}</h2>
      <p className={s.sub}>{copy.sub}</p>
      {body()}
    </section>
  );
}
