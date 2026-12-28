"use client";

import Link from "next/link";
import { useState } from "react";
import type { HomeData, Me } from "@/lib/api";
import { agoLabel } from "@/lib/notice";
import { useLastSeen } from "@/lib/seen";
import { KnowledgeTree, type Hot } from "./KnowledgeTree";
import s from "@/app/(app)/home.module.css";

const SAY = "점에 마우스를 올리거나 눌러 보세요.", NEW_ROWS = 3;
// 지원 자격을 확인할 때 쓰는 값 세 가지. 넣은 만큼 막대가 찬다
const FIELDS = [["gpa", "성적을 받으면"], ["language", "어학 점수를 넣으면"], ["secondMajor", "복수전공·부전공을 넣으면"]] as const;

/** 내 브레인(풀블리드 띠): 나 → 관심 분야 → 공지 그래프, 같은 내용의 숫자, 지난 방문 뒤 새로 붙은 공지, 지원 자격 정보를 얼마나 넣었는지. */
export function MyKnowledge({ knowledge, unlocks, me }: { knowledge: NonNullable<HomeData["knowledge"]>; unlocks: HomeData["unlocks"]; me: Me }) {
  const seen = useLastSeen("cg_home_seen");
  const [now] = useState(() => new Date());
  const [hot, setHot] = useState<Hot>(null);
  const all = knowledge.groups.flatMap((g) => g.notices.map((n) => ({ ...n, group: g })));
  // 처음이면 붙은 공지를 모두 센다
  const fresh = all.filter((n) => seen === null || n.at > seen), when = new Map(all.map((n) => [n.id, agoLabel(n.at, n.kind, now)]));
  const filled = FIELDS.filter(([key]) => me[key] !== null).length, next = FIELDS.find(([key]) => me[key] === null);
  return (
    <section className={`${s.sec} ${s.band}`} id="know">
      <h2>내 브레인<Link href="/knowledge">크게 보기</Link></h2>
      <div className={s.know}>
        <div>
          <KnowledgeTree groups={knowledge.groups} fresh={new Set(fresh.map((n) => n.id))} when={(id) => when.get(id) ?? ""} hot={hot} onHot={setHot} />
          {all.length > 0 ? (
            <>
              <p className={s.say} aria-live="polite">{hot?.say ?? SAY}</p>
              <p className={s.key}><span data-k="SAVED">저장한 공지</span><span data-k="VIEWED">열어 본 공지</span><span data-k="new">지난 방문 뒤 새로 붙음</span></p>
            </>
          ) : <p className={s.say}>공지를 저장하면 여기에 이어져요.</p>}
        </div>
        <div>
          <dl className={s.nums}>
            <div><dt>새로 붙은 공지</dt><dd>{fresh.length}</dd></div>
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
            {next ? <Link href={`/me#${next[0]}`}>{next[1]} {unlocks[next[0]] > 0 ? `${unlocks[next[0]]}건을 더` : "더 많은 공지를"} 확인해 드려요</Link> : null}
          </div>
        </div>
      </div>
    </section>
  );
}
