"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import type { HomeData, Me } from "@/lib/api";
import { agoLabel } from "@/lib/notice";
import { KnowledgeTree, type Hot } from "./KnowledgeTree";
import s from "@/app/(app)/home.module.css";

const SEEN_KEY = "cg_home_seen", SAY = "점에 마우스를 올리거나 눌러 보세요.", NEW_ROWS = 3;
// 지원 자격을 확인할 때 쓰는 값 세 가지. 넣은 만큼 막대가 찬다
const FIELDS = [["gpa", "평점을"], ["language", "어학 점수를"], ["secondMajor", "복수전공·부전공을"]] as const;

/** 내 지식(풀블리드 띠): 나 → 관심 분야 → 공지 그래프, 같은 내용의 숫자, 지난 방문 뒤 새로 붙은 공지, 지원 자격 정보를 얼마나 넣었는지. */
export function MyKnowledge({ knowledge, unlocks, me }: { knowledge: HomeData["knowledge"]; unlocks: HomeData["unlocks"]; me: Me }) {
  // 지난 방문 시각은 들어올 때 한 번 읽고, 홈을 떠날 때 지금으로 바꾼다
  const [seen] = useState(() => localStorage.getItem(SEEN_KEY));
  const [now] = useState(() => new Date());
  const [hot, setHot] = useState<Hot>(null);
  useEffect(() => {
    const leave = () => localStorage.setItem(SEEN_KEY, new Date().toISOString());
    addEventListener("pagehide", leave);
    return () => { removeEventListener("pagehide", leave); leave(); };
  }, []);
  const all = knowledge.groups.flatMap((g) => g.notices.map((n) => ({ ...n, group: g })));
  // 처음이면 붙은 공지를 모두 센다
  const fresh = all.filter((n) => seen === null || n.at > seen), when = new Map(all.map((n) => [n.id, agoLabel(n.at, n.kind, now)]));
  const filled = FIELDS.filter(([key]) => me[key] !== null).length, next = FIELDS.find(([key]) => me[key] === null);
  return (
    <section className={`${s.sec} ${s.band}`} id="know">
      <h2>내 지식<Link href="/me">내 정보에서 자세히</Link></h2>
      <div className={s.know}>
        <div>
          <KnowledgeTree groups={knowledge.groups} fresh={new Set(fresh.map((n) => n.id))} when={(id) => when.get(id) ?? ""} hot={hot} onHot={setHot} />
          {all.length > 0 ? (
            <>
              <p className={s.say} aria-live="polite">{hot?.say ?? SAY}</p>
              <p className={s.key}><span data-k="SAVED">저장한 공지</span><span data-k="VIEWED">열어 본 공지</span><span data-k="new">지난 방문 뒤 새로 붙음</span></p>
            </>
          ) : <p className={s.say}>저장하거나 열어 본 공지가 쌓이면 내 관심이 여기에 나와요.</p>}
        </div>
        <div>
          <dl className={s.nums}>
            <div><dt>새로 붙은 지식</dt><dd>{fresh.length}</dd></div>
            <div><dt>저장한 공지</dt><dd>{knowledge.saved}</dd></div>
            <div><dt>이번 주 마감</dt><dd>{knowledge.closingThisWeek}</dd></div>
          </dl>
          {fresh.length > 0 ? (
            <>
              <h3 className={s.newh}>지난 방문 뒤 새로 붙었어요</h3>
              {fresh.slice(0, NEW_ROWS).map((n) => (
                <Link key={n.id} className={s.newrow} href={`/notices/${n.id}`} onPointerEnter={() => setHot({ group: n.group.code, leaf: n.id, say: `${n.short} · ${when.get(n.id)}` })} onPointerLeave={() => setHot(null)}>
                  <i data-k={n.kind} /><span>{n.short}<small>{n.group.label} · {when.get(n.id)}</small></span>
                </Link>
              ))}
            </>
          ) : null}
          <div className={s.prog}>
            <b>{next ? `지원 자격 정보 ${FIELDS.length}개 중 ${filled}개를 넣었어요` : "지원 자격 정보를 모두 넣었어요"}</b>
            <div className={s.bar} role="img" aria-label={`${FIELDS.length}개 중 ${filled}개 넣음`}>{FIELDS.map(([key], i) => <i key={key} data-on={i < filled ? "" : undefined} />)}</div>
            {next ? <Link href="/me#profile">{next[1]} 넣으면 {unlocks[next[0]] > 0 ? `${unlocks[next[0]]}건을 더` : "더 많은 공지를"} 확인해 드려요</Link> : null}
          </div>
        </div>
      </div>
    </section>
  );
}
