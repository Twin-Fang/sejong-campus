"use client";

import { useCallback, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { Face } from "@/components/Face";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { checkInEntry, getEventPeople, type EntryState, type EventCheckIn, type EventPerson } from "@/lib/api";
import { attempt } from "@/lib/community";
import { useLoad } from "@/lib/useLoad";
import { whenLabel } from "@/lib/when";
import s from "./event.module.css";

const TYPING_MS = 300;
const STATE: Record<EntryState, string> = { APPLIED: "신청했어요", WAITING: "다음 순번", WON: "아직 안 옴", RECEIVED: "받았어요", CANCELED: "취소했어요", MISSED: "늦어서 넘겼어요", EXCLUDED: "제외했어요" };
const about = ({ department, admissionYear }: EventPerson) => [department, admissionYear && `${admissionYear}학번`].filter(Boolean).join(" · ");

/** 찾은 사람들. 당첨됐고 아직 받지 않은 사람만 확인할 수 있다 */
function Rows({ eventId, query, closed, onDone }: { eventId: string; query: string; closed: boolean; onDone: (done: EventCheckIn) => void }) {
  const { value, error, retry } = useLoad(useCallback(() => getEventPeople(eventId, query, 0), [eventId, query]));
  const [more, setMore] = useState<{ rows: EventPerson[]; page: number }>({ rows: [], page: 0 }), [changed, setChanged] = useState<Record<string, EventPerson>>({});
  const [asking, setAsking] = useState<EventPerson | null>(null), [busy, setBusy] = useState(false);
  if (error) return <SectionFailed message={`명단을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return <Waiting><ul className={s.people}>{THREE.map((i) => <li key={i}><Skeleton w="40px" h="40px" radius="full" /><span><strong><Skeleton w="5em" /></strong><small><Skeleton w="9em" /></small></span></li>)}</ul></Waiting>;
  const known = new Set(value.content.map((it) => it.id)), rows = [...value.content, ...more.rows.filter((it) => !known.has(it.id))].map((it) => changed[it.id] ?? it);
  if (!rows.length) return <p className={s.note}>{query ? "맞는 사람을 찾지 못했어요. 다른 이름이나 학과로 찾아보세요." : "신청하면 여기에 보여요."}</p>;
  async function run(work: () => Promise<void>) {
    setBusy(true);
    await attempt(work);
    setBusy(false);
  }
  const next = () => run(async () => {
    const page = more.page + 1, { content } = await getEventPeople(eventId, query, page);
    setMore((it) => ({ rows: [...it.rows, ...content], page }));
  });
  const confirm = (person: EventPerson) => run(async () => {
    setAsking(null);
    const done = await checkInEntry(eventId, person.id);
    setChanged((it) => ({ ...it, [person.id]: done.person }));
    onDone(done);
  });
  return (
    <>
      <ul className={s.people}>
        {rows.map((it) => (
          <li key={it.id}>
            <Face code={it.avatar} photo={it.photoUrl} size={40} />
            <span><strong>{it.name}</strong><small>{about(it)} · {it.number}번째</small></span>
            {it.state === "WON" && !closed ? <Button className={s.btn} aria-label={`${it.name} 확인하기`} disabled={busy} onClick={() => setAsking(it)}>확인하기</Button> : <em>{STATE[it.state]}</em>}
          </li>
        ))}
      </ul>
      {more.page + 1 < value.page.totalPages ? <div className={s.more}><Button disabled={busy} onClick={() => void next()}>더 보기</Button></div> : null}
      <Dialog open={asking !== null} onClose={() => setAsking(null)} title={`${asking?.name ?? ""} 님에게 줄까요?`} actions={<><Button onClick={() => setAsking(null)}>닫기</Button><Button variant="danger" onClick={() => void confirm(asking!)}>확인하기</Button></>}>
        {asking ? `${about(asking)}. 받은 것으로 확인하면 되돌릴 수 없어요.` : null}
      </Dialog>
    </>
  );
}

/** 이름이나 학과로 찾아 현장에서 확인한다 */
export function People({ eventId, version, closed, onDone }: { eventId: string; /** 바뀌면 명단을 다시 받는다 */ version: number; /** 취소한 행사라 확인할 수 없다 */ closed: boolean; onDone: () => void }) {
  const [text, setText] = useState(""), [query, setQuery] = useState(""), [done, setDone] = useState<EventCheckIn | null>(null);
  useEffect(() => {
    const timer = setTimeout(() => setQuery(text.trim()), TYPING_MS);
    return () => clearTimeout(timer);
  }, [text]);
  return (
    <section aria-label="신청한 사람">
      <input className={s.search} type="search" aria-label="이름이나 학과로 찾기" placeholder="이름이나 학과로 찾아보세요" maxLength={50} value={text} onChange={(e) => setText(e.target.value)} />
      <div role="status">
        {done ? (
          <div className={s.done} data-again={done.alreadyReceived || undefined}>
            <Face code={done.person.avatar} photo={done.person.photoUrl} size={56} />
            <span><b>{done.alreadyReceived ? "이미 받았어요" : `확인했어요 · ${done.person.number}번째`}</b><strong>{done.person.name}</strong>{about(done.person)}{done.alreadyReceived && done.person.receivedAt ? ` · ${whenLabel(done.person.receivedAt)}에 받았어요` : ` · ${done.received}번째로 받았어요`}</span>
          </div>
        ) : null}
      </div>
      <Rows key={`${version} ${query}`} eventId={eventId} query={query} closed={closed} onDone={(it) => { setDone(it); onDone(); }} />
    </section>
  );
}
