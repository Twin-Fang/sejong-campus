"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useEffect, useRef, useState, type ReactNode } from "react";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { ContentMenu } from "@/components/community/ContentMenu";
import { Sheet } from "@/components/community/Sheet";
import { Dialog } from "@/components/Dialog";
import { Face } from "@/components/Face";
import { Icon } from "@/components/Icon";
import { Gallery } from "@/components/market/Gallery";
import { Heart } from "@/components/market/Heart";
import { PRICE_NOTE, StateBadge } from "@/components/market/ItemRow";
import { Bar } from "@/components/market/Items";
import { Applicants, Joined } from "@/components/market/People";
import { SimilarItems } from "@/components/market/SimilarItems";
import n from "@/components/market/item.module.css";
import s from "@/components/market/trade.module.css";
import { FactsSkeleton, Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, deleteMarketItem, getMarketItem, openMarketChat, putSaleStatus, selectParticipant, setParticipation, type MarketDetail, type SaleStatus } from "@/lib/api";
import { ago, attempt, reasonOf } from "@/lib/community";
import { CATEGORIES, gathered, isPast, labelOf, nameOf, priceText, seatsLeft, stateOf, STATUSES, typeOf, won } from "@/lib/market";
import { toast } from "@/lib/toast";
import { isToday, whenLabel } from "@/lib/when";
import { MARKET_CHAT } from "../service";

/** 취소를 묻는 말. 공동구매는 참여, 심부름은 지원이거나 맡은 일이다 */
const LEAVE = {
  join: { title: "참여를 취소할까요?", desc: "단체 채팅방에서도 나가요. 마감 전에는 다시 참여할 수 있어요.", button: "참여 취소하기", done: "참여를 취소했어요" },
  apply: { title: "지원을 취소할까요?", desc: "마감 전에는 다시 지원할 수 있어요.", button: "지원 취소하기", done: "지원을 취소했어요" },
  work: { title: "맡은 일을 취소할까요?", desc: "글쓴이가 다른 학생을 다시 찾아요.", button: "맡은 일 취소하기", done: "맡은 일을 취소했어요" },
};

export default function MarketItemPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), router = useRouter();
  const [detail, setDetail] = useState<MarketDetail | null>(null), [error, setError] = useState<unknown>(null);
  const [busy, setBusy] = useState(false), [leaving, setLeaving] = useState(false), [choice, setChoice] = useState<string>(), [picking, setPicking] = useState(false);
  useEffect(() => {
    let alive = true;
    getMarketItem(id).then((it) => { if (alive) setDetail(it); }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [id]);
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="글을 찾지 못했어요" />;
  if (error) return <LoadFailed title="글을 불러오지 못했어요" desc={reasonOf(error)} />;
  if (!detail) return <DetailSkeleton />;
  const { item, content, mine, images, participants } = detail, { type, status, closed, joined, selected, price, deadline, author } = item;
  const state = stateOf(item), kind = typeOf(type), sold = status === "SOLD", past = isPast(deadline), errand = type === "ERRAND", left = seatsLeft(item);
  const chosen = participants.find((it) => it.selected), picked = participants.find((it) => it.id === (choice ?? chosen?.id));
  const leave = LEAVE[selected ? "work" : errand ? "apply" : "join"];

  /** 바꾼 뒤에는 글을 다시 받는다. 그사이 마감되어 실패했을 때도 지금 상태를 보여 준다 */
  async function run(action: () => Promise<unknown>, done: string) {
    setBusy(true);
    if (await attempt(action)) toast(done);
    await attempt(async () => setDetail(await getMarketItem(id)));
    setChoice(undefined);
    setBusy(false);
  }
  const change = (next: SaleStatus, done: string) => run(() => putSaleStatus(id, next), done);
  async function openChat() {
    setBusy(true);
    const ok = await attempt(async () => router.push(`${MARKET_CHAT}/${(await openMarketChat(id)).id}`));
    if (!ok) setBusy(false);
  }
  // 이름 앞의 학번과 학과는 아랫줄에 적는다
  const name = nameOf(author), from = author.slice(0, -name.length).trim();
  const main = (label: string, onClick: () => void) => <Button variant="main" disabled={busy} onClick={onClick}>{label}</Button>;
  const side = (label: string, onClick: () => void) => <Button disabled={busy} onClick={onClick}>{label}</Button>;
  const chat = (label: string) => main(label, () => void openChat());
  const others = <Link href={`/market?type=${type}`} className={ui.btn}>다른 글 보기</Link>;

  /** 아래에 붙는 단추와 글 끝의 안내 */
  function dock(): { note?: string; acts: ReactNode } | null {
    if (mine) {
      if (type === "USED_GOODS") return item.chatCount ? { acts: <Link href={MARKET_CHAT} className={ui.btn}>대화 중인 채팅 {item.chatCount}</Link> } : null;
      if (sold) return past ? null : { acts: side(errand ? "다시 찾기" : "다시 모집하기", () => void change("ON_SALE", "다시 받고 있어요")) };
      if (errand) {
        if (picked && picked !== chosen) return { note: "맡기면 1:1 채팅이 열려요. 다른 학생에게는 모집을 마쳤다고 보여요.", acts: main(`${nameOf(picked.name)} 님에게 맡기기`, () => void run(() => selectParticipant(id, picked.id), `${nameOf(picked.name)} 님에게 맡겼어요`)) };
        return { acts: <>{side(chosen ? "거래 마치기" : "그만 찾기", () => void change("SOLD", chosen ? "거래를 마쳤어요" : "그만 찾기로 했어요"))}{chosen ? chat("채팅하기") : null}</> };
      }
      return { acts: <>{side("모집 마치기", () => void change("SOLD", "모집을 마쳤어요"))}{participants.length ? chat("채팅방 가기") : null}</> };
    }
    if (type === "USED_GOODS") return sold ? { note: "거래가 끝난 물건이에요.", acts: others } : { note: "돈은 만나서 물건을 확인한 뒤 직접 주고받아요.", acts: chat("채팅하기") };
    if (joined) {
      if (sold || past) return { note: selected ? "내가 맡은 심부름이에요." : errand ? "지원을 받지 않는 글이에요." : "내가 참여한 글이에요.", acts: errand && !selected ? others : chat(errand ? "채팅하기" : "채팅방 가기") };
      const cancel = side(leave.button, () => setLeaving(true));
      if (!errand) return { note: "참여했어요. 자세한 약속은 채팅방에서 정해요.", acts: <>{cancel}{chat("채팅방 가기")}</> };
      if (selected) return { note: "내가 맡았어요. 사례금은 일을 마친 뒤 직접 받아요.", acts: <>{cancel}{chat("채팅하기")}</> };
      return { note: closed ? "다른 학생이 맡았어요." : "지원했어요. 글쓴이가 고르고 있어요.", acts: cancel };
    }
    if (closed) return { note: `${state.label}. 지금은 다른 글을 둘러보세요.`, acts: others };
    const join = (label: string, done: string) => main(label, () => void run(() => setParticipation(id, true), done));
    if (errand) return { acts: join("해볼게요", "지원했어요. 글쓴이가 고르면 알 수 있어요.") };
    return { note: "돈은 물건을 나눌 때 글쓴이에게 직접 줘요.", acts: join("참여하기", "참여했어요") };
  }
  const bottom = dock(), hot = !closed && deadline !== null && isToday(deadline);
  const note = errand && !mine && !joined && !closed ? "글쓴이가 나를 고르면 1:1 채팅이 열려요. 사례금은 일을 마친 뒤 직접 받아요." : bottom?.note;
  const counts = [item.chatCount ? `채팅 ${item.chatCount}` : "", item.likeCount ? `관심 ${item.likeCount}` : ""].filter(Boolean).join(" · ");
  const facts: [string, ReactNode][] = [
    ...(item.course ? [["과목", item.course]] as [string, ReactNode][] : []),
    ...(deadline ? [[errand ? "언제까지" : "마감", <span key="until" data-hot={hot ? "" : undefined}>{whenLabel(deadline)}까지</span>]] as [string, ReactNode][] : []),
    [{ USED_GOODS: "만날 곳", GROUP_BUY: "나눌 곳", ERRAND: "장소" }[type], item.place],
    ...(item.linkUrl ? [["상품", <a key="link" href={item.linkUrl} target="_blank" rel="noopener noreferrer">판매 페이지 보기<Icon name="next" size={18} /></a>]] as [string, ReactNode][] : []),
    ...(errand && !mine ? [["지원", item.participantCount ? `${item.participantCount}명이 해보겠다고 했어요` : "첫 번째로 지원해 보세요"]] as [string, ReactNode][] : []),
  ];
  return (
    <Frame label={kind.label} photos={images.length ? <Gallery title={item.title} images={images} /> : null} after={<SimilarItems of={item} />}
      menu={<ContentMenu target={{ kind: "posts", id }} mine={mine} anonymous={false} icon={<span className={n.dots}><Icon name="more" /></span>} onEdit={() => router.push(`/market/${id}/edit`)} onGone={() => router.replace("/market")} onDelete={() => deleteMarketItem(id)}
        deleteDesc={type === "USED_GOODS" ? "되돌릴 수 없어요." : "참여한 기록도 함께 지워요. 되돌릴 수 없어요."} />}>
      <div className={n.author}><Face code={detail.authorAvatar} photo={detail.authorPhotoUrl} size={43} /><span><b>{name}</b>{from ? <small>{from}</small> : null}</span></div>
      {mine && type === "USED_GOODS" ? <button type="button" className={n.status} aria-label={`거래 상태: ${state.label}. 누르면 바꿔요`} aria-haspopup="dialog" disabled={busy} onClick={() => setPicking(true)}>{state.label}<Icon name="down" size={18} /></button> : null}
      <h1>{item.title}</h1>
      <p className={n.cost}>{mine && type === "USED_GOODS" ? null : <StateBadge item={item} />}{type === "USED_GOODS" ? priceText(price) : <><small>{PRICE_NOTE[type]}</small>{won(price)}</>}</p>
      <p className={n.meta}>
        {type === "USED_GOODS" ? <>{item.category ? <><Link href={`/market?type=${type}&category=${item.category}`}>{labelOf(CATEGORIES, item.category)}</Link> · </> : null}{item.brandNew ? "새 제품" : "쓰던 물건"}</> : <Link href={`/market?type=${type}`}>{kind.label}</Link>} · {ago(item.createdAt)}
      </p>
      {type === "GROUP_BUY" ? <div className={s.progress}><p><b>{gathered(item)}이 모였어요</b><span>{closed ? state.label : `${left}명 더 모이면 주문해요`}</span></p><Bar item={item} /></div> : null}
      <p className={n.content}>{content}</p>
      {counts ? <p className={n.tally}>{counts}</p> : null}
      <dl className={s.facts}>{facts.map(([label, value]) => <div key={label}><dt>{label}</dt><dd>{value}</dd></div>)}</dl>
      {mine && errand ? <Applicants participants={participants} picked={picked?.id} onPick={setChoice} locked={busy || sold} /> : null}
      {mine && type === "GROUP_BUY" && participants.length ? <Joined participants={participants} /> : null}
      {note ? <p className={n.note}>{note}</p> : null}
      {bottom ? <div className={n.dock}>{mine ? null : <Heart item={item} size={30} onChange={(next) => setDetail((now) => now && { ...now, item: { ...now.item, ...next } })} />}{bottom.acts}</div> : null}
      {picking ? (
        <Sheet title="거래 상태를 골라 주세요" onClose={() => setPicking(false)}>
          {STATUSES.map((it) => <button key={it.value} type="button" aria-pressed={it.value === status} onClick={() => { setPicking(false); if (it.value !== status) void change(it.value, `거래 상태를 바꿨어요: ${it.label}`); }}>{it.label}{it.value === status ? <Icon name="check" size={20} /> : null}</button>)}
        </Sheet>
      ) : null}
      <Dialog open={leaving} onClose={() => setLeaving(false)} title={leave.title}
        actions={<><Button onClick={() => setLeaving(false)}>닫기</Button><Button variant="danger" onClick={() => { setLeaving(false); void run(() => setParticipation(id, false), leave.done); }}>{leave.button}</Button></>}>
        {leave.desc}
      </Dialog>
    </Frame>
  );
}

/** 머리줄과 사진, 글의 자리. after는 글 아래에 넓게 놓인다. 휴대폰에서는 머리줄이 사진 위에 비쳐 있다가 사진을 지나면 흰 바탕이 된다. */
function Frame({ label, menu, photos, after, children }: { label?: string; menu?: ReactNode; photos?: ReactNode; after?: ReactNode; children: ReactNode }) {
  const goBack = useGoBack("/market"), top = useRef<HTMLDivElement>(null), [over, setOver] = useState(true), has = !!photos;
  useEffect(() => {
    if (!has) return;
    // 머리줄의 높이(53)만큼 앞에서 바꾼다
    const seen = new IntersectionObserver(([it]) => setOver(it.isIntersecting), { rootMargin: "-53px 0px 0px" });
    seen.observe(top.current!);
    return () => seen.disconnect();
  }, [has]);
  return (
    <div className={n.detail} data-photos={has ? "" : undefined} data-over={has && over ? "" : undefined} aria-busy={label ? undefined : true}>
      <header className={n.bar} data-own-bar=""><button type="button" aria-label="뒤로" onClick={goBack}><Icon name="left" size={28} /><span>{label ?? "뒤로"}</span></button>{menu}</header>
      <article>
        {has ? <div ref={top}>{photos}</div> : null}
        <div className={n.info}>{children}</div>
      </article>
      {after}
    </div>
  );
}

function DetailSkeleton() {
  return (
    <Frame>
      <Waiting>
        <div className={n.author}><Skeleton w="43px" h="43px" /><span><b><Skeleton w="4em" /></b><small><Skeleton w="9em" /></small></span></div>
        <h1><Skeleton w="70%" /></h1>
        <p className={n.cost}><Skeleton w="5em" /></p>
        <p className={n.meta}><Skeleton w="9em" /></p>
        <p className={n.content}><Skeleton /><Skeleton /><Skeleton w="60%" /></p>
        <FactsSkeleton className={s.facts} count={2} />
      </Waiting>
    </Frame>
  );
}
