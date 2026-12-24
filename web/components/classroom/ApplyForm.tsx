"use client";

import Link from "next/link";
import { useEffect, useState, type FormEvent } from "react";
import a from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { ApiError, getReservations, reserveClassroom, SCHOOL_LOGIN_REQUIRED, type Classroom, type ClassroomSlot, type Reservation } from "@/lib/api";
import { roomLabel, slotLabel } from "@/lib/classrooms";
import { SchoolConnect } from "./SchoolConnect";
import s from "./classroom.module.css";

type Contact = { organization: string; professor: string; phone: string };
const EMPTY: Contact = { organization: "", professor: "", phone: "" };
const PHONE = /^01\d-\d{3,4}-\d{4}$/;

/** 01012345678을 010-1234-5678로 */
const dashed = (value: string) => value.replace(/\D/g, "").replace(/^(\d{3})(\d{3,4})(\d{4})$/, "$1-$2-$3");

/** 고른 강의실을 신청한다. 단체, 지도교수, 전화번호는 가장 최근 예약에서 가져와 채운다. classNote는 이 시간의 내 수업이다. */
export function ApplyForm({ room, slot, classNote, onBack, onReserved }: { room: Classroom; slot: ClassroomSlot; classNote: string | null; onBack: () => void; onReserved: (r: Reservation) => void }) {
  const [purpose, setPurpose] = useState(""), [read, setRead] = useState(false);
  const [contact, setContact] = useState<Contact>(EMPTY), [editing, setEditing] = useState<boolean | null>(null); // null은 지난 예약을 읽는 중
  const [error, setError] = useState<{ reason: string; message: string } | null>(null), [busy, setBusy] = useState(false);
  useEffect(() => {
    let stale = false;
    getReservations().then((rows) => rows.reduce<Reservation | null>((last, r) => (!last || r.number > last.number ? r : last), null), () => null).then((last) => {
      if (stale) return;
      if (last) setContact({ organization: last.organization, professor: last.professor, phone: last.phone });
      setEditing(!last || !last.organization || !last.professor || !PHONE.test(last.phone));
    });
    return () => { stale = true; };
  }, []);
  const set = (key: keyof Contact) => (e: { target: { value: string } }) => setContact({ ...contact, [key]: e.target.value });
  const ready = purpose.trim() !== "" && read && editing !== null;

  async function submit(e: FormEvent) {
    e.preventDefault();
    if (busy || !ready) return;
    const phone = dashed(contact.phone);
    if (!contact.organization.trim() || !contact.professor.trim()) return setError({ reason: "", message: "소속 단체와 지도교수를 적어 주세요." });
    if (!PHONE.test(phone)) return setError({ reason: "", message: "전화번호를 010-0000-0000처럼 적어 주세요." });
    setBusy(true);
    setError(null);
    try {
      onReserved(await reserveClassroom(room.id, slot, { ...contact, purpose, phone }));
    } catch (err) {
      setError(err instanceof ApiError ? { reason: err.reason, message: err.message } : { reason: "", message: "잠시 뒤 다시 시도해 주세요." });
      setBusy(false);
    }
  }

  if (error?.reason === SCHOOL_LOGIN_REQUIRED) return <SchoolConnect onConnected={() => setError(null)} />;
  // 신청이 됐는지 모를 때와 이미 찬 시간에는 같은 신청을 다시 보내지 않게 한다
  const unconfirmed = error !== null && ["RESERVATION_UNCONFIRMED", "NO_SERVER"].includes(error.reason);
  return (
    <form className={a.page} noValidate onSubmit={submit}>
      <button type="button" className={s.back} onClick={onBack}><Icon name="arrow" />뒤로</button>
      <h1>어떤 일로 써요?</h1>
      <p className={a.sub}>{roomLabel(room)} · {slotLabel(slot)} · {slot.people}명</p>
      {classNote ? <p className={s.classNote}>{classNote}</p> : null}
      <div className={s.form}>
        <TextField label="사용 목적" name="purpose" maxLength={100} placeholder="예: 캡스톤 팀 회의" value={purpose} onChange={(e) => setPurpose(e.target.value)} />
        {editing ? <>
          <TextField label="소속 단체" name="organization" maxLength={50} placeholder="예: 컴퓨터공학과 학생회" value={contact.organization} onChange={set("organization")} />
          <TextField label="지도교수" name="professor" maxLength={50} value={contact.professor} onChange={set("professor")} />
          <TextField label="전화번호" name="phone" type="tel" autoComplete="tel" placeholder="010-0000-0000" value={contact.phone} onChange={set("phone")} />
        </> : editing === false ? (
          <div>
            <h2 className={s.title}>지난번에 쓴 내용을 넣었어요</h2>
            <dl className={s.info}>
              <div><dt>소속 단체</dt><dd>{contact.organization}</dd></div>
              <div><dt>지도교수</dt><dd>{contact.professor}</dd></div>
              <div><dt>전화번호</dt><dd>{contact.phone}</dd></div>
            </dl>
            <Button variant="link" onClick={() => setEditing(true)}>내용 바꾸기</Button>
          </div>
        ) : null}
      </div>
      <section className={a.sec}>
        <h2>쓰기 전에 알아 두세요</h2>
        <ul className={s.notes}>
          <li>학교 수업이나 중요한 행사와 겹치면 예약이 취소될 수 있어요.</li>
          <li>방학에는 냉난방을 쓰기 어려울 수 있어요.</li>
          <li>강의실을 쓰기 전까지 수업과에 들러 사용허가서를 작성해야 해요.</li>
          <li>신청한 뒤에는 이 화면에서 취소할 수 없어요. 취소하려면 수업과에 알려 주세요.</li>
        </ul>
        <label className={s.check}><input type="checkbox" checked={read} onChange={(e) => setRead(e.target.checked)} />유의사항을 읽었어요</label>
        <p className={s.error} role="alert">{error?.message}</p>
        {unconfirmed ? <Link href="/classrooms/reservations" className={`${ui.btn} ${ui.main} ${s.link}`}>내 예약 확인하기</Link>
          : error?.reason === "CLASSROOM_TAKEN" ? <Button variant="main" onClick={onBack}>다른 강의실 고르기</Button>
          : <Button type="submit" variant="main" disabled={!ready || busy}>{busy ? "신청하고 있어요" : "예약 신청하기"}</Button>}
      </section>
    </form>
  );
}
