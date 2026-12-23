"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { SaveButton } from "@/components/SaveButton";
import { recordView, type ContestRecommendation } from "@/lib/api";
import { daysLeft, leftLabel, periodLabel } from "@/lib/notice";
import { localDate } from "@/lib/saves";
import h from "@/app/(app)/home.module.css";
import s from "./contests.module.css";

/** null은 불러오는 중, "failed"는 불러오지 못함 */
export type ContestRows = ContestRecommendation[] | null | "failed";

/** 학교 밖 공모전: 첫 건만 크게, 나머지는 목록. 지원 자격은 판정하지 않으므로 크림슨은 마감이 가까울 때만 쓴다. */
export function Contests({ rows, onRetry }: { rows: ContestRows; onRetry: () => void }) {
  const [more, setMore] = useState(false);
  const today = localDate();
  const left = ({ notice }: ContestRecommendation) => (notice.applyEnd ? daysLeft(notice.applyEnd, today) : null);
  const soon = (n: number | null) => (n !== null && n >= 0 && n <= 3 ? "" : undefined);
  // 학교 안 공지와 달리 출처를 늘 보인다. 주최 기관이 비면 서버가 출처를 넣어 주므로 두 번 적지 않는다
  const meta = ({ notice: n }: ContestRecommendation) => [n.source, n.organization === n.source ? "" : n.organization, periodLabel(null, n.applyEnd)].filter(Boolean).join(" · ");
  const link = ({ notice: n }: ContestRecommendation) => (
    <a className={s.out} href={n.url} target="_blank" rel="noopener noreferrer" onClick={() => recordView(n.id)}>원문 보기<span aria-hidden="true">↗</span></a>
  );

  function body() {
    if (rows === null) return <div className={s.loading} role="status" aria-label="찾고 있어요"><i /><i /><i /></div>;
    if (rows === "failed") return <><p className={h.none}>지금은 공모전을 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.</p><Button className={s.after} onClick={onRetry}>다시 시도하기</Button></>;
    if (rows.length === 0) return <p className={h.none}>내 전공이나 관심 분야에 맞는 공모전이 올라오면 여기에 보여요.</p>;
    const [first, ...rest] = rows, days = left(first);
    return (
      <>
        <article className={s.first}>
          <b className={s.day} data-soon={soon(days)}>{days === null ? "마감일은 원문에 있어요" : days > 0 ? `마감이 ${days}일 남았어요` : leftLabel(first.notice.applyEnd, today)}</b>
          <h3>{first.notice.title}</h3>
          <p className={s.why}>{first.why}</p>
          <span className={s.meta}>{meta(first)}</span>
          <div className={s.go}>{link(first)}<SaveButton documentId={first.notice.id} initial={first.saved} /></div>
        </article>
        <ul className={s.list}>
          {(more ? rest : rest.slice(0, 2)).map((r) => {
            const n = left(r);
            return (
              <li key={r.notice.id}>
                <b className={s.day} data-soon={soon(n)}>
                  {n === null ? <small>마감일은 원문에</small> : n > 0 ? <>{n}일<small>남았어요</small></> : n === 0 ? <>오늘<small>까지예요</small></> : <small>마감됐어요</small>}
                </b>
                <div>
                  <h3>{r.notice.title}</h3>
                  <p>{r.why}</p>
                  <span className={s.meta}>{meta(r)}</span>
                  {link(r)}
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
    <section className={h.sec} id="contest">
      <h2 className={s.title}>학교 밖 공모전</h2>
      <p className={s.sub}>링커리어와 데이콘에서 골랐어요. 지원 조건은 원문에서 확인해 주세요.</p>
      {body()}
    </section>
  );
}
