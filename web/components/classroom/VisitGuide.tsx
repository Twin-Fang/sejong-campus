import Link from "next/link";
import ui from "@/components/ui.module.css";
import s from "./classroom.module.css";

/** 예약한 뒤 수업과에서 할 일. */
export function VisitGuide({ number }: { number: string }) {
  return (
    <>
      <h2>강의실을 쓰기 전까지 수업과에 들러 주세요</h2>
      <ol className={s.visit}>
        <li><div>학생회관 2층 수업과로 가요</div></li>
        <li><div>사용허가서를 작성해요<small>적을 내용을 미리 채워 뒀어요. 보고 옮겨 적으면 돼요.</small></div></li>
        <li><div>사용하는 날 작성한 사용허가서를 꼭 가져가요</div></li>
      </ol>
      <Link href={`/classrooms/reservations/${number}`} className={`${ui.btn} ${s.wide}`}>사용허가서에 적을 내용 보기</Link>
    </>
  );
}
