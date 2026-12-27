"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { BannerSlot } from "@/components/banner/BannerSlot";
import e from "@/components/event/event.module.css";
import { Icon } from "@/components/Icon";
import { PromotionRows, PromotionRowsSkeleton } from "@/components/promotion/PromotionRows";
import s from "@/components/promotion/promotion.module.css";
import { LoadFailed } from "@/components/state/AppStates";
import { getPromotions, type PromotionStage, type PromotionSummary } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { EVENTS, nowOf, syncClock, type ServerClock } from "@/lib/event";
import { stageAt } from "@/lib/promotion";

const TABS: { stage: PromotionStage; label: string; empty: string }[] = [
  { stage: "NOW", label: "진행 중", empty: "새 이벤트가 열리면 여기에 보여요." },
  { stage: "SOON", label: "곧 열려요", empty: "열릴 이벤트가 정해지면 여기에 보여요." },
  { stage: "ENDED", label: "끝났어요", empty: "끝난 이벤트의 결과를 여기에서 볼 수 있어요." },
];
const TICK_MS = 1000;

/** 세종캠퍼스가 여는 이벤트. 시각이 지나면 다시 받지 않아도 묶음이 옮겨 간다 */
export default function PromotionsPage() {
  const [found, setFound] = useState<{ promotions: PromotionSummary[]; clock: ServerClock } | null>(null), [error, setError] = useState("");
  const [now, setNow] = useState(0), [tab, setTab] = useState<PromotionStage>("NOW");
  useEffect(() => {
    getPromotions().then(({ serverTime, promotions }) => { setFound({ promotions, clock: syncClock(serverTime) }); setNow(Date.parse(serverTime)); }, (err) => setError(reasonOf(err)));
  }, []);
  useEffect(() => {
    if (!found) return;
    const timer = setInterval(() => setNow(nowOf(found.clock)), TICK_MS);
    return () => clearInterval(timer);
  }, [found]);
  if (error) return <LoadFailed title="이벤트를 불러오지 못했어요" desc={error} />;
  const shown = found?.promotions.filter((it) => stageAt(it, now) === tab) ?? [];
  // 끝난 것은 최근 것부터, 나머지는 먼저 끝나거나 열리는 것부터
  const rows = tab === "ENDED" ? shown.toReversed() : tab === "SOON" ? shown.toSorted((a, b) => Date.parse(a.startsAt) - Date.parse(b.startsAt)) : shown;
  const { label, empty } = TABS.find((it) => it.stage === tab)!;
  return (
    <div className={e.page}>
      <h1>이벤트</h1>
      <p className={s.sub}>세종캠퍼스가 열어요. 학생회와 동아리의 행사는 <Link href={EVENTS}>행사</Link>에서 볼 수 있어요.</p>
      <div className={s.tabs} role="tablist" aria-label="이벤트">
        {TABS.map((it) => (
          <button key={it.stage} type="button" role="tab" id={`tab-${it.stage}`} aria-selected={tab === it.stage} aria-controls="promotions" tabIndex={tab === it.stage ? 0 : -1} onClick={() => setTab(it.stage)}
            onKeyDown={(event) => {
              const step = { ArrowRight: 1, ArrowLeft: -1 }[event.key];
              if (!step) return;
              const next = TABS[(TABS.indexOf(it) + step + TABS.length) % TABS.length].stage;
              setTab(next);
              document.getElementById(`tab-${next}`)?.focus();
            }}>{it.label}</button>
        ))}
      </div>
      <div id="promotions" className={s.list} role="tabpanel" aria-label={label}>
        {tab === "NOW" ? <BannerSlot place="PROMOTIONS" /> : null}
        {!found ? <PromotionRowsSkeleton /> : rows.length ? <PromotionRows promotions={rows} now={now} /> : <p className={s.empty}>{empty}</p>}
      </div>
      <Link href="/me#credit" className={`${e.past} hit`}>매일 하는 미션<Icon name="next" size={20} /></Link>
    </div>
  );
}
