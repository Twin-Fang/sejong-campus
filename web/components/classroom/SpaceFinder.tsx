"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import a from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getSpaceDays, getSpaceRooms, type Companion, type SpaceDay, type SpaceKind, type SpaceReservation, type SpaceRoom } from "@/lib/api";
import { slotLabel } from "@/lib/classrooms";
import { useMaybeMe } from "@/lib/me";
import { setReturnPath } from "@/lib/returnPath";
import { localDate } from "@/lib/saves";
import { hourOf, spaceLabel, SPACES, toTime } from "@/lib/spaces";
import { SpaceApply } from "./SpaceApply";
import { SpaceDone } from "./SpaceDone";
import { DayStrip, SpaceHead } from "./SpaceHead";
import s from "./classroom.module.css";
import { useSchool } from "./useSchool";

/** 고른 칸. hours는 이어진 한 칸이나 두 칸의 시작 시(10, 11)다. */
type Pick = { roomId: string; hours: number[] };
export type SpaceSlot = { kind: SpaceKind; room: string; date: string; start: string; end: string };

/** 스터디룸과 S-Lounge의 빈 시간 표. 고르고, 신청하고, 완료 화면까지 이 안에서 바뀐다. */
export function SpaceFinder({ kind }: { kind: SpaceKind }) {
  const router = useRouter(), signedIn = useMaybeMe() !== null, asked = useSearchParams();
  const { path, label } = SPACES[kind];
  const [now, setNow] = useState(() => Date.now());
  // 로그인하고 돌아오면 고르던 칸이 주소에 있다
  const [chosen, setChosen] = useState(asked.get("date") ?? "");
  const [pick, setPick] = useState<Pick | null>(() => ({ roomId: asked.get("room") ?? "", hours: (asked.get("hours") ?? "").split(",").filter(Boolean).slice(0, 2).map(Number) }));
  const [applying, setApplying] = useState<{ room: SpaceRoom; slot: SpaceSlot; hours: 1 | 2 } | null>(null);
  const [done, setDone] = useState<{ reservation: SpaceReservation; companions: Companion[] } | null>(null);
  const days = useSchool(() => getSpaceDays(kind), `${kind} ${localDate(new Date(now))}`);
  // 자정을 넘긴 화면을 다시 보면 날짜를 새로 받는다
  useEffect(() => {
    const onVisible = () => { if (document.visibilityState === "visible") setNow(Date.now()); };
    document.addEventListener("visibilitychange", onVisible);
    return () => document.removeEventListener("visibilitychange", onVisible);
  }, []);
  const open = (days.data ?? []).filter((d) => d.state !== "CLOSED");
  // 처음에는 아직 닫지 않은 가장 가까운 날을 보인다
  const day = open.find((d) => d.date === chosen) ?? open.find((d) => !d.end || Date.parse(`${d.date}T${d.end}:00+09:00`) > now) ?? open[0];
  const date = day?.state === "OPEN" ? day.date : "";
  const rooms = useSchool(() => (date ? getSpaceRooms(kind, date) : Promise.resolve([])), `${kind} ${date}`);

  if (done) return <SpaceDone {...done} />;
  if (applying) return (
    <SpaceApply {...applying} onBack={() => { setApplying(null); rooms.reload(); }}
      onReserved={(reservation, companions) => { setDone({ reservation, companions }); scrollTo(0, 0); }} />
  );

  // 그사이 막힌 칸은 고른 것에서 뺀다
  const room = rooms.data?.find((r) => r.id === pick?.roomId);
  const hours = room && pick?.hours.length && pick.hours.every((h, i) => h === pick.hours[0] + i && room.free.includes(toTime(h))) ? pick.hours : [];
  const slot = room && hours.length ? { kind, room: room.name, date, start: toTime(hours[0]), end: toTime(hours[hours.length - 1] + 1) } : null;
  const press = (roomId: string, hour: number) => {
    const held = roomId === room?.id ? hours : [];
    if (held.includes(hour)) return setPick({ roomId, hours: held.filter((h) => h !== hour) });
    setPick({ roomId, hours: held.length === 1 && Math.abs(held[0] - hour) === 1 ? [held[0], hour].sort((x, y) => x - y) : [hour] });
  };
  const apply = () => {
    if (!room || !slot) return;
    if (signedIn) { setApplying({ room, slot, hours: hours.length as 1 | 2 }); scrollTo(0, 0); return; }
    setReturnPath(`${path}?${new URLSearchParams({ date, room: room.id, hours: hours.join() })}`);
    router.push("/login");
  };
  const readable = rooms.data?.filter((r) => !r.unread) ?? [], unread = rooms.data?.filter((r) => r.unread) ?? [];
  const failed = days.error ? days : rooms.error ? rooms : null;
  return (
    <div className={a.page}>
      <SpaceHead path={path} />
      {/* 일주일 내내 예약 없이 쓰거나 쉬면 고를 날이 없다 */}
      {days.loading ? <div className={s.days} inert>{THREE.map((i) => <Skeleton key={i} w="52px" h="64px" radius="16" style={{ flex: "none" }} />)}</div>
        : open.some((d) => d.state === "OPEN") ? <DayStrip days={days.data!.map((d) => ({ date: d.date, closed: d.state === "CLOSED" }))} value={day.date} onChange={(next) => { setChosen(next); setPick(null); }} /> : null}
      <section className={`${a.sec} ${s.times}`} aria-live="polite" aria-busy={days.loading || rooms.loading}>
        {failed ? (
          <><h2>빈 방을 불러오지 못했어요</h2><SectionFailed wide message={failed.error} onRetry={failed.reload} /></>
        ) : days.loading || rooms.loading ? (
          <div inert><h2><Skeleton w="9em" /></h2><p className={s.hint}><Skeleton w="80%" /></p>{THREE.map((i) => <p key={i} className={s.hint}><Skeleton h="44px" /></p>)}</div>
        ) : !day ? (
          <><h2>이번 주에는 쉬어요</h2><p className={a.none}>{label}{kind === "STUDY" ? "을" : "를"} 여는 날이 되면 여기에서 예약할 수 있어요.</p></>
        ) : day.state === "FREE_USE" ? (
          <>
            <h2>지금은 예약하지 않고 쓸 수 있어요</h2>
            <p className={a.none}>방학에는 {label}를 자유롭게 써요. 학술정보원 {SPACES[kind].floor}층으로 바로 가면 돼요.</p>
            <Link href={SPACES.STUDY.path} className={`${ui.btn} ${s.wide}`}>예약할 스터디룸 찾기</Link>
          </>
        ) : readable.every((r) => r.free.length === 0) ? (
          <><h2>다른 날짜를 골라 보세요</h2><p className={a.none}>이날은 빌릴 수 있는 {label}{kind === "STUDY" ? "이" : "가"} 없어요.</p><OpenHours day={day} /></>
        ) : (
          <>
            <h2>빈 칸을 눌러 시간을 골라요</h2>
            <OpenHours day={day} />
            <p className={s.lead}>이어진 칸을 하나 더 누르면 2시간을 쓸 수 있어요.</p>
            <TimeTable kind={kind} day={day} rooms={readable} roomId={room?.id} hours={hours} onPress={press} />
          </>
        )}
        {unread.length ? <p className={s.hint}>빈 시간을 불러오지 못한 방이 있어요. 잠시 뒤 다시 확인해 주세요: {unread.map((r) => spaceLabel({ kind, room: r.name })).join(", ")}</p> : null}
        {kind === "LOUNGE" && date && !failed ? <p className={s.hint}>SL7은 예약하지 않고 쓸 수 있어요.</p> : null}
      </section>
      {room && slot ? (
        <div className={s.pickBar}>
          <div aria-live="polite"><b>{spaceLabel(slot)}</b><small>{slotLabel(slot)} · {room.minPeople}~{room.maxPeople}명</small></div>
          <Button variant="main" onClick={apply}>{signedIn ? "이 시간으로 신청하기" : "로그인하고 신청하기"}</Button>
        </div>
      ) : null}
    </div>
  );
}

function OpenHours({ day }: { day: SpaceDay }) {
  return <p className={s.lead}>{day.vacation ? "방학에는 평일" : "이날은"} {hourOf(day.start!)}시부터 {hourOf(day.end!)}시까지 열어요.</p>;
}

function TimeTable({ kind, day, rooms, roomId, hours, onPress }: { kind: SpaceKind; day: SpaceDay; rooms: SpaceRoom[]; roomId: string | undefined; hours: number[]; onPress: (roomId: string, hour: number) => void }) {
  const from = hourOf(day.start!), rows = Array.from({ length: hourOf(day.end!) - from }, (_, i) => from + i);
  // 고르면 아래에 막대가 나온다. 이어서 누를 다음 칸이 막대에 가리지 않게 그만큼 올린다(여백은 .grid td의 scroll-margin)
  const table = useRef<HTMLTableElement>(null), last = hours.at(-1);
  useEffect(() => {
    if (last === undefined) return;
    const row = table.current?.tBodies[0].rows[Math.min(last - from + 1, rows.length - 1)];
    row?.cells[rooms.findIndex((r) => r.id === roomId) + 1]?.scrollIntoView({ block: "nearest", inline: "nearest" });
    // 고른 칸이 바뀔 때만 움직인다
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [roomId, last]);
  return (
    <>
      <div className={s.grid} tabIndex={0} role="region" aria-label="시간과 방 표">
        <table ref={table}>
          <thead><tr><th scope="col"><span className={s.blind}>시간</span></th>{rooms.map((r) => <th key={r.id} scope="col"><b>{kind === "STUDY" ? spaceLabel({ kind, room: r.name }) : r.name}</b>{r.minPeople}~{r.maxPeople}명</th>)}</tr></thead>
          <tbody>
            {rows.map((h) => (
              <tr key={h}>
                <th scope="row">{h}시</th>
                {rooms.map((r) => {
                  const on = r.id === roomId && hours.includes(h);
                  return <td key={r.id}>{r.free.includes(toTime(h)) ? <button type="button" aria-pressed={on} aria-label={`${spaceLabel({ kind, room: r.name })} ${h}시`} onClick={() => onPress(r.id, h)}>{on ? <Icon name="check" size={20} /> : null}</button> : <><span aria-hidden="true">–</span><span className={s.blind}>예약할 수 없어요</span></>}</td>;
                })}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <p className={s.key} aria-hidden="true"><span><i data-free="" />비어 있어요</span><span><i>–</i>예약할 수 없어요</span></p>
    </>
  );
}
