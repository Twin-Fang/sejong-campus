import type { AvatarCode, MarketItem, MarketParticipant } from "@/lib/api";
import { didAgo } from "@/lib/community";
import { nameOf } from "@/lib/market";
import { Bar, Face } from "./Items";
import s from "./trade.module.css";

/** "24학번 숲환경학과 한**"에서 학과를 뺀 이름. 자리 아래의 좁은 칸에 쓴다 */
const shortName = (name: string) => name.split(" ").filter((_, i, words) => i === 0 || i === words.length - 1).join(" ");

/** 같이 먹는 자리. 서버가 다른 학생의 이름은 글쓴이에게만 알려 줘서 나머지 자리는 이름 없이 채운다 */
export function Seats({ item, participants, authorAvatar }: { item: MarketItem; participants: MarketParticipant[]; authorAvatar?: AvatarCode }) {
  const capacity = item.capacity!;
  if (capacity > 8) return <div className={s.wideBar}><Bar item={item} /></div>;
  return (
    <ul className={s.table}>
      {Array.from({ length: capacity }, (_, i) => {
        if (i >= item.participantCount) return <li key={i}><u aria-hidden="true" /><small>빈자리</small></li>;
        const one = participants[i - 1];
        return i === 0 ? <li key={i}><Face code={authorAvatar} size={64} />{shortName(item.author)}<small>글쓴이</small></li>
          : <li key={i}><Face code={one?.avatar} size={64} />{one ? shortName(one.name) : <small>참여한 학생</small>}</li>;
      })}
    </ul>
  );
}

/** 공동구매에 모인 학생. 글쓴이만 본다 */
export function Joined({ participants }: { participants: MarketParticipant[] }) {
  return (
    <section className={s.block}>
      <h2>참여한 학생</h2>
      <ul className={s.people}>{participants.map((it) => <li key={it.id}><Face code={it.avatar} size={48} /><span><strong>{it.name}</strong><small>{didAgo(it.joinedAt, "참여했어요")}</small></span></li>)}</ul>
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
            <Face code={it.avatar} size={48} />
            <span><strong>{it.name}</strong><small>{didAgo(it.joinedAt, "지원했어요")}</small></span>
            <input type="radio" name="applicant" checked={it.id === picked} disabled={locked} onChange={() => onPick(it.id)} />
          </label>
        ))}
      </div>
    </section>
  );
}
