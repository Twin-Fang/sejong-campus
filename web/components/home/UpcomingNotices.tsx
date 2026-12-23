import { recordView, type UpcomingNotice } from "@/lib/api";
import h from "@/app/(app)/home.module.css";
import s from "./upcoming.module.css";

const monthDay = (iso: string) => `${Number(iso.slice(5, 7))}월 ${Number(iso.slice(8, 10))}일`;

/** 곧 올라올 공지: 해마다 비슷한 때에 올라온 공지. 이번 날짜는 모르므로 지난 게시일만 적고, 누르면 지난 원문이 열린다. */
export function UpcomingNotices({ rows }: { rows: UpcomingNotice[] }) {
  return (
    <section className={h.sec} id="upcoming">
      <h2>곧 올라올 공지</h2>
      <p className={s.lead}>해마다 비슷한 때에 올라온 학사 공지예요. 이번 날짜는 바뀔 수 있어요.</p>
      <ul className={s.list}>
        {rows.map(({ id, name, url, postedDates: [latest, ...earlier] }) => (
          <li key={id}>
            <a href={url} target="_blank" rel="noopener noreferrer" onClick={() => recordView(id)}>
              <strong>{name}</strong>
              <b>지난번에는 {monthDay(latest)}에 올라왔어요</b>
              <small>그 전에는 {earlier.map((d) => `${d.slice(0, 4)}년 ${monthDay(d)}`).join(", ")}</small>
              <span>지난 원문 보기</span>
            </a>
          </li>
        ))}
      </ul>
    </section>
  );
}
