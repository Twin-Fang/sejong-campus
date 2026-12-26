"use client";

import Link from "next/link";
import { Icon } from "@/components/Icon";
import type { Gathering } from "@/lib/api";
import { GATHER, kindOf, shareOf } from "@/lib/gather";
import { won } from "@/lib/market";
import { MEETS } from "@/lib/meet";
import { whenLabel } from "@/lib/when";
import s from "./gather.module.css";

/** 채팅방 위에 붙는 글 요약. 만나는 시각이 있으면 때와 곳을, 없으면 약속 시간 정하기를 보인다 */
export function GatherStrip({ item, roomId }: { item: Gathering; roomId: string }) {
  const { meeting, label, icon } = kindOf(item.type), { fare, participantCount } = item;
  const money = item.type === "TAXI" && fare ? `예상 ${won(fare)}${participantCount > 1 ? ` · ${participantCount}명이면 한 사람 ${won(shareOf(fare, participantCount))}` : ""}` : "";
  return (
    <div className={s.strip}>
      <Link href={`${GATHER}/${item.id}`} aria-label={`${item.title} 글 보기`}>
        <Icon name={meeting ? icon : "calendar"} />
        <span><strong>{meeting ? `${whenLabel(item.deadline)} · ${item.place}` : "언제 만날지 정해 보세요"}</strong><small>{meeting ? money || label : "수업 시간은 미리 빼 드려요"}</small></span>
        {meeting ? <Icon name="next" size={20} /> : null}
      </Link>
      {meeting ? null : <Link href={`${MEETS}/new?room=${roomId}`} className={s.stripAct}>약속 시간 정하기</Link>}
    </div>
  );
}
