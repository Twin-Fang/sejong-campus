import type { EntryEvent } from "@/lib/api";
import { audienceText, people, receiveText } from "@/lib/event";
import s from "./event.module.css";

/** 언제, 어디서 받는지. full이면 수량과 대상, 늦으면 어떻게 되는지까지 적는다 */
export function Facts({ event, now, full }: { event: EntryEvent; now: number; full?: boolean }) {
  const rows = [["언제", receiveText(event, now)], ["어디", event.place]];
  if (full) {
    rows.push(["수량", `${people(event.capacity)} · 한 사람에 하나`], ["대상", audienceText(event)]);
    if (event.lateMinutes) rows.push(["안내", `${event.lateMinutes}분 안에 오지 않으면 다음 순번에게 넘어가요`]);
  }
  return <dl className={s.facts}>{rows.map(([name, value]) => <div key={name}><dt>{name}</dt><dd>{value}</dd></div>)}</dl>;
}
