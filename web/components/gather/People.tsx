import { Face } from "@/components/Face";
import t from "@/components/market/trade.module.css";
import type { GatherDetail, GatherMember, GatherRemoved, GatherRole } from "@/lib/api";
import { didAgo } from "@/lib/community";
import s from "./gather.module.css";

const MAX_SEATS = 12;
/** "24학번 숲환경학과 한**"에서 학과를 뺀 이름. 자리 아래의 좁은 칸에 쓴다 */
export const shortName = (name: string) => name.split(" ").filter((_, i, words) => i === 0 || i === words.length - 1).join(" ");

/** 함께하는 학생. 비었으면 남은 자리도 그린다. onRemove가 있으면 학생마다 내보내기를 둔다 */
export function Team({ detail: { item, authorAvatar, authorPhotoUrl, members }, empty, busy, onRemove }: { detail: GatherDetail; empty: boolean; busy?: boolean; onRemove?: (member: GatherMember) => void }) {
  const left = empty && item.capacity <= MAX_SEATS ? Math.max(item.capacity - item.participantCount, 0) : 0;
  return (
    <ul className={`${t.table} ${s.team}`}>
      <li><Face code={authorAvatar} photo={authorPhotoUrl} size={64} />{item.mine ? "나" : shortName(item.author)}<small>글쓴이</small></li>
      {members.map((it) => <li key={it.id}><Face code={it.avatar} photo={it.photoUrl} size={64} />{it.me ? "나" : shortName(it.name)}{it.role ? <small>{it.role}</small> : null}{onRemove ? <button type="button" disabled={busy} aria-label={`${shortName(it.name)} 님 내보내기`} onClick={() => onRemove(it)}>내보내기</button> : null}</li>)}
      {Array.from({ length: left }, (_, i) => <li key={i}><u aria-hidden="true" /><small>빈자리</small></li>)}
    </ul>
  );
}

/** 글쓴이가 내보낸 학생. 글쓴이에게만 보인다 */
export function Removed({ members, busy, onRestore }: { members: GatherRemoved[]; busy: boolean; onRestore: (member: GatherRemoved) => void }) {
  return (
    <ul className={s.removed}>
      {members.map((it) => <li key={it.id}><Face code={it.avatar} photo={it.photoUrl} size={40} /><span>{shortName(it.name)}<small>{didAgo(it.removedAt, "내보냈어요")}</small></span><button type="button" disabled={busy} aria-label={`${shortName(it.name)} 님 내보내기 풀기`} onClick={() => onRestore(it)}>내보내기 풀기</button></li>)}
    </ul>
  );
}

/** 역할마다 모인 수 */
export function Roles({ roles }: { roles: GatherRole[] }) {
  return (
    <ul className={s.roles}>
      {roles.map(({ id, name, capacity, count }) => (
        <li key={id}>
          <p><b>{name}</b><span>{count >= capacity ? "모두 모였어요" : count ? `${capacity}명 중 ${count}명` : `${capacity}명을 찾아요`}</span></p>
          <span className={t.bar} aria-hidden="true">{Array.from({ length: Math.min(capacity, 20) }, (_, i) => <i key={i} data-on={i < count ? "" : undefined} />)}</span>
        </li>
      ))}
    </ul>
  );
}
