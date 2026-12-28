import { Button } from "@/components/Button";
import { Face } from "@/components/Face";
import type { ClubName } from "@/lib/api";
import { seoulToday } from "@/lib/club";
import s from "./clubs.module.css";

/** 접어 둔 이름 목록. 아무도 없으면 그리지 않는다. about은 이름 아래에 적는다(다른 동아리) */
export function People({ title, people }: { title: string; people: (ClubName & { about?: string })[] }) {
  return people.length ? (
    <details className={s.past}>
      <summary>{title} {people.length}명</summary>
      <ul className={s.people}>{people.map((it, i) => <li key={i}><Face code={it.avatar} photo={it.photoUrl} size={32} /><span>{it.name}{it.about ? <small>{it.about}</small> : null}</span></li>)}</ul>
    </details>
  ) : null;
}

/** 읽지 않았거나 답하지 않은 사람에게 하루 한 번 다시 알리는 버튼. 기다리는 사람이 없으면 그리지 않는다 */
export function Remind({ waiting, remindedOn, busy, onRemind }: { waiting: number; remindedOn: string | null; busy: boolean; onRemind: () => void }) {
  const done = remindedOn === seoulToday();
  return waiting ? <Button disabled={busy || done} onClick={onRemind}>{done ? "오늘 다시 알렸어요" : `${waiting}명에게 다시 알리기`}</Button> : null;
}
