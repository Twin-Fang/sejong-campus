"use client";

import Link from "next/link";
import { useState } from "react";
import { CategoryIcon } from "@/components/CategoryIcon";
import { InterestGuide } from "@/components/home/InterestGuide";
import { Icon } from "@/components/Icon";
import { SaveButton } from "@/components/SaveButton";
import { SectionFailed } from "@/components/state/AppStates";
import type { Recommended } from "@/lib/api";
import { leftLabel, VERDICT_LABEL } from "@/lib/notice";
import { localDate } from "@/lib/saves";
import s from "@/app/(app)/home.module.css";

const RESULT_ICON = { MATCH: "check", MISMATCH: "no", UNKNOWN: "unknown" } as const;

/** 나에게 맞는 공지(벤토): 가장 맞는 공지 하나가 큰 칸, 나머지가 작은 칸이다. 큰 칸은 지원할 수 있을 때만 크림슨으로 채우고 조건을 미리 보인다. */
export function FitNotices({ rows: found }: { /** null은 불러오지 못함 */ rows: Recommended[] | null }) {
  const [only, setOnly] = useState<Recommended["verdict"] | null>(null);
  const rows = found ?? [], today = localDate(), count = (v: Recommended["verdict"]) => rows.filter((r) => r.verdict === v).length;
  const tabs: [Recommended["verdict"] | null, string][] = [[null, `모두 ${rows.length}`], ["ELIGIBLE", `${VERDICT_LABEL.ELIGIBLE} ${count("ELIGIBLE")}`], ["CHECK", `${VERDICT_LABEL.CHECK} ${count("CHECK")}`]];
  return (
    <section className={s.sec} id="fit">
      <h2>나에게 맞는 공지</h2>
      <InterestGuide />
      {!found ? <SectionFailed className={s.none} message="나에게 맞는 공지를 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요." /> : rows.length === 0 ? <p className={s.none}>관심 분야에 맞는 새 공지가 올라오면 여기에 보여요.</p> : (
        <p className={s.pick}>{tabs.map(([v, label]) => <button key={label} type="button" aria-pressed={only === v} onClick={() => setOnly(v)}>{label}</button>)}</p>
      )}
      <ul className={s.fit}>
        {rows.map((r, i) => {
          const ok = r.verdict === "ELIGIBLE", big = i === 0;
          return (
            <li key={r.id} hidden={only !== null && r.verdict !== only} data-on={ok ? "" : undefined} data-big={big ? "" : undefined}>
              <Link href={`/notices/${r.id}`}>
                <CategoryIcon code={r.category} />
                {big ? <span className={s.pre}>{r.preview.map((c) => <span key={c.text}>{c.result ? <Icon name={RESULT_ICON[c.result]} /> : null}{c.text}</span>)}</span> : null}
                <span className={s.what}>{r.title}<small><Icon name={ok ? "check" : "unknown"} /><b>{VERDICT_LABEL[r.verdict]}</b> · {r.why}</small></span>
                <em data-plain={r.applyEnd ? undefined : ""}>{leftLabel(r.applyEnd, today)}</em>
              </Link>
              <SaveButton documentId={r.id} initial={r.saved} />
            </li>
          );
        })}
      </ul>
    </section>
  );
}
