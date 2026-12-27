"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState, type ReactNode } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { Heart, type Liked } from "@/components/market/Heart";
import { Counts, Price } from "@/components/market/ItemRow";
import { Thumb } from "@/components/market/Items";
import n from "@/components/market/item.module.css";
import s from "@/components/market/trade.module.css";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { deleteMarketItem, getMyMarketItems, putSaleStatus, type MarketItem, type SaleStatus } from "@/lib/api";
import { ago, attempt, reasonOf } from "@/lib/community";
import { gathered, isPast, seatsLeft, stateOf, STATUSES, typeOf, untilLabel } from "@/lib/market";
import { toast } from "@/lib/toast";

type Tab = "going" | "done" | "joined" | "liked";
const TABS: { value: Tab; label: string }[] = [{ value: "going", label: "진행 중" }, { value: "done", label: "끝난 글" }, { value: "joined", label: "참여한 글" }, { value: "liked", label: "관심" }];
const EMPTY: Record<Tab, { title: string; desc: string }> = {
  going: { title: "안 쓰는 물건부터 올려 보세요", desc: "올린 글과 지원한 학생을 여기에서 모아 봐요." },
  done: { title: "아직 끝난 글이 없어요", desc: "거래를 마치거나 마감된 글이 여기에 모여요." },
  joined: { title: "같이 사고 부탁도 들어줘 보세요", desc: "참여하거나 지원한 글을 여기에서 모아 봐요." },
  liked: { title: "마음에 드는 글에 하트를 눌러 보세요", desc: "관심을 누른 글을 여기에서 모아 봐요." },
};
const isDone = (item: MarketItem) => item.status === "SOLD" || (item.type !== "GROUP_BUY" && isPast(item.deadline));

/** 올린 글에서 지금 내가 할 일. 없으면 null이다 */
function taskOf(item: MarketItem): { line: string; pick?: boolean } | null {
  if (item.type === "USED_GOODS") return item.status === "RESERVED" ? { line: "예약 중" } : null;
  if (item.type === "GROUP_BUY") return item.closed ? { line: `${stateOf(item).label} · ${gathered(item)}` } : null;
  if (item.type === "ERRAND") return item.closed ? { line: "맡을 학생을 정했어요" } : item.participantCount ? { line: `${item.participantCount}명이 해보겠다고 했어요`, pick: true } : null;
  return null;
}
/** 참여한 글에서 다음에 있을 일 */
function nextOf(item: MarketItem): { line: string; hot?: boolean } {
  if (isDone(item)) return { line: item.selected ? "맡은 일을 마쳤어요" : stateOf(item).label };
  if (item.type === "GROUP_BUY") return { line: seatsLeft(item) > 0 ? `${gathered(item)}이 모였어요` : "모두 모였어요" };
  if (item.selected) return { line: "내가 맡았어요", hot: true };
  return { line: item.closed ? "다른 학생이 맡았어요" : "글쓴이가 고르고 있어요" };
}

/** 메뉴에서 바꿀 수 있는 상태. 시간이 지난 글은 다시 받을 수 없다 */
function changesOf(item: MarketItem): { to: SaleStatus; label: string }[] {
  if (item.type === "USED_GOODS") return STATUSES.filter((it) => it.value !== item.status).map((it) => ({ to: it.value, label: `${it.label}${it.value === "SOLD" ? "로" : "으로"} 바꾸기` }));
  const errand = item.type === "ERRAND";
  if (item.status !== "SOLD") return [{ to: "SOLD", label: !errand ? "모집 마치기" : item.closed ? "거래 마치기" : "그만 찾기" }];
  return isPast(item.deadline) ? [] : [{ to: "ON_SALE", label: errand ? "다시 찾기" : "다시 모집하기" }];
}

/** 글 하나의 카드. 맨 위에 지금 상태(line)를, 할 일이 있으면 아래에 단추(action)를 둔다. 관심을 누른 글(onLike)은 하트를 두고 상태를 금액 앞의 띠로 보인다 */
function Card({ item, line, hot, onMenu, onLike, action }: { item: MarketItem; line?: string; hot?: boolean; onMenu?: () => void; onLike?: (next: Liked) => void; action?: ReactNode }) {
  return (
    <li className={n.card} data-done={isDone(item) ? "" : undefined}>
      <header><p>{typeOf(item.type).label}{line ? <> · <span data-hot={hot ? "" : undefined}>{line}</span></> : null}</p>{onLike ? <Heart item={item} size={26} onChange={onLike} /> : null}{onMenu ? <button type="button" aria-label={`${item.title} 더 보기`} aria-haspopup="dialog" onClick={onMenu}><Icon name="more" size={20} /></button> : null}</header>
      <Link href={`/market/${item.id}`}>
        <span className={n.photo}><Thumb item={item} /></span>
        <span className={n.text}><span className={n.name}>{item.title}</span><span className={n.sub}><span className={n.place}>{item.place}</span><span>{item.deadline ? untilLabel(item.deadline) : ago(item.createdAt)}</span></span><span className={n.foot}><Price item={item} badge={!!onLike} /><Counts item={item} /></span></span>
      </Link>
      {action}
    </li>
  );
}

type Lists = { mine: MarketItem[]; joined: MarketItem[]; liked: MarketItem[] };
const load = (): Promise<Lists> => Promise.all([getMyMarketItems("mine"), getMyMarketItems("joined"), getMyMarketItems("liked")]).then(([mine, joined, liked]) => ({ mine, joined, liked }));

function Mine() {
  const router = useRouter(), asked = useSearchParams().get("tab"), tab = TABS.find((it) => it.value === asked)?.value ?? "going";
  const [lists, setLists] = useState<Lists | null>(null), [error, setError] = useState(""), [busy, setBusy] = useState(false);
  const [menu, setMenu] = useState<MarketItem | null>(null), [leaving, setLeaving] = useState<MarketItem | null>(null);
  useEffect(() => {
    let alive = true;
    load().then((found) => { if (alive) setLists(found); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, []);
  /** 바꾼 뒤에는 목록을 다시 받는다. 마감이 지났는지까지 서버가 정한다 */
  async function run(action: () => Promise<unknown>, done: string) {
    setBusy(true);
    if (await attempt(action)) toast(done);
    await attempt(async () => setLists(await load()));
    setBusy(false);
  }
  const finish = (item: MarketItem) => void run(() => putSaleStatus(item.id, "SOLD"), "거래를 마쳤어요");
  const going = lists?.mine.filter((it) => !isDone(it)) ?? [], joined = lists?.joined ?? [];
  // 지금 할 일이 있는 글과 아직 안 끝난 글이 먼저다
  const items: Record<Tab, MarketItem[]> = {
    going: [...going.filter(taskOf), ...going.filter((it) => !taskOf(it))], done: lists?.mine.filter(isDone) ?? [],
    joined: [...joined.filter((it) => !isDone(it)), ...joined.filter(isDone)],
    liked: lists?.liked ?? [],
  };
  const countOf = (it: Tab) => (it === "liked" ? items.liked.filter((item) => item.liked) : items[it]).length;
  // 잘못 뺀 것을 다시 누를 수 있게, 뺀 글은 다른 칩으로 갈 때까지 남겨 둔다
  const like = (id: string, next: Liked) => setLists((now) => now && { ...now, liked: now.liked.map((it) => (it.id === id ? { ...it, ...next } : it)) });
  function open(next: Tab) {
    setLists((now) => now && { ...now, liked: now.liked.filter((it) => it.liked) });
    router.replace(next === "going" ? "/market/mine" : `/market/mine?tab=${next}`, { scroll: false });
  }
  function card(item: MarketItem) {
    if (tab === "joined") return <Card key={item.id} item={item} {...nextOf(item)} />;
    if (tab === "liked") return <Card key={item.id} item={item} line={item.type === "GROUP_BUY" && !item.closed ? gathered(item) : undefined} onLike={(next) => like(item.id, next)} />;
    const task = tab === "going" ? taskOf(item) : null;
    return (
      <Card key={item.id} item={item} line={task?.line ?? (item.type === "GROUP_BUY" && !item.closed ? gathered(item) : stateOf(item).label)} hot={!!task} onMenu={() => setMenu(item)}
        action={!task ? null : task.pick ? <Link href={`/market/${item.id}`} className={n.act} aria-label={`${item.title} 맡을 학생 고르기`}>맡을 학생 고르기</Link> : <button type="button" className={n.act} disabled={busy} aria-label={`${item.title} 거래 마치기`} onClick={() => finish(item)}>거래 마치기</button>} />
    );
  }
  return (
    <div className={n.mine}>
      <h1>내 거래</h1>
      <div className={n.kinds} role="group" aria-label="내 거래 고르기">
        {TABS.map((it) => <button key={it.value} type="button" aria-pressed={it.value === tab} onClick={() => open(it.value)}>{it.label}{lists ? ` ${countOf(it.value)}` : ""}</button>)}
      </div>
      {error ? <SectionFailed className={c.none} message={`내 거래를 불러오지 못했어요. ${error}`} /> : !lists ? <CardsSkeleton /> : items[tab].length ? <ul className={n.cards}>{items[tab].map(card)}</ul> : (
        <div className={s.blank}>
          <Icon name="bag" size={40} />
          <h2>{EMPTY[tab].title}</h2>
          <p>{EMPTY[tab].desc}</p>
          {tab === "going" ? <Link href="/market/write" className={ui.btn}>글 올리기</Link> : tab === "joined" || tab === "liked" ? <Link href="/market" className={ui.btn}>새로 올라온 글 보기</Link> : null}
        </div>
      )}
      {menu ? (
        <Sheet title="무엇을 할까요?" onClose={() => setMenu(null)}>
          {changesOf(menu).map((it) => <button key={it.to} type="button" onClick={() => { setMenu(null); void run(() => putSaleStatus(menu.id, it.to), "상태를 바꿨어요"); }}>{it.label}</button>)}
          <button type="button" onClick={() => router.push(`/market/${menu.id}/edit`)}>고치기</button>
          <button type="button" data-danger="" onClick={() => { setLeaving(menu); setMenu(null); }}>지우기</button>
        </Sheet>
      ) : null}
      <Dialog open={leaving !== null} onClose={() => setLeaving(null)} title="이 글을 지울까요?"
        actions={<><Button onClick={() => setLeaving(null)}>닫기</Button><Button variant="danger" onClick={() => { const { id } = leaving!; setLeaving(null); void run(() => deleteMarketItem(id), "글을 지웠어요"); }}>지우기</Button></>}>
        {leaving?.type === "USED_GOODS" ? "되돌릴 수 없어요." : "참여한 기록도 함께 지워요. 되돌릴 수 없어요."}
      </Dialog>
    </div>
  );
}

const CardsSkeleton = () => (
  <ul className={n.cards} inert>{THREE.map((i) => <li key={i} className={n.card}><header><p><Skeleton w="8em" /></p></header><div className={n.wait}><span className={n.photo}><Skeleton h="100%" /></span><span className={n.text}><span className={n.name}><Skeleton w="70%" /></span><span className={n.sub}><Skeleton w="9em" /></span><span className={n.price}><Skeleton w="5em" /></span></span></div></li>)}</ul>
);

// 고른 칩을 주소에 두어, 글을 보고 뒤로 오면 보던 목록이 그대로다
export default function MyTradesPage() {
  return <Suspense><Mine /></Suspense>;
}
