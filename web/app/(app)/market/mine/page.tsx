"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { ItemsSkeleton, MixedRow } from "@/components/market/Items";
import s from "@/components/market/trade.module.css";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getMyMarketItems, putSaleStatus, type MarketItem } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import { gathered, isPast, seatsLeft, stateOf, summaryOf, untilLabel } from "@/lib/market";
import { toast } from "@/lib/toast";
import { isToday, whenLabel } from "@/lib/when";

type Kind = "mine" | "joined";
const TABS: { value: Kind; label: string }[] = [{ value: "mine", label: "올린 글" }, { value: "joined", label: "참여한 글" }];
const isDone = (item: MarketItem) => item.status === "SOLD" || (item.type !== "GROUP_BUY" && isPast(item.deadline));

/** 올린 글에서 지금 내가 할 일. 없으면 null이다 */
function taskOf(item: MarketItem): { line: string; pick?: boolean } | null {
  if (item.type === "USED_GOODS") return item.status === "RESERVED" ? { line: `예약 중 · ${item.place}에서 만나요` } : null;
  if (item.type === "GROUP_BUY") return item.closed ? { line: `${stateOf(item).label} · ${gathered(item)}` } : null;
  if (item.type === "ERRAND") return item.closed ? { line: `맡을 학생을 정했어요 · ${untilLabel(item.deadline!)}` } : item.participantCount ? { line: `${item.participantCount}명이 해보겠다고 했어요`, pick: true } : null;
  return null;
}
/** 올린 글이 기다리는 것 */
const waitOf = (item: MarketItem) => (item.type === "GROUP_BUY" ? `${gathered(item)} · ${untilLabel(item.deadline!)}` : item.closed ? `${stateOf(item).label} · ${whenLabel(item.deadline!)}` : summaryOf(item));
/** 참여한 글에서 다음에 있을 일 */
function nextOf(item: MarketItem): { line: string; hot?: boolean } {
  if (isDone(item)) return { line: item.selected ? "맡은 일을 마쳤어요" : stateOf(item).label };
  if (item.type === "MEAL") return { line: `${whenLabel(item.deadline!)}, ${item.place}에서 만나요`, hot: isToday(item.deadline!) };
  if (item.type === "GROUP_BUY") return { line: seatsLeft(item) > 0 ? `${gathered(item)}이 모였어요` : "모두 모였어요" };
  if (item.selected) return { line: `내가 맡았어요 · ${untilLabel(item.deadline!)}`, hot: true };
  return { line: item.closed ? "다른 학생이 맡았어요" : "글쓴이가 고르고 있어요" };
}

function List({ kind }: { kind: Kind }) {
  const [items, setItems] = useState<MarketItem[] | null>(null), [error, setError] = useState(""), [busy, setBusy] = useState(false);
  useEffect(() => {
    let alive = true;
    getMyMarketItems(kind).then((page) => { if (alive) setItems(page.content); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [kind]);
  async function finish(item: MarketItem) {
    setBusy(true);
    if (await attempt(() => putSaleStatus(item.id, "SOLD"))) {
      setItems((now) => now?.map((it) => (it.id === item.id ? { ...it, status: "SOLD", closed: true } : it)) ?? null);
      toast("거래를 마쳤어요");
    }
    setBusy(false);
  }
  if (error) return <SectionFailed className={c.none} message={`내 거래를 불러오지 못했어요. ${error}`} />;
  if (!items) return <ItemsSkeleton />;
  if (!items.length) {
    return (
      <div className={s.blank}>
        <Icon name="bag" size={40} />
        <h2>{kind === "mine" ? "안 쓰는 물건부터 올려 보세요" : "같이 사거나 같이 먹어 보세요"}</h2>
        <p>{kind === "mine" ? "올린 글과 지원한 학생을 여기에서 모아 봐요." : "참여하거나 지원한 글을 여기에서 모아 봐요."}</p>
        {kind === "mine" ? <Link href="/market/write" className={ui.btn}>글 올리기</Link> : <Link href="/market" className={ui.btn}>새로 올라온 글 보기</Link>}
      </div>
    );
  }
  const done = items.filter(isDone), going = items.filter((it) => !isDone(it));
  if (kind === "joined") return <ul className={s.lines}>{[...going, ...done].map((it) => <MixedRow key={it.id} item={it} {...nextOf(it)} done={isDone(it)} />)}</ul>;
  const tasks = going.filter(taskOf), waiting = going.filter((it) => !taskOf(it));
  return (
    <div className={s.mine}>
      {tasks.length ? (
        <section>
          <h2>지금 할 일이 있어요</h2>
          <ul className={s.lines}>
            {tasks.map((it) => {
              const { line, pick } = taskOf(it)!;
              return <MixedRow key={it.id} item={it} line={line} hot done={false} action={pick ? <Link href={`/market/${it.id}`} className={ui.btn} aria-label={`${it.title} 맡을 학생 고르기`}>고르기</Link> : <Button disabled={busy} aria-label={`${it.title} 거래 마치기`} onClick={() => void finish(it)}>거래 마치기</Button>} />;
            })}
          </ul>
        </section>
      ) : null}
      {waiting.length ? <section><h2>기다리고 있어요</h2><ul className={s.lines}>{waiting.map((it) => <MixedRow key={it.id} item={it} line={waitOf(it)} />)}</ul></section> : null}
      {done.length ? <section><h2>끝난 글</h2><ul className={s.lines}>{done.map((it) => <MixedRow key={it.id} item={it} line={stateOf(it).label} done />)}</ul></section> : null}
    </div>
  );
}

function Mine() {
  const router = useRouter(), kind: Kind = useSearchParams().get("tab") === "joined" ? "joined" : "mine";
  return (
    <div className={`${s.page} ${s.narrow}`}>
      <h1>내 거래</h1>
      <div className={s.tabs} role="group" aria-label="내 거래 고르기">
        {TABS.map((it) => <button key={it.value} type="button" aria-pressed={it.value === kind} onClick={() => router.replace(it.value === "mine" ? "/market/mine" : "/market/mine?tab=joined", { scroll: false })}>{it.label}</button>)}
      </div>
      <List key={kind} kind={kind} />
    </div>
  );
}

// 고른 탭을 주소에 두어, 글을 보고 뒤로 오면 보던 목록이 그대로다
export default function MyTradesPage() {
  return <Suspense><Mine /></Suspense>;
}
