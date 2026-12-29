"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { Face } from "@/components/Face";
import ui from "@/components/ui.module.css";
import { confirmMeet, type Meet, type MeetParticipant, type MeetTime } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { countText, dayText, isInTable, rowsOf, sameTime, seoulNow, SLOT_MINUTES, slotsIn, timeText, toTime } from "@/lib/meet";
import { toast, toastError } from "@/lib/toast";
import { isStale } from "@/lib/useMeet";
import { MeetGrid, type Drag } from "./MeetGrid";
import s from "./meet.module.css";
import { useWeeks } from "./useWeeks";

/** 사람 수가 많을수록 진하다 */
const heat = (share: number) => `color-mix(in srgb, var(--seed-color-fg-brand) ${Math.round(100 * share ** 1.3)}%, var(--seed-color-bg-layer-default))`;
const SCALE = [0, .25, .5, .75, 1];
const titleOf = (one: MeetParticipant | undefined) => (!one ? "모두의 시간" : !one.responded ? `${one.name} 님은 아직 고르기 전이에요` : one.me ? "내가 되는 시간" : `${one.name} 님이 되는 시간`);

/** 시간을 정하기 전의 방. 모두의 시간을 보고, 사람을 누르면 그 사람의 시간만 본다 */
export function MeetRoom({ meet, refresh }: { meet: Meet; refresh: () => Promise<void> }) {
  const [chosen, setChosen] = useState<MeetTime | null>(null), [focusedId, setFocusedId] = useState<string | null>(null), [asking, setAsking] = useState<MeetTime | null>(null), [busy, setBusy] = useState(false);
  const { participants: people, recommendations } = meet, total = people.length, { table, nav, show } = useWeeks(meet);
  // 보던 사람이 약속에서 나가면 모두의 시간으로 돌아간다
  const focused = people.find((it) => it.memberId === focusedId), counts = new Map<string, number>();
  for (const it of focused ? [focused] : people) for (const slot of it.slots) counts.set(slot, (counts.get(slot) ?? 0) + 1);

  const time = chosen && isInTable(chosen, meet) ? chosen : recommendations[0] ?? null, range = time ? slotsIn(time) : [], inRange = new Set(range);
  const able = people.filter((it) => time && range.every((slot) => it.slots.includes(slot))), waiting = people.filter((it) => !it.responded), unable = people.filter((it) => time && it.responded && !able.includes(it));
  const groups: [string, MeetParticipant[], boolean][] = time ? [["되는 사람", able, true], ["안 되는 사람", unable, false], ["고르기 전", waiting, false]] : [["시간을 고른 사람", people.filter((it) => it.responded), true], ["고르기 전", waiting, false]];
  const past = time !== null && `${time.date}T${time.startTime}` <= seoulNow();

  /** 한 칸을 누르고 같은 날의 다른 칸을 누르면 그 사이를 모두 고른다 */
  function choose({ from, to, extend }: Drag) {
    const rows = rowsOf(meet), date = table.dates[from.day], single = from.row === to.row, start = rows[from.row];
    const before = !extend && single && chosen?.date === date && slotsIn(chosen).length === 1 && chosen.startTime !== toTime(start) ? rows.indexOf(rows.find((it) => toTime(it) === chosen.startTime) ?? start) : from.row;
    setChosen({ date, startTime: toTime(rows[Math.min(before, to.row)]), endTime: toTime(rows[Math.max(before, to.row)] + SLOT_MINUTES) });
  }
  async function confirm() {
    if (!asking) return;
    setBusy(true);
    try {
      await confirmMeet(meet.id, { date: asking.date, startTime: asking.startTime, endTime: asking.endTime });
      toast("약속 시간을 정했어요");
      scrollTo(0, 0);
    } catch (err) {
      toastError(isStale(err) ? "약속이 바뀌어서 새로 불러왔어요. 시간을 다시 골라 주세요." : reasonOf(err));
    }
    await refresh();
    setBusy(false);
    setAsking(null);
  }

  return (
    <>
      <section className={s.recs} aria-labelledby="meet-recs">
        <h2 id="meet-recs">추천 시간</h2>
        {recommendations.length ? (
          <div>{recommendations.map((it) => <button key={`${it.date}${it.startTime}`} type="button" aria-pressed={time !== null && sameTime(it, time)} onClick={() => { setChosen(it); show(it.date); }}><small>{countText(it.memberIds.length, total)}</small>{dayText(it.date).replace(/^\d+월 /, "")} {it.startTime}~{it.endTime}</button>)}</div>
        ) : <p className={s.note}>두 명 이상 되는 시간이 생기면 추천해 드려요.</p>}
      </section>
      <div className={s.room}>
        <section aria-labelledby="meet-all">
          <div className={s.part}>
            <h2 id="meet-all" aria-live="polite">{titleOf(focused)}</h2>
            {focused ? <Button onClick={() => setFocusedId(null)}>모두 보기</Button> : <p className={s.scale}>0명{SCALE.map((it) => <i key={it} style={it ? { background: heat(it) } : undefined} />)}{total}명</p>}
            {nav}
          </div>
          <MeetGrid table={table} label={titleOf(focused)} onDrag={(drag) => { if (drag.from.row !== drag.to.row) choose(drag); }} onEnd={choose}
            view={(slot) => {
              const count = counts.get(slot) ?? 0, at = range.indexOf(slot);
              return { label: focused ? (count ? "돼요" : "고르지 않았어요") : countText(count, total), selected: inRange.has(slot), style: count ? { background: heat(focused ? 1 : count / total) } : undefined, "data-picked": at < 0 ? undefined : "", "data-first": at === 0 ? "" : undefined, "data-last": at >= 0 && at === range.length - 1 ? "" : undefined };
            }} />
          <p className={s.guide}>칸을 누르면 누가 되는지 볼 수 있어요. 한 칸을 더 누르면 그 사이를 모두 골라요.</p>
        </section>
        {/* 휴대폰에서는 표를 보는 동안 고른 시간과 사람이 아래에 붙어 있다 */}
        <section className={s.pick} aria-label="고른 시간과 사람">
          {time ? <p className={s.chosen} aria-live="polite"><strong>{timeText(time)}</strong><b>{countText(able.length, total)}</b></p> : null}
          <div className={s.groups}>
            {groups.map(([label, list, on]) => list.length ? (
              <div key={label} data-dim={on ? undefined : ""}>
                <h3>{label} <span>{list.length}</span></h3>
                <ul>{list.map((it) => <li key={it.memberId}><button type="button" aria-pressed={it === focused} onClick={() => setFocusedId(it === focused ? null : it.memberId)}><Face code={it.avatar} photo={it.photoUrl} size={36} /><span>{it.me ? "나" : it.name}</span></button></li>)}</ul>
              </div>
            ) : null)}
          </div>
          {meet.creator ? <button type="button" className={`${ui.btn} ${ui.danger}`} disabled={!time || past} onClick={() => setAsking(time)}>{past ? "지난 시간이에요" : "이 시간으로 정하기"}</button> : null}
        </section>
      </div>
      <Dialog open={asking !== null} onClose={() => setAsking(null)} title="이 시간으로 정할까요?" actions={<><Button onClick={() => setAsking(null)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void confirm()}>정하기</Button></>}>
        {asking ? timeText(asking) : ""}{total > 1 ? ". 참여한 사람에게 알려요." : ""}
      </Dialog>
    </>
  );
}
