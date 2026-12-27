"use client";

import Link from "next/link";
import { useState } from "react";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import s from "@/components/meet/meet.module.css";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getMeets, type MeetSummary } from "@/lib/api";
import { MEETS, rowOf } from "@/lib/meet";
import { useLoad } from "@/lib/useLoad";

const CREATE = `${MEETS}/new`;

function Rows({ meets, mine }: { meets: MeetSummary[]; mine: boolean }) {
  if (!meets.length) return <p className={s.note}>{mine ? "약속을 만들면 여기에 보여요." : "초대받은 약속이 여기에 보여요."}</p>;
  return (
    <ul className={s.rows}>
      {meets.map((it) => {
        const { state, about, todo } = rowOf(it, mine);
        return <li key={it.id}><Link href={`${MEETS}/${it.id}`}><span><em data-todo={todo || undefined}>{state}</em><strong>{it.name}</strong><small>{about}</small></span><Icon name="next" size={20} /></Link></li>;
      })}
    </ul>
  );
}

/** 약속 목록. 넓은 화면은 만든 방과 참여한 방을 나란히, 휴대폰은 하나씩 보인다 */
export default function MeetsPage() {
  const { value, error } = useLoad(getMeets), [picked, setPicked] = useState<boolean | null>(null);
  if (error) return <LoadFailed title="약속을 불러오지 못했어요" desc={error} />;
  if (value && !value.created.length && !value.joined.length) {
    return (
      <div className={s.empty}>
        <Icon name="calendar" size={48} />
        <h1>언제 만날지 여기에서 정해요</h1>
        <p>되는 시간을 각자 칠하면 모두 만날 수 있는 때를 찾아 드려요.</p>
        <Link href={CREATE} className={`${ui.btn} ${ui.danger}`}>약속 만들기</Link>
      </div>
    );
  }
  const mine = picked ?? !!value?.created.length, parts = [{ mine: true, title: "만든 방", meets: value?.created }, { mine: false, title: "참여한 방", meets: value?.joined }];
  return (
    <div className={s.page}>
      <div className={s.head}><h1>약속</h1><Link href={CREATE} className={`${ui.btn} ${ui.danger} ${s.create}`}><Icon name="plus" size={20} />약속 만들기</Link></div>
      <div className={`${c.tabs} ${s.phone}`} role="group" aria-label="볼 약속">{parts.map((it) => <button key={it.title} type="button" aria-pressed={it.mine === mine} onClick={() => setPicked(it.mine)}>{it.title}{it.meets ? ` ${it.meets.length}` : ""}</button>)}</div>
      <div className={s.lists}>
        {parts.map((it) => (
          <section key={it.title} data-off={it.mine === mine ? undefined : ""}>
            <h2 className={s.wide}>{it.title}{it.meets ? ` ${it.meets.length}` : ""}</h2>
            {it.meets ? <Rows meets={it.meets} mine={it.mine} /> : <Waiting><ul className={s.rows}>{THREE.map((i) => <li key={i}><a><span><em><Skeleton w="40%" /></em><strong><Skeleton w="60%" /></strong><small><Skeleton w="50%" /></small></span></a></li>)}</ul></Waiting>}
          </section>
        ))}
      </div>
    </div>
  );
}
