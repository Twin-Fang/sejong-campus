"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Face } from "@/components/Face";
import { shortName, Team } from "@/components/gather/People";
import s from "@/components/gather/gather.module.css";
import t from "@/components/market/trade.module.css";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getGathering, selectApplicants, type GatherApplicant } from "@/lib/api";
import { attempt, didAgo } from "@/lib/community";
import { GATHER, kindOf, seatsOf, timeOf } from "@/lib/gather";
import { nameOf, seatsLabel } from "@/lib/market";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

/** 글쓴이가 함께할 학생 고르기. 역할마다 남은 자리만큼 고르고, 나눠서 골라도 된다 */
export default function PickPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), router = useRouter(), home = `${GATHER}/${id}`;
  const { value: detail, error, failure, retry } = useLoad(useCallback(() => getGathering(id), [id]));
  const [picked, setPicked] = useState<string[]>([]), [busy, setBusy] = useState(false);
  if (failure instanceof ApiError && (failure.status === 404 || failure.status === 400) || detail && !detail.item.mine) return <Missing title="글을 찾지 못했어요" />;
  if (error) return <LoadFailed title="지원한 학생을 불러오지 못했어요" desc={error} />;
  if (!detail) return null;
  const { item, applicants, members } = detail, chosen = applicants.filter((it) => picked.includes(it.id));
  const groups = item.roles.length ? item.roles.map((role) => ({ id: role.id, name: role.name, left: role.capacity - role.count, people: applicants.filter((it) => it.roleId === role.id) })).filter((it) => it.people.length)
    : [{ id: "", name: "지원한 학생", left: seatsOf(item), people: applicants }];
  /** 자리가 하나뿐이면 다른 학생을 고를 때 바꾼다 */
  function toggle(person: GatherApplicant, left: number, people: GatherApplicant[]) {
    if (picked.includes(person.id)) return setPicked(picked.filter((it) => it !== person.id));
    const others = left === 1 ? picked.filter((it) => !people.some((other) => other.id === it)) : picked;
    setPicked([...others, person.id]);
  }
  async function send() {
    setBusy(true);
    if (await attempt(() => selectApplicants(id, picked))) {
      toast(`${chosen.length}명과 함께해요`);
      return router.replace(home);
    }
    // 그사이 지원을 취소한 학생이 있을 수 있어 다시 받는다
    setPicked([]);
    setBusy(false);
    retry();
  }
  const names = chosen.slice(0, 2).map((it) => `${nameOf(it.name)} 님`).join(", ") + (chosen.length > 2 ? ` 외 ${chosen.length - 2}명` : "");
  return (
    <div className={`${t.detail} ${s.detail}`}>
      <BackLink className={`${c.back} hit`} label={item.title} home={home} />
      <h1>누구와 함께할까요?</h1>
      <p className={s.sub}>{applicants.length ? `${applicants.length}명이 해보겠다고 했어요. ${timeOf(item)}${kindOf(item.type).meeting ? "에 만나요" : " 모아요"}.` : "지원한 학생이 생기면 알려 드려요."}</p>
      <article>
        <div className={s.main}>
          {groups.map(({ id: groupId, name, left, people }) => {
            const count = people.filter((it) => picked.includes(it.id)).length;
            return (
              <section key={groupId} className={s.group} aria-label={name}>
                <h2>{name}<small>{seatsLabel(left)}</small></h2>
                <ul className={s.people}>
                  {people.map((it) => (
                    <li key={it.id}>
                      <label>
                        <Face code={it.avatar} photo={it.photoUrl} size={48} />
                        <span><strong>{shortName(it.name)}</strong><small>{it.name.split(" ").slice(1, -1).join(" ")} · {didAgo(it.appliedAt, "지원했어요")}</small><span>{it.message}</span></span>
                        <input type="checkbox" checked={picked.includes(it.id)} disabled={busy || !picked.includes(it.id) && (left <= 0 || left > 1 && count >= left)} onChange={() => toggle(it, left, people)} />
                      </label>
                      {it.profileId ? <Link href={`/members/${it.profileId}`}>프로필 보기</Link> : null}
                    </li>
                  ))}
                </ul>
              </section>
            );
          })}
        </div>
        <aside className={s.aside}>
          <section>
            <h2>우리 팀</h2>
            <Team detail={{ ...detail, members: [...members, ...chosen.map((it) => ({ id: it.id, name: it.name, avatar: it.avatar, photoUrl: it.photoUrl, role: item.roles.find((role) => role.id === it.roleId)?.name ?? null, me: false }))] }} empty={false} />
          </section>
          <div className={t.dock}><p>고르면 단체 채팅방에 들어와요.</p><div><Button variant="main" disabled={busy || !chosen.length} onClick={() => void send()}>{chosen.length ? `${names}과 함께하기` : "함께할 학생을 골라 주세요"}</Button></div></div>
        </aside>
      </article>
    </div>
  );
}
