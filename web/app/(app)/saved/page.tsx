"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { SaveButton } from "@/components/SaveButton";
import { Skeleton, THREE } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { StateScreen } from "@/components/state/StateScreen";
import { NewsCell } from "@/components/studentNews/NewsCell";
import n from "@/components/studentNews/studentNews.module.css";
import ui from "@/components/ui.module.css";
import { ApiError, getSavedStudentNews, getSaves, type SaveCard, recordView, type StudentNews } from "@/lib/api";
import { interestIcon, interestLabel } from "@/lib/interests";
import { STATUS_LABEL } from "@/lib/notice";
import { dueLabel, groupSaves, localDate } from "@/lib/saves";
import s from "../account.module.css";

// 저장을 풀어도 그 줄은 화면을 떠날 때까지 남아서, 다시 누르면 저장된다
function Row({ card, today, tail }: { card: SaveCard; today: string; tail: "category" | "organization" }) {
  const off = card.status !== "CURRENT";
  const state = off ? STATUS_LABEL[card.status as keyof typeof STATUS_LABEL] : dueLabel(card.applyEnd, today);
  const label = <>{card.title}<small>{state} · {tail === "category" ? interestLabel(card.category) : card.organization}</small></>;
  return (
    <li data-off={off ? "" : undefined}>
      {/* 원문이 사라졌으면 404로 보내지 않고 저장해 둔 내용을 보여 준다 */}
      {card.status === "GONE"
        ? <Link href={`/notices/${card.id}`}>{label}</Link>
        : <a href={card.url} target="_blank" rel="noopener noreferrer" onClick={() => recordView(card.id)}>{label}</a>}
      <SaveButton documentId={card.id} initial />
    </li>
  );
}

export default function SavedPage() {
  const [rows, setRows] = useState<SaveCard[] | null>(null);
  const [error, setError] = useState(""), [news, setNews] = useState<StudentNews[]>([]);
  const [today] = useState(() => localDate());
  useEffect(() => {
    // 학생 소식은 받지 못해도 저장한 공지를 보는 데 지장이 없다
    Promise.all([getSaves(), getSavedStudentNews().catch(() => [])]).then(([saves, found]) => { setNews(found); return saves; }).then(setRows, (err) => setError(err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요."));
  }, []);

  if (error) return <LoadFailed title="저장한 공지를 불러오지 못했어요" desc={error} />;
  if (rows?.length === 0 && !news.length) {
    return (
      <StateScreen
        tabs art="saved" title="마음에 드는 공지를 저장해 보세요" desc="답이나 지도에서 책갈피를 누르면 여기에 모여요."
        main={<Link href="/" className={`${ui.btn} ${ui.main}`}>질문하러 가기</Link>}
      />
    );
  }
  // 받기 전에는 비었는지 몰라 제목도 덩어리다
  if (!rows) {
    return (
      <div className={s.page} inert>
        <h1><Skeleton w="6em" /></h1>
        <section className={s.soon}>
          <h2><Skeleton w="5em" /></h2>
          <ul className={s.list}>
            {THREE.map((i) => <li key={i}><a><Skeleton w="75%" /><small><Skeleton w="40%" /></small></a><Skeleton w="24px" h="24px" style={{ justifySelf: "center" }} /></li>)}
          </ul>
        </section>
      </div>
    );
  }
  const groups = groupSaves(rows, today);
  return (
    <div className={s.page}>
      <h1>저장한 공지</h1>
      {groups.soon.length > 0 ? (
        <section className={s.soon}>
          <h2>곧 마감해요</h2>
          <ul className={s.list}>{groups.soon.map((c) => <Row key={c.id} card={c} today={today} tail="category" />)}</ul>
        </section>
      ) : null}
      {groups.categories.length + groups.past.length > 0 ? (
        <div className={s.cats} data-first={groups.soon.length === 0 ? "" : undefined}>
          {groups.categories.map(({ code, rows: list }) => {
            const icon = interestIcon(code);
            return (
              <details key={code}>
                <summary>
                  <span className={s.ic}>{icon ? <svg className="ic" viewBox="0 0 24 24" aria-hidden="true"><path d={icon} /></svg> : null}</span>
                  <span>{interestLabel(code)}</span><b>{list.length}건</b>
                </summary>
                <ul className={s.list}>{list.map((c) => <Row key={c.id} card={c} today={today} tail="organization" />)}</ul>
              </details>
            );
          })}
          {groups.past.length > 0 ? (
            <details className={s.old}>
              <summary><span>지난 공지</span><b>{groups.past.length}건</b></summary>
              <ul className={s.list}>{groups.past.map((c) => <Row key={c.id} card={c} today={today} tail="category" />)}</ul>
            </details>
          ) : null}
        </div>
      ) : null}
      {news.length ? <section className={n.group}><h2>학생 소식</h2><ul className={n.grid}>{news.map((it) => <li key={it.id}><NewsCell news={it} /></li>)}</ul></section> : null}
    </div>
  );
}
