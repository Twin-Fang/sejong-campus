"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useEffect, useState, type ReactNode } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { ContentMenu } from "@/components/community/ContentMenu";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { Gallery } from "@/components/market/Gallery";
import { Bar, Thumb } from "@/components/market/Items";
import { Applicants, Joined, Seats } from "@/components/market/People";
import s from "@/components/market/trade.module.css";
import { Skeleton, FactsSkeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, deleteMarketItem, getMarketItem, openMarketChat, putSaleStatus, selectParticipant, setParticipation, type MarketDetail, type SaleStatus } from "@/lib/api";
import { attempt, didAgo, reasonOf } from "@/lib/community";
import { CATEGORIES, gathered, isPast, labelOf, nameOf, priceText, seatsLabel, seatsLeft, stateOf, STATUSES, typeOf, won } from "@/lib/market";
import { toast } from "@/lib/toast";
import { clock, isToday, whenLabel } from "@/lib/when";
import { MARKET_CHAT } from "../service";

/** 취소를 묻는 말. 공동구매와 같이 먹기는 참여, 심부름은 지원이거나 맡은 일이다 */
const LEAVE = {
  join: { title: "참여를 취소할까요?", desc: "단체 채팅방에서도 나가요. 마감 전에는 다시 참여할 수 있어요.", button: "참여 취소하기", done: "참여를 취소했어요" },
  apply: { title: "지원을 취소할까요?", desc: "마감 전에는 다시 지원할 수 있어요.", button: "지원 취소하기", done: "지원을 취소했어요" },
  work: { title: "맡은 일을 취소할까요?", desc: "글쓴이가 다른 학생을 다시 찾아요.", button: "맡은 일 취소하기", done: "맡은 일을 취소했어요" },
};

export default function MarketItemPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), router = useRouter();
  const [detail, setDetail] = useState<MarketDetail | null>(null), [error, setError] = useState<unknown>(null);
  const [busy, setBusy] = useState(false), [leaving, setLeaving] = useState(false), [choice, setChoice] = useState<string>();
  useEffect(() => {
    let alive = true;
    getMarketItem(id).then((it) => { if (alive) setDetail(it); }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [id]);
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="글을 찾지 못했어요" />;
  if (error) return <LoadFailed title="글을 불러오지 못했어요" desc={reasonOf(error)} />;
  if (!detail) return <DetailSkeleton />;
  const { item, content, mine, images, participants } = detail, { type, status, closed, joined, selected, price, deadline } = item;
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
  const main = (label: string, onClick: () => void) => <Button variant="main" disabled={busy} onClick={onClick}>{label}</Button>;
  const link = (label: string, onClick: () => void) => <Button variant="link" disabled={busy} onClick={onClick}>{label}</Button>;
  const chat = (label: string) => main(label, () => void openChat());
  const others = <Link href={`/market?type=${type}`} className={`${ui.btn} ${s.neutral}`}>다른 글 보기</Link>;

  /** 아래의 주 버튼과 그 위의 안내 */
  function dock(): { note?: string; acts: ReactNode } | null {
    if (mine) {
      if (type === "USED_GOODS") return null;
      if (sold) return past ? null : { acts: <Button className={s.neutral} disabled={busy} onClick={() => void change("ON_SALE", "다시 받고 있어요")}>{errand ? "다시 찾기" : "다시 모집하기"}</Button> };
      if (errand) {
        if (picked && picked !== chosen) return { note: "맡기면 1:1 채팅이 열려요. 다른 학생에게는 모집을 마쳤다고 보여요.", acts: main(`${nameOf(picked.name)} 님에게 맡기기`, () => void run(() => selectParticipant(id, picked.id), `${nameOf(picked.name)} 님에게 맡겼어요`)) };
        return { acts: <>{chosen ? chat("채팅하기") : null}{link(chosen ? "거래 마치기" : "그만 찾기", () => void change("SOLD", chosen ? "거래를 마쳤어요" : "그만 찾기로 했어요"))}</> };
      }
      return { acts: <>{participants.length ? chat("채팅방 가기") : null}{link("모집 마치기", () => void change("SOLD", "모집을 마쳤어요"))}</> };
    }
    if (type === "USED_GOODS") return sold ? { note: "거래가 끝난 물건이에요.", acts: others } : { note: "돈은 만나서 물건을 확인한 뒤 직접 주고받아요.", acts: chat("채팅하기") };
    if (joined) {
      if (sold || past) return { note: selected ? "내가 맡은 심부름이에요." : errand ? "지원을 받지 않는 글이에요." : "내가 참여한 글이에요.", acts: errand && !selected ? others : chat(errand ? "채팅하기" : "채팅방 가기") };
      const cancel = link(leave.button, () => setLeaving(true));
      if (!errand) return { note: "참여했어요. 자세한 약속은 채팅방에서 정해요.", acts: <>{chat("채팅방 가기")}{cancel}</> };
      if (selected) return { note: "내가 맡았어요. 사례금은 일을 마친 뒤 직접 받아요.", acts: <>{chat("채팅하기")}{cancel}</> };
      return { note: closed ? "다른 학생이 맡았어요." : "지원했어요. 글쓴이가 고르고 있어요.", acts: <Button className={s.neutral} disabled={busy} onClick={() => setLeaving(true)}>{leave.button}</Button> };
    }
    if (closed) return { note: `${state.label}. 지금은 다른 글을 둘러보세요.`, acts: others };
    const join = (label: string, done: string) => main(label, () => void run(() => setParticipation(id, true), done));
    if (errand) return { acts: join("해볼게요", "지원했어요. 글쓴이가 고르면 알 수 있어요.") };
    return { note: type === "MEAL" ? "참여하면 단체 채팅방에 들어가요." : "돈은 물건을 나눌 때 글쓴이에게 직접 줘요.", acts: join("참여하기", "참여했어요") };
  }
  const bottom = dock(), bar = bottom ? <div className={s.dock}>{bottom.note ? <p>{bottom.note}</p> : null}<div>{bottom.acts}</div></div> : null;
  const hot = !closed && deadline !== null && isToday(deadline);
  const facts: [string, ReactNode][] = [
    ...(type === "USED_GOODS" ? [["분류", `${item.category ? `${labelOf(CATEGORIES, item.category)} · ` : ""}${item.brandNew ? "새 제품" : "쓰던 물건"}`]] as [string, ReactNode][] : []),
    ...(item.course ? [["과목", item.course]] as [string, ReactNode][] : []),
    ...(type === "GROUP_BUY" || errand ? [[errand ? "언제까지" : "마감", <span key="until" data-hot={hot ? "" : undefined}>{whenLabel(deadline!)}까지</span>]] as [string, ReactNode][] : []),
    ...(type === "MEAL" ? [] : [[{ USED_GOODS: "만날 곳", GROUP_BUY: "나눌 곳", ERRAND: "장소" }[type], item.place]] as [string, ReactNode][]),
    ...(item.linkUrl ? [["상품", <a key="link" href={item.linkUrl} target="_blank" rel="noopener noreferrer">판매 페이지 보기<Icon name="next" size={18} /></a>]] as [string, ReactNode][] : []),
    ...(errand && !mine ? [["지원", item.participantCount ? `${item.participantCount}명이 해보겠다고 했어요` : "첫 번째로 지원해 보세요"]] as [string, ReactNode][] : []),
    [type === "USED_GOODS" ? "판매자" : "올린 학생", <span key="author">{item.author}<small>{didAgo(item.createdAt, "올렸어요")}</small></span>],
  ];
  return (
    <div className={s.detail} data-photos={images.length ? "" : undefined} data-type={type}>
      <BackLink className={`${c.back} hit`} label={kind.label} home="/market" />
      <article>
        {images.length ? <Gallery title={item.title} images={images} /> : null}
        <div className={s.info}>
          <div className={s.stateLine}>
            <em className={ui.state} data-on={state.on ? "" : undefined}>{state.label}</em>
            <span className={s.menu}><ContentMenu target={{ kind: "posts", id }} mine={mine} anonymous={false} onEdit={() => router.push(`/market/${id}/edit`)} onGone={() => router.replace("/market")} onDelete={() => deleteMarketItem(id)}
              deleteDesc={type === "USED_GOODS" ? "되돌릴 수 없어요." : "참여한 기록도 함께 지워요. 되돌릴 수 없어요."} /></span>
          </div>
          <div className={s.titleLine}>
            <div>
              <h1>{item.title}</h1>
              {type === "MEAL" ? null : <p className={s.big}>{type === "GROUP_BUY" ? <small>1명에 </small> : errand ? <small>사례금 </small> : null}{type === "USED_GOODS" ? priceText(price) : won(price)}</p>}
            </div>
            {type === "GROUP_BUY" && images.length === 1 ? <Thumb item={{ ...item, imageUrl: images[0].url }} /> : null}
          </div>
          {type === "GROUP_BUY" ? <div className={s.progress}><p><b>{gathered(item)}이 모였어요</b><span>{closed ? state.label : `${left}명 더 모이면 주문해요`}</span></p><Bar item={item} /></div> : null}
          {type === "MEAL" ? (
            <>
              <div className={s.when}><p><Icon name="clock" />{whenLabel(deadline!)}</p><p><Icon name="pin" />{item.place}</p></div>
              <h2 className={s.left}>{closed ? state.label : seatsLabel(left)}</h2>
              <Seats item={item} participants={participants} authorAvatar={detail.authorAvatar} />
            </>
          ) : null}
          <dl className={s.facts}>{facts.map(([name, value]) => <div key={name}><dt>{name}</dt><dd>{value}</dd></div>)}</dl>
          {mine && type === "USED_GOODS" ? (
            <section className={s.status}>
              <h2>거래 상태</h2>
              <div className={c.seg} role="group" aria-label="거래 상태 바꾸기">
                {STATUSES.map((it) => <button key={it.value} type="button" aria-pressed={it.value === status} disabled={busy} onClick={() => { if (it.value !== status) void change(it.value, `거래 상태를 바꿨어요: ${it.label}`); }}>{it.label}</button>)}
              </div>
            </section>
          ) : null}
          {images.length ? bar : null}
        </div>
        <div className={s.words}>
          <h2>설명</h2>
          <p>{content}</p>
          {type === "MEAL" ? <p className={s.tip}>먹은 만큼 각자 내요. {clock(deadline!)}이 지나면 모집을 마쳐요.</p> : null}
          {errand && !mine && !closed ? <p className={s.tip}>글쓴이가 나를 고르면 1:1 채팅이 열려요. 사례금은 일을 마친 뒤 직접 받아요.</p> : null}
        </div>
        {mine && errand ? <Applicants participants={participants} picked={picked?.id} onPick={setChoice} locked={busy || sold} /> : null}
        {mine && type === "GROUP_BUY" && participants.length ? <Joined participants={participants} /> : null}
        {images.length ? null : bar}
      </article>
      <Dialog open={leaving} onClose={() => setLeaving(false)} title={leave.title}
        actions={<><Button onClick={() => setLeaving(false)}>닫기</Button><Button variant="danger" onClick={() => { setLeaving(false); void run(() => setParticipation(id, false), leave.done); }}>{leave.button}</Button></>}>
        {leave.desc}
      </Dialog>
    </div>
  );
}

function DetailSkeleton() {
  return (
    <div className={s.detail} aria-busy="true">
      <BackLink className={`${c.back} hit`} home="/market" />
      <Waiting>
        <div className={s.info}>
          <div className={s.stateLine}><Skeleton w="4em" /></div>
          <h1><Skeleton w="70%" /></h1>
          <p className={s.big}><Skeleton w="5em" /></p>
          <FactsSkeleton className={s.facts} count={3} />
        </div>
        <div className={s.words}><p><Skeleton /><Skeleton /><Skeleton w="60%" /></p></div>
      </Waiting>
    </div>
  );
}
