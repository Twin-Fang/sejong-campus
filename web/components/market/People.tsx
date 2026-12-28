import type { MarketParticipant } from "@/lib/api";
import { didAgo } from "@/lib/community";
import { nameOf } from "@/lib/market";
import { Face } from "@/components/Face";
import s from "./trade.module.css";

/** 공동구매에 모인 학생. 글쓴이만 본다 */
export function Joined({ participants }: { participants: MarketParticipant[] }) {
  return (
    <section className={s.block}>
      <h2>참여한 학생</h2>
      <ul className={s.people}>{participants.map((it) => <li key={it.id}><Face code={it.avatar} photo={it.photoUrl} size={48} /><span><strong>{it.name}</strong><small>{didAgo(it.joinedAt, "참여했어요")}</small></span></li>)}</ul>
    </section>
  );
}

/** 심부름에 지원한 학생 가운데 한 명을 고른다. 글쓴이만 본다 */
export function Applicants({ participants, picked, onPick, locked }: { participants: MarketParticipant[]; picked?: string; onPick: (id: string) => void; locked: boolean }) {
  const chosen = participants.find((it) => it.selected);
  return (
    <section className={s.block}>
      <h2 id="applicants">{chosen ? `${nameOf(chosen.name)} 님에게 맡겼어요` : "누구에게 맡길까요?"}</h2>
      <p>{participants.length ? `${participants.length}명이 해보겠다고 했어요.` : "해보겠다는 학생이 있으면 여기에 보여요."}</p>
      <div className={s.people} role="radiogroup" aria-labelledby="applicants">
        {participants.map((it) => (
          <label key={it.id}>
            <Face code={it.avatar} photo={it.photoUrl} size={48} />
            <span><strong>{it.name}</strong><small>{didAgo(it.joinedAt, "지원했어요")}</small></span>
            <input type="radio" name="applicant" checked={it.id === picked} disabled={locked} onChange={() => onPick(it.id)} />
          </label>
        ))}
      </div>
    </section>
  );
}
