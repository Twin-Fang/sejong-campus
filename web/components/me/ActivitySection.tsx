"use client";

import Link from "next/link";
import { useState } from "react";
import s from "@/app/(app)/account.module.css";
import { LineIcon } from "@/components/ProfileForm";
import { Skeleton, THREE } from "@/components/Skeleton";
import type { Activity } from "@/lib/api";
import { interestIcon } from "@/lib/interests";
import { agoLabel, leftLabel } from "@/lib/notice";
import { localDate } from "@/lib/saves";

const EMPTY = "공지를 저장하거나 열어 보면 여기에 쌓여요.";

/** 내 활동을 받기 전의 모습. 실제처럼 첫 분야는 펴 둔다. */
export function ActivitySkeleton() {
  return (
    <ul className={s.groups} inert>
      {THREE.map((i) => (
        <li key={i}>
          <details open={i === 0}>
            <summary>
              <Skeleton w="32px" h="32px" />
              <b><Skeleton w="4em" /></b>
              <span className={s.bar}><Skeleton h="10px" /></span>
              <span><Skeleton w="8em" /></span>
              <i />
            </summary>
            <ul className={s.in}>
              {THREE.map((j) => <li key={j}><a><Skeleton w="70%" /><small><Skeleton w="40%" /></small></a></li>)}
            </ul>
          </details>
        </li>
      ))}
    </ul>
  );
}

/** 내 활동: 분야마다 저장한 수와 열어 본 수를 막대 하나로 보이고, 누르면 그 분야의 공지가 펴진다. */
export function ActivitySection({ groups }: { groups: Activity["byCategory"] }) {
  const [now] = useState(() => new Date());
  const today = localDate(now);
  // 막대 길이는 공지가 가장 많은 분야를 100%로 잡는다
  const most = Math.max(0, ...groups.map((g) => g.saved + g.viewed));
  if (most === 0) return <p className={s.none}>{EMPTY}</p>;
  const width = (count: number) => ({ width: `${(count / most) * 100}%` });
  return (
    <>
      <ul className={s.groups}>
        {groups.map((g, i) => (
          <li key={g.code}>
            <details open={i === 0}>
              <summary>
                <LineIcon d={interestIcon(g.code) ?? ""} />
                <b><Link href={`/interests/${g.code}`}>{g.label}</Link>{g.chosen ? <small>고른 관심</small> : null}</b>
                <span className={s.bar} role="img" aria-label={`저장 ${g.saved}건, 열어 봄 ${g.viewed}건`}><i style={width(g.saved)} /><u style={width(g.viewed)} /></span>
                <span>저장 {g.saved} · 열어 봄 {g.viewed}</span>
                <svg className="ic" viewBox="0 0 24 24" aria-hidden="true"><path d="m9 6 6 6-6 6" /></svg>
              </summary>
              <ul className={s.in}>
                {g.notices.length === 0 ? <li><p>{EMPTY}</p></li> : g.notices.map((n) => (
                  <li key={n.id}><Link href={`/notices/${n.id}`}>{n.title}<small>{leftLabel(n.applyEnd, today, n.status)} · {agoLabel(n.at, n.kind, now)}</small></Link></li>
                ))}
              </ul>
            </details>
          </li>
        ))}
      </ul>
      <p className={s.key}><span>저장</span><span>열어 봄</span></p>
    </>
  );
}
