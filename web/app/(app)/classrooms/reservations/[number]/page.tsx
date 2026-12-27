"use client";

import { BackLink } from "@/components/BackLink";
import s from "@/components/classroom/classroom.module.css";
import { OneReservation } from "@/components/classroom/OneReservation";
import { permitTime, roomLabel } from "@/lib/classrooms";
import a from "../../../account.module.css";

/** 종이 사용허가서와 같은 칸에 내 예약을 채운 표. */
export default function PermitPage() {
  return (
    <OneReservation>
      {(r) => (
        <div className={a.page}>
          <BackLink className={s.back} />
          <h1>이대로 옮겨 적으면 돼요</h1>
          <p className={a.sub}>수업과에 있는 사용허가서와 칸 순서가 같아요.</p>
          <table className={s.permit}>
            <caption>사용허가서</caption>
            <tbody>
              <tr><th scope="row">구분</th><td>학생</td><th scope="row">소속</th><td>{r.department}</td></tr>
              <tr><th scope="row">성명</th><td>{r.name}</td><th scope="row">학번</th><td>{r.studentId}</td></tr>
              <tr><th scope="row">연락처</th><td>{r.phone}</td><th scope="row">소속단체명</th><td>{r.organization}</td></tr>
              <tr><th scope="row">내용</th><td colSpan={3}>{r.purpose}</td></tr>
              <tr><th scope="row">신청번호</th><td>{r.number}</td><th scope="row">참가인원</th><td>{r.people}명</td></tr>
              <tr><th scope="row">신청장소</th><td colSpan={3}>{roomLabel(r)}</td></tr>
              <tr><th scope="row">사용기간</th><td colSpan={3}>{permitTime(r.date, r.start)}<br />~ {permitTime(r.date, r.end)}</td></tr>
              <tr><th scope="row">요청사항</th><td colSpan={3} className={s.blank}>비워 둬도 돼요</td></tr>
              <tr><th scope="row">메모</th><td colSpan={3} className={s.blank}>비워 둬도 돼요</td></tr>
              <tr><th scope="row">날짜</th><td colSpan={3}>작성하는 날</td></tr>
            </tbody>
          </table>
          <p className={a.sub}>학생회관 2층 수업과 · 강의실을 쓰기 전까지</p>
          <p className={s.status}>사용하는 날에는 작성한 사용허가서를 꼭 가져가 주세요.</p>
        </div>
      )}
    </OneReservation>
  );
}
