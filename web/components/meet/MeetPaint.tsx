"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import type { Meet } from "@/lib/api";
import { rowsOf, slotOf, slotsOf } from "@/lib/meet";
import { toast } from "@/lib/toast";
import type { useMeet } from "@/lib/useMeet";
import { MeetGrid, type Drag } from "./MeetGrid";
import s from "./meet.module.css";
import { useWeeks } from "./useWeeks";

/** 끌어서 만든 네모 안의 칸을 모두 칠하거나 지운다. 마우스와 손가락은 처음 칸을 뒤집고, 키보드로 이을 때는 처음 칸을 따른다 */
function paint(table: Pick<Meet, "dates" | "startTime" | "endTime">, mine: string[], { from, to, extend }: Drag): string[] {
  const { dates } = table, rows = rowsOf(table), on = mine.includes(slotOf(dates[from.day], rows[from.row])) === extend, inside = new Set<string>();
  for (let day = Math.min(from.day, to.day); day <= Math.max(from.day, to.day); day++) for (let row = Math.min(from.row, to.row); row <= Math.max(from.row, to.row); row++) inside.add(slotOf(dates[day], rows[row]));
  const rest = mine.filter((it) => !inside.has(it));
  return on ? [...rest, ...inside].sort() : rest;
}

/** 내가 되는 시간을 끌어서 칠한다. 저장하기를 눌러야 저장하고, 저장하면 onSaved를 부른다 */
export function MeetPaint({ meet, state, onSaved }: { meet: Meet; state: ReturnType<typeof useMeet>; onSaved?: () => void }) {
  const { mine, draft, responded, saving, problem, change, save, draw } = state, [preview, setPreview] = useState<string[] | null>(null), { table, nav } = useWeeks(meet);
  const painted = new Set(preview ?? mine), busySlots = new Set(meet.busySlots);

  function drawing(drag: Drag) {
    draw(true);
    setPreview(paint(table, mine, drag));
  }
  function drawn(drag: Drag) {
    draw(false);
    setPreview(null);
    change(paint(table, mine, drag));
  }
  async function send(slots: string[]) {
    if (!await save(slots)) return;
    toast("내 시간을 저장했어요");
    scrollTo(0, 0);
    onSaved?.();
  }
  return (
    <section aria-labelledby="meet-mine">
      <div className={s.part}><h2 id="meet-mine">되는 시간을 칠해 주세요</h2>{nav}</div>
      <p className={s.guide}>끌어서 칠하고, 칠한 곳을 다시 끌면 지워요.<span className={s.phone}> 화면은 시각이 적힌 곳을 밀면 움직여요.</span>{busySlots.size ? " 내 수업은 나만 볼 수 있어요." : ""}</p>
      <MeetGrid table={table} label="내가 되는 시간" paint onDrag={drawing} onEnd={drawn}
        view={(slot) => { const on = painted.has(slot), lesson = busySlots.has(slot); return { label: `${lesson ? "수업, " : ""}${on ? "돼요" : "고르지 않았어요"}`, selected: on, "data-on": on ? "" : undefined, "data-class": lesson ? "" : undefined }; }} />
      <div className={s.fill}>
        <p className={s.legend}><span><i />되는 시간</span>{busySlots.size ? <span><i className={s.class} />내 수업</span> : null}</p>
        <Button onClick={() => change(slotsOf(meet).filter((it) => !busySlots.has(it)))}>{busySlots.size ? "수업 빼고 모두 칠하기" : "모두 칠하기"}</Button>
        {!responded && !draft ? <Button variant="link" disabled={saving} onClick={() => void send([])}>되는 시간이 없어요</Button> : null}
      </div>
      <div className={s.keep}>
        {problem ? <p role="alert">내 시간을 저장하지 못했어요. {problem}</p> : null}
        <Button variant="main" disabled={saving || !draft} onClick={() => void send(mine)}>{draft ? "내 시간 저장하기" : responded ? "저장했어요" : "되는 시간을 칠해 주세요"}</Button>
      </div>
    </section>
  );
}
