"use client";

import { useMemo, useState } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import ui from "@/components/ui.module.css";
import { confirmMeet, type Meet, type MeetTime } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { countText, dayText, isInTable, rowsOf, sameTime, seoulNow, SLOT_MINUTES, slotOf, slotsIn, slotsOf, timeText, toTime } from "@/lib/meet";
import { toast, toastError } from "@/lib/toast";
import { isStale, type useMeet } from "@/lib/useMeet";
import { MeetGrid, type Drag } from "./MeetGrid";
import s from "./meet.module.css";

/** 끌어서 만든 네모 안의 칸을 모두 칠하거나 지운다. 마우스와 손가락은 처음 칸을 뒤집고, 키보드로 이을 때는 처음 칸을 따른다 */
function paint(meet: Meet, mine: string[], { from, to, extend }: Drag): string[] {
  const rows = rowsOf(meet), on = mine.includes(slotOf(meet.dates[from.day], rows[from.row])) === extend, inside = new Set<string>();
  for (let day = Math.min(from.day, to.day); day <= Math.max(from.day, to.day); day++) for (let row = Math.min(from.row, to.row); row <= Math.max(from.row, to.row); row++) inside.add(slotOf(meet.dates[day], rows[row]));
  const rest = mine.filter((it) => !inside.has(it));
  return on ? [...rest, ...inside].sort() : rest;
}

/** 사람 수가 많을수록 진하다 */
const heat = (share: number) => `color-mix(in srgb, var(--seed-color-fg-brand) ${Math.round(100 * share ** 1.3)}%, var(--seed-color-bg-layer-default))`;

/** 시간을 정하기 전의 방. 넓은 화면은 내 시간과 모두의 시간을 나란히, 휴대폰은 탭으로 보인다 */
export function MeetRoom({ meet, state, wide }: { meet: Meet; state: ReturnType<typeof useMeet>; wide: boolean }) {
  const { mine, draft, responded, saving, saved, problem, change, save, draw } = state;
  const [preview, setPreview] = useState<string[] | null>(null), [tab, setTab] = useState<"mine" | "all">(responded ? "all" : "mine");
  const [chosen, setChosen] = useState<MeetTime | null>(null), [asking, setAsking] = useState<MeetTime | null>(null), [busy, setBusy] = useState(false);
  const { participants, recommendations } = meet, total = participants.length, painted = preview ?? mine;

  // 바로 저장하는 넓은 화면에서는 칠하는 대로 모두의 시간에도 보인다. 휴대폰에서는 저장한 것만 센다
  const people = useMemo(() => participants.map((it) => ({ ...it, slots: new Set(it.me && wide ? painted : it.slots), responded: it.responded || (it.me && wide && painted.length > 0) })), [participants, painted, wide]);
  const counts = useMemo(() => { const found = new Map<string, number>(); for (const it of people) for (const slot of it.slots) found.set(slot, (found.get(slot) ?? 0) + 1); return found; }, [people]);
  const paintedSet = new Set(painted), busySlots = new Set(meet.busySlots);

  const time = chosen && isInTable(chosen, meet) ? chosen : recommendations[0] ?? null, range = time ? slotsIn(time) : [], inRange = new Set(range);
  const able = people.filter((it) => range.every((slot) => it.slots.has(slot))), waiting = people.filter((it) => !it.responded), unable = people.filter((it) => it.responded && !able.includes(it));
  const names = (list: typeof people) => list.map((it) => (it.me ? "나" : it.name)).join(", ");
  const past = time !== null && `${time.date}T${time.startTime}` <= seoulNow();

  function drawing(drag: Drag) {
    draw(true);
    setPreview(paint(meet, mine, drag));
  }
  function drawn(drag: Drag) {
    draw(false);
    setPreview(null);
    change(paint(meet, mine, drag));
  }
  /** 한 칸을 누르고 같은 날의 다른 칸을 누르면 그 사이를 모두 고른다 */
  function choose({ from, to, extend }: Drag) {
    const rows = rowsOf(meet), date = meet.dates[from.day], single = from.row === to.row, start = rows[from.row];
    const before = !extend && single && chosen?.date === date && slotsIn(chosen).length === 1 && chosen.startTime !== toTime(start) ? rows.indexOf(rows.find((it) => toTime(it) === chosen.startTime) ?? start) : from.row;
    setChosen({ date, startTime: toTime(rows[Math.min(before, to.row)]), endTime: toTime(rows[Math.max(before, to.row)] + SLOT_MINUTES) });
  }
  async function send(slots: string[]) {
    if (!await save(slots) || wide) return;
    toast("내 시간을 저장했어요");
    setTab("all");
    scrollTo(0, 0);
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
    await state.refresh();
    setBusy(false);
    setAsking(null);
  }

  const status = problem ? "" : draft || saving ? "저장하고 있어요" : saved ? "저장했어요" : "";
  return (
    <>
      <div className={`${c.tabs} ${s.phone}`} role="group" aria-label="볼 시간">
        <button type="button" aria-pressed={tab === "mine"} onClick={() => setTab("mine")}>내 시간</button>
        <button type="button" aria-pressed={tab === "all"} onClick={() => setTab("all")}>모두의 시간</button>
      </div>
      <div className={s.room}>
        <section className={s.mine} aria-labelledby="meet-mine" data-off={tab === "mine" ? undefined : ""}>
          <div className={s.part}><h2 id="meet-mine" className={s.wide}>내 시간</h2><p className={s.legend}><span><i />되는 시간</span>{busySlots.size ? <span><i className={s.class} />내 수업</span> : null}</p></div>
          <MeetGrid table={meet} label="내가 되는 시간" paint onDrag={drawing} onEnd={drawn}
            view={(slot) => { const on = paintedSet.has(slot), lesson = busySlots.has(slot); return { label: `${lesson ? "수업, " : ""}${on ? "돼요" : "고르지 않았어요"}`, selected: on, "data-on": on ? "" : undefined, "data-class": lesson ? "" : undefined }; }} />
        </section>
        <section className={s.all} aria-labelledby="meet-all" data-off={tab === "all" ? undefined : ""}>
          <div className={s.part}><h2 id="meet-all" className={s.wide}>모두의 시간</h2><small>{total}명 참여 · {total - waiting.length}명이 골랐어요</small></div>
          <MeetGrid table={meet} label="모두가 되는 시간" onDrag={(drag) => { if (drag.from.row !== drag.to.row) choose(drag); }} onEnd={(drag) => choose(drag)}
            view={(slot) => {
              const count = counts.get(slot) ?? 0, at = range.indexOf(slot);
              return { label: countText(count, total), selected: inRange.has(slot), style: count ? { background: heat(count / total) } : undefined, "data-picked": at < 0 ? undefined : "", "data-first": at === 0 ? "" : undefined, "data-last": at >= 0 && at === range.length - 1 ? "" : undefined };
            }} />
        </section>
        <div className={s.save} data-off={tab === "mine" ? undefined : ""}>
          {problem ? <p role="alert">내 시간을 저장하지 못했어요. {problem}</p> : <p role="status">{wide && status ? status : `${wide ? "끌어서 칠하면 바로 저장해요." : "끌어서 칠해 주세요. 화면은 시각이 적힌 곳을 밀면 움직여요."}${busySlots.size ? " 내 수업은 나만 볼 수 있어요." : ""}`}</p>}
          <div className={s.fill}>
            {problem ? <Button onClick={() => void send(mine)}>다시 시도하기</Button> : null}
            <Button onClick={() => change(slotsOf(meet).filter((it) => !busySlots.has(it)))}>{busySlots.size ? "수업 빼고 모두 칠하기" : "모두 칠하기"}</Button>
            {!responded && !draft ? <Button variant="link" disabled={saving} onClick={() => void send([])}>되는 시간이 없어요</Button> : null}
          </div>
        </div>
        {wide ? null : <div className={s.keep} data-off={tab === "mine" ? undefined : ""}><Button variant="main" disabled={saving || !draft} onClick={() => void send(mine)}>{draft ? "내 시간 저장하기" : responded ? "저장했어요" : "되는 시간을 칠해 주세요"}</Button></div>}
        {/* 휴대폰에서는 표를 보는 동안 추천 시간과 고른 시간이 아래에 붙어 있다 */}
        <div className={s.result} data-off={tab === "all" ? undefined : ""}>
          <section className={s.recs} aria-labelledby="meet-recs">
            <h2 id="meet-recs">추천 시간</h2>
            {recommendations.length ? (
              <div>{recommendations.map((it) => <button key={`${it.date}${it.startTime}`} type="button" aria-pressed={time !== null && sameTime(it, time)} onClick={() => setChosen(it)}><small>{countText(it.memberIds.length, total)}</small>{dayText(it.date).replace(/^\d+월 /, "")} {it.startTime}~{it.endTime}</button>)}</div>
            ) : <p className={s.note}>두 명 이상 되는 시간이 생기면 추천해 드려요.</p>}
          </section>
          <div className={s.pick}>
            <div aria-live="polite">
              {time ? (
                <>
                  <strong>{timeText(time)}</strong>
                  <p><b>{countText(able.length, total)}</b></p>
                  {able.length && able.length < total ? <p>되는 사람: {names(able)}</p> : null}
                  {unable.length ? <p>안 되는 사람: {names(unable)}</p> : null}
                  {waiting.length ? <p>고르기 전: {names(waiting)}</p> : null}
                </>
              ) : <p>칸을 누르면 누가 되는지 볼 수 있어요. 한 칸을 더 누르면 그 사이를 모두 골라요.</p>}
            </div>
            {meet.creator ? <button type="button" className={`${ui.btn} ${ui.danger}`} disabled={!time || past} onClick={() => setAsking(time)}>{past ? "지난 시간이에요" : "이 시간으로 정하기"}</button> : null}
          </div>
        </div>
      </div>
      <Dialog open={asking !== null} onClose={() => setAsking(null)} title="이 시간으로 정할까요?" actions={<><Button onClick={() => setAsking(null)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void confirm()}>정하기</Button></>}>
        {asking ? timeText(asking) : ""}{total > 1 ? ". 참여한 사람에게 알려요." : ""}
      </Dialog>
    </>
  );
}
