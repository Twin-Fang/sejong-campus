"use client";

import { GatherRow, RowsSkeleton } from "@/components/gather/GatherRow";
import g from "@/components/gather/gather.module.css";
import { SectionFailed } from "@/components/state/AppStates";
import { getGatherings } from "@/lib/api";
import { GATHER, MEETING, OTHERS } from "@/lib/gather";
import { useLoad } from "@/lib/useLoad";
import community from "../community.module.css";
import { Head } from "./Head";
import h from "./home.module.css";

const MAX = 3;
/** 가장 먼저 만날 글 하나와 새 글. 한쪽이 모자라면 다른 쪽으로 채운다 */
const load = () => Promise.all([getGatherings({ types: MEETING, soonFirst: true }, 0, MAX), getGatherings({ types: OTHERS }, 0, MAX)]).then(([soon, fresh]) => {
  const meeting = soon.content.slice(0, Math.max(1, MAX - fresh.content.length));
  return [...meeting, ...fresh.content.slice(0, MAX - meeting.length)];
});

/** 같이 할 사람을 찾는 글 몇 개 */
export function Gather() {
  const { value, error, retry } = useLoad(load);
  return (
    <section className={h.side}>
      <Head title="같이 하기" more="모두 보기" href={GATHER} desc={value && !value.length ? "밥, 택시, 팀플을 같이할 사람을 모아 보세요" : "같이 할 사람을 찾고 있어요"} />
      {error ? <SectionFailed className={community.none} message={`글을 불러오지 못했어요. ${error}`} onRetry={retry} /> : !value ? <RowsSkeleton /> : value.length ? <ul className={g.rows}>{value.map((it) => <li key={it.id}><GatherRow item={it} /></li>)}</ul> : null}
    </section>
  );
}
