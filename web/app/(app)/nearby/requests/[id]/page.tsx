"use client";

import Link from "next/link";
import { use, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Consent } from "@/components/community/Consent";
import { Icon } from "@/components/Icon";
import { PlaceFacts } from "@/components/shop/PlaceFacts";
import { ReviewItem } from "@/components/shop/Reviews";
import { Tags } from "@/components/shop/Rows";
import s from "@/components/shop/shop.module.css";
import { InlineMap, Split } from "@/components/shop/Split";
import { usePlace } from "@/components/shop/usePlace";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, getShopRequest, voteShopRequest, type ShopRequest } from "@/lib/api";
import { attempt } from "@/lib/community";
import { useMe } from "@/lib/me";
import { kindOf, leftLabel, NEARBY, pinOf } from "@/lib/shop";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

/** 받은 추천과 할 일. 상태에 따라 하나만 보인다 */
function Votes({ request, busy, onVote }: { request: ShopRequest; busy: boolean; onVote: () => void }) {
  const { shop, votes, required, state, mine, voted, closedReason } = request, again = <Link href={`${NEARBY}/new?request=${request.id}`} className={`${ui.btn} ${ui.danger}`}>다시 요청하기</Link>;
  if (state === "LISTED") return <div className={s.votes}><h2>추천 맛집으로 등록했어요</h2><Link href={`${NEARBY}/${shop.id}`} className={`${ui.btn} ${ui.danger}`}>가게 보기</Link></div>;
  if (state === "CLOSED") return <div className={s.votes}><h2>{closedReason ? "세종캠퍼스에서 요청을 내렸어요" : "추천받기를 그만둔 가게예요"}</h2><p>{closedReason ? `까닭: ${closedReason}` : "좋아하는 가게라면 새로 요청할 수 있어요."}</p>{again}</div>;
  if (state === "ENDED") return <div className={s.votes}><h2>24시간 안에 추천을 다 받지 못했어요</h2><p>추천 {votes}개를 받았어요. 다시 요청하면 처음부터 24시간 동안 받아요.</p>{again}</div>;
  return (
    <div className={s.votes}>
      <h2>추천 {votes}/{required}</h2>
      <progress max={required} value={Math.min(votes, required)} aria-label="받은 추천" />
      <p>{leftLabel(request.expiresAt)}. {required}개를 채우면 바로 등록해요.</p>
      {mine ? <p><b>내가 요청했어요. 다른 학생의 추천을 기다리고 있어요.</b></p> : <Button variant="main" disabled={voted || busy} onClick={onVote}>{voted ? "추천했어요" : "나도 추천하기"}</Button>}
    </div>
  );
}

function Detail({ found, reload }: { found: ShopRequest; reload: () => void }) {
  const [request, setRequest] = useState(found), [busy, setBusy] = useState(false), { shop, review } = request, place = usePlace(shop), pin = pinOf(shop, place), kind = kindOf(shop.kind), name = place?.name ?? shop.query;
  async function vote() {
    setBusy(true);
    // 그사이 끝났거나 등록했으면 까닭을 알리고 지금 상태를 다시 받는다
    if (await attempt(async () => { const next = await voteShopRequest(request.id); setRequest(next); toast(next.state === "LISTED" ? "추천 맛집으로 등록했어요" : "추천했어요"); })) setBusy(false);
    else reload();
  }
  return (
    <Split pin={pin}>
      <BackLink className={`${c.back} hit`} home={`${NEARBY}?tab=requests`} />
      <div className={s.hero} data-kind={shop.kind}><Icon name={kind.icon} size={72} /></div>
      <h1 className={s.name}>{place === undefined ? <Skeleton w="7em" /> : name}</h1>
      <p className={s.about}><Tags shop={shop} />{[shop.area, kind.label].filter(Boolean).join(" · ")}</p>
      <Votes request={request} busy={busy} onVote={() => void vote()} />
      <InlineMap pin={pin} />
      <PlaceFacts shop={shop} place={place} />
      <section className={s.reviews}>
        <header><h2>추천한 까닭</h2></header>
        {review ? <ul><ReviewItem review={review} name={name} deleteDesc={request.state === "OPEN" ? "추천받기도 그만두고, 받은 추천이 사라져요. 되돌릴 수 없어요." : "사진도 함께 지워요. 되돌릴 수 없어요."} onGone={reload} /></ul> : <p className={s.none}>지금은 볼 수 없는 한 줄이에요.</p>}
      </section>
    </Split>
  );
}

function Request({ id }: { id: string }) {
  const { value, error, failure, retry } = useLoad(useCallback(() => getShopRequest(id), [id]));
  if (failure instanceof ApiError && (failure.status === 404 || failure.status === 400)) return <Missing title="지금은 볼 수 없는 가게예요" />;
  if (error) return <LoadFailed title="가게를 불러오지 못했어요" desc={error} />;
  return value ? <Detail found={value} reload={retry} /> : <div className={s.page}><Waiting><Skeleton h="200px" radius="16" /><h1 className={s.name}><Skeleton w="6em" /></h1></Waiting></div>;
}

/** 추천받는 중인 가게 하나 */
export default function ShopRequestPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  return useMe().communityConsented ? <Request id={id} /> : <Consent />;
}
