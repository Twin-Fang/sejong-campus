import Link from "next/link";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import type { EventSummary } from "@/lib/api";
import { EVENTS, people, rowOf, stageOf } from "@/lib/event";
import s from "./event.module.css";

/** 행사 목록. hosted면 운영진이 보는 말로 적고 신청 현황으로 간다 */
export function EventRows({ events, now, hosted }: { events: EventSummary[]; now: number; hosted?: boolean }) {
  return (
    <ul className={s.rows}>
      {events.map((it) => {
        const { state, about, hot } = hosted ? { state: stageOf(it, now), about: `${it.hostName} · ${it.methodLabel} ${people(it.capacity)}`, hot: false } : rowOf(it, now);
        const won = hot && it.entry ? "" : undefined;
        return <li key={it.id}><Link href={`${EVENTS}/${it.id}${hosted ? "/manage" : ""}`} data-won={won}><span><em data-hot={hot || undefined}>{state}</em><strong>{it.name}</strong><small>{about}</small></span><Icon name="next" size={20} /></Link></li>;
      })}
    </ul>
  );
}

export const EventRowsSkeleton = () => <Waiting><ul className={s.rows}>{THREE.map((i) => <li key={i}><div><span><em><Skeleton w="40%" /></em><strong><Skeleton w="60%" /></strong><small><Skeleton w="50%" /></small></span></div></li>)}</ul></Waiting>;
