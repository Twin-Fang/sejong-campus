import Link from "next/link";
import ui from "@/components/ui.module.css";
import s from "./classroom.module.css";

/** 예약한 뒤 수업과에서 할 일. */
export function VisitGuide({ number }: { number: string }) {
  return (
    <>
      <h2>강의실을 쓰기 전까지 수업과에 들러 주세요</h2>
      <ol className={s.visit}>
        <li><div>사용허가서를 준비해요<small>내용을 미리 채워 뒀어요. 출력하거나 보고 옮겨 적으면 돼요.</small></div></li>
        <li><div>학생회관 2층 수업과로 가요<small>출력한 허가서를 받지 않으면 수업과에 있는 종이에 옮겨 적어 주세요.</small></div></li>
        <li><div>사용하는 날 사용허가서를 꼭 가져가요</div></li>
      </ol>
      <Link href={`/classrooms/reservations/${number}`} className={`${ui.btn} ${s.wide}`}>사용허가서 보기</Link>
    </>
  );
}
