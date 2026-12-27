"use client";

import Link from "next/link";
import { useState, type FormEvent } from "react";
import a from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Icon } from "@/components/Icon";
import { LeaveGuard, leaveWith } from "@/components/LeaveGuard";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { ApiError, reserveSpace, SCHOOL_LOGIN_REQUIRED, type Companion, type SpaceReservation, type SpaceRoom } from "@/lib/api";
import { slotLabel } from "@/lib/classrooms";
import { useMe } from "@/lib/me";
import { checkCompanions, forgetCompanion, getCompanions, keepCompanions, spaceLabel } from "@/lib/spaces";
import { toastError } from "@/lib/toast";
import { SchoolConnect } from "./SchoolConnect";
import type { SpaceSlot } from "./SpaceFinder";
import s from "./classroom.module.css";

type Row = Companion & { key: number };
const EMPTY: Companion = { studentId: "", name: "" };

/** 고른 방을 함께 쓸 사람을 적고 신청한다. */
export function SpaceApply({ room, slot, hours, onBack, onReserved }: { room: SpaceRoom; slot: SpaceSlot; hours: 1 | 2; onBack: () => void; onReserved: (r: SpaceReservation, companions: Companion[]) => void }) {
  const me = useMe();
  const [rows, setRows] = useState<Row[]>(() => Array.from({ length: room.minPeople - 1 }, (_, key) => ({ ...EMPTY, key })));
  const [known, setKnown] = useState(() => getCompanions(me.id));
  const [read, setRead] = useState(false), [busy, setBusy] = useState(false);
  const [reason, setReason] = useState(""); // 신청하지 못한 까닭. 버튼을 바꾸는 데 쓴다
  const { people, problem } = checkCompanions(rows, room.minPeople);
  const ready = !problem && read, full = rows.length + 1 >= room.maxPeople;
  const add = (one: Companion) => setRows([...rows, { ...one, key: Math.max(-1, ...rows.map((r) => r.key)) + 1 }]);
  const change = (key: number, patch: Partial<Companion>) => setRows(rows.map((r) => (r.key === key ? { ...r, ...patch } : r)));
  const left = known.filter((k) => !rows.some((r) => r.studentId === k.studentId));
  const blank = rows.find((r) => !r.studentId && !r.name);

  async function submit(e: FormEvent) {
    e.preventDefault();
    if (busy || !ready) return;
    setBusy(true);
    setReason("");
    try {
      const made = await reserveSpace({ kind: slot.kind, roomId: room.id, date: slot.date, start: slot.start, hours, companions: people });
      keepCompanions(me.id, people);
      onReserved(made, people);
    } catch (err) {
      const why = err instanceof ApiError ? err.reason : "";
      if (why !== SCHOOL_LOGIN_REQUIRED) toastError(err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.");
      setReason(why);
      setBusy(false);
    }
  }

  // 신청이 됐는지 모를 때와 이미 찬 시간에는 같은 신청을 다시 보내지 않게 한다
  const unconfirmed = ["RESERVATION_UNCONFIRMED", "NO_SERVER"].includes(reason);
  const back = (
    <>
      {unconfirmed ? null : <LeaveGuard now={rows.filter((r) => r.studentId || r.name)} from={[]} />}
      <button type="button" className={s.back} onClick={() => leaveWith(onBack)}><Icon name="arrow" />뒤로</button>
    </>
  );
  if (reason === SCHOOL_LOGIN_REQUIRED) return <SchoolConnect head={back} onConnected={() => setReason("")} />;
  return (
    <form className={a.page} noValidate onSubmit={submit}>
      {back}
      <h1>누구와 함께 써요?</h1>
      <p className={a.sub}>{spaceLabel(slot)} · {slotLabel(slot)}</p>
      <div className={s.form}>
        <div>
          <h2 className={s.title}>나를 포함해 {room.minPeople}명부터 {room.maxPeople}명까지 쓸 수 있어요</h2>
          <p className={s.lead}>등록하지 않은 사람은 들어갈 수 없어요. 학번과 이름은 예약할 때 학교에 보내고, 이 기기에만 저장해요.</p>
          {left.length ? (
            <ul className={s.known} aria-label="전에 함께 쓴 사람">
              {left.map((k) => (
                <li key={k.studentId}>
                  <Chip aria-label={`${k.name} 넣기`} disabled={!blank && full} onClick={() => (blank ? change(blank.key, k) : add(k))}>{k.name}</Chip>
                  <button type="button" className={s.drop} aria-label={`저장한 ${k.name} 지우기`} onClick={() => setKnown(forgetCompanion(me.id, k.studentId))}><Icon name="no" size={20} /></button>
                </li>
              ))}
            </ul>
          ) : null}
        </div>
        <p className={s.lead}><b>{me.name}(나)</b> 님은 이미 들어 있어요. 함께 쓸 사람만 넣어 주세요.</p>
        {rows.map((r, i) => (
          <div key={r.key} className={s.pair} role="group" aria-label={`함께 쓸 사람 ${i + 1}`}>
            <TextField label="학번" inputMode="numeric" autoComplete="off" maxLength={8} placeholder="8자리" value={r.studentId} onChange={(e) => change(r.key, { studentId: e.target.value.replace(/\D/g, "") })} />
            <TextField label="이름" autoComplete="off" maxLength={30} value={r.name} onChange={(e) => change(r.key, { name: e.target.value })} />
            <button type="button" className={s.drop} aria-label={`${r.name || `${i + 1}번째 사람`} 빼기`} onClick={() => setRows(rows.filter((x) => x.key !== r.key))}><Icon name="no" size={20} /></button>
          </div>
        ))}
        {full ? <p className={s.lead}>{room.maxPeople}명까지 모두 넣었어요.</p> : <Button onClick={() => add(EMPTY)}>한 명 더 넣기</Button>}
      </div>
      <section className={a.sec}>
        <h2>쓰기 전에 알아 두세요</h2>
        <ul className={s.notes}>
          <li>함께 쓰는 모두가 예약 시작 20분 뒤까지 학술정보원 게이트를 지나야 해요. 그날 한 번이라도 출입했으면 돼요.</li>
          <li>지키지 않으면 내역에 예약부도로 남아요.</li>
          <li>음식을 가져오거나 먹을 수 없어요.</li>
          {slot.kind === "STUDY" ? <li>수업이나 강의에는 쓸 수 없어요.</li> : null}
        </ul>
        <label className={s.check}><input type="checkbox" checked={read} onChange={(e) => setRead(e.target.checked)} />유의사항을 읽었어요</label>
        {unconfirmed ? <Link href="/classrooms/reservations" className={`${ui.btn} ${ui.main} ${s.link}`}>내 예약 확인하기</Link>
          : reason === "SPACE_TAKEN" ? <Button variant="main" onClick={onBack}>다른 시간 고르기</Button>
          : <>
            <p className={s.need} aria-live="polite">{problem || (read ? "" : "유의사항을 읽고 표시하면 신청할 수 있어요.")}</p>
            <Button type="submit" variant="main" disabled={!ready || busy}>{busy ? "신청하고 있어요" : "예약 신청하기"}</Button>
          </>}
      </section>
    </form>
  );
}
