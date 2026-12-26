"use client";

import Link from "next/link";
import { use, useCallback, useMemo, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import m from "@/components/market/market.module.css";
import { OfficialLogo, OfficialMark } from "@/components/official/OfficialLogo";
import { HAS_MAP, KakaoMap } from "@/components/shop/KakaoMap";
import { Reviews } from "@/components/shop/Reviews";
import { Tags } from "@/components/shop/Rows";
import s from "@/components/shop/shop.module.css";
import { Split, useWide } from "@/components/shop/Split";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getShop, reportShop, setShopAgain, setShopSaved, type ShopDeal, type ShopDetail, type ShopReportReason } from "@/lib/api";
import { attempt } from "@/lib/community";
import { ACCOUNTS } from "@/lib/official";
import { endsLabel, HOW, hoursOf, kindOf, NEARBY, openText, pinsOf, SHOP_REASONS, wayUrl } from "@/lib/shop";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

function DealBox({ deal }: { deal: ShopDeal }) {
  const { account } = deal;
  if (deal.ended) return <div className={s.box} data-ended=""><h2>끝난 제휴예요</h2><p>{deal.benefit}{deal.endsOn ? ` · ${endsLabel(deal.endsOn)} 했어요` : ""}</p></div>;
  return (
    <div className={s.box}>
      <h2>{deal.benefit}</h2>
      {deal.terms ? <p><b>{deal.terms}</b></p> : null}
      {deal.endsOn ? <p>{endsLabel(deal.endsOn)}</p> : null}
      <p className={s.how}>{HOW}</p>
      <Link href={`${ACCOUNTS}/${account.id}?tab=deals`}><OfficialLogo name={account.name} url={account.logoUrl} size={28} />{account.name}<OfficialMark size={16} /></Link>
    </div>
  );
}

/** 가게의 점 세 개. 정보가 다르다고 알리거나, 가게 주인이면 문의로 간다 */
function ShopMenu({ id }: { id: string }) {
  const [step, setStep] = useState<"menu" | "report" | null>(null), [reason, setReason] = useState<ShopReportReason | null>(null), [detail, setDetail] = useState(""), [busy, setBusy] = useState(false), close = () => setStep(null);
  async function send() {
    setBusy(true);
    if (await attempt(() => reportShop(id, reason!, detail.trim()))) { toast("알려 줘서 고마워요. 확인하고 고칠게요"); close(); }
    setBusy(false);
  }
  return (
    <>
      <button type="button" className={c.iconButton} aria-label="가게 더 보기" onClick={() => { setReason(null); setDetail(""); setStep("menu"); }}><Icon name="more" size={20} /></button>
      {step === "menu" ? <Sheet key="menu" title="무엇을 할까요?" onClose={close}><button type="button" onClick={() => setStep("report")}><span>정보가 달라요<small>닫았거나 위치, 시간, 제휴가 다를 때</small></span></button><Link href="/me/inquiries"><span>가게 주인이에요<small>정보를 고치거나 내려 달라고 할 수 있어요</small></span></Link></Sheet> : null}
      {step === "report" ? (
        <Sheet key="report" title="무엇이 달라요?" onClose={close} action={<Button variant="danger" disabled={!reason || busy} onClick={() => void send()}>알리기</Button>}
          form={<div className={s.report}><div role="group" aria-label="다른 것">{SHOP_REASONS.map((it) => <button key={it.value} type="button" aria-pressed={it.value === reason} onClick={() => setReason(it.value)}>{it.label}{it.value === reason ? <Icon name="check" size={20} /> : null}</button>)}</div><label className={m.area}>자세한 내용 (안 적어도 돼요)<textarea rows={3} maxLength={200} value={detail} onChange={(e) => setDetail(e.target.value)} /></label></div>} />
      ) : null}
    </>
  );
}

function Detail({ found }: { found: ShopDetail }) {
  const { shop, menus, deals } = found, wide = useWide(), kind = kindOf(shop.kind), hours = hoursOf(shop);
  const [again, setAgain] = useState(found.again), [saved, setSaved] = useState(found.saved), [busy, setBusy] = useState(false), pins = useMemo(() => pinsOf([shop]), [shop]);
  const count = shop.againCount + Number(again) - Number(found.again), photo = deals.find((it) => it.photo && !it.ended)?.photo ?? null;
  async function mark(change: (id: string, on: boolean) => Promise<unknown>, on: boolean, done: (on: boolean) => void, message: string) {
    setBusy(true);
    if (await attempt(() => change(shop.id, on))) { done(on); toast(message, on ? "done" : "undone"); }
    setBusy(false);
  }
  return (
    <Split map={{ pins, selected: shop.id, fit: true }}>
      <div className={s.top}><BackLink className={`${c.back} hit`} home={NEARBY} /><ShopMenu id={shop.id} /></div>
      {/* eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */}
      {photo ? <img className={s.hero} src={photo.url} alt={`${shop.name} 사진`} /> : <div className={s.hero} data-kind={shop.kind}><Icon name={kind.icon} size={72} /></div>}
      <h1 className={s.name}>{shop.name}</h1>
      <p className={s.about}><Tags shop={shop} />{[shop.area, kind.label, openText(shop), hours].filter(Boolean).join(" · ")}</p>
      {shop.closed ? <p className={m.tip}>새 가게 목록에 없어요. 문을 닫았을 수 있으니 가기 전에 확인해 주세요.</p> : null}
      <div className={s.acts}>
        <button type="button" aria-pressed={again} disabled={busy} onClick={() => void mark(setShopAgain, !again, setAgain, again ? "또 갈래요를 뺐어요" : "또 갈래요에 더했어요")}><Icon name="again" size={26} />또 갈래요{count ? ` ${count.toLocaleString("ko-KR")}` : ""}</button>
        <button type="button" aria-pressed={saved} disabled={busy} onClick={() => void mark(setShopSaved, !saved, setSaved, saved ? "저장을 풀었어요" : "저장했어요")}><Icon name="bookmark" size={26} />{saved ? "저장했어요" : "저장하기"}</button>
        <a href={wayUrl(shop)} target="_blank" rel="noopener noreferrer"><Icon name="way" size={26} />길 찾기</a>
      </div>
      {/* 하고 있는 제휴가 없을 때만 끝난 제휴 하나를 보인다 */}
      {deals.filter((it, i) => !it.ended || i === 0).map((it) => <DealBox key={it.id} deal={it} />)}
      {HAS_MAP && !wide && pins.length ? <KakaoMap pins={pins} selected={shop.id} fit className={s.mini} /> : null}
      <dl className={m.facts}><div><dt>있는 곳</dt><dd>{shop.address}</dd></div>{hours ? <div><dt>여는 시간</dt><dd>{hours}</dd></div> : null}{menus.length ? <div><dt>추천 메뉴</dt><dd>{menus.join(", ")}</dd></div> : null}</dl>
      <Reviews shopId={shop.id} name={shop.name} />
    </Split>
  );
}

/** 가게 하나 */
export default function ShopPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { value, error, failure } = useLoad(useCallback(() => getShop(id), [id]));
  if (failure instanceof ApiError && (failure.status === 404 || failure.status === 400)) return <Missing title="지금은 볼 수 없는 가게예요" />;
  if (error) return <LoadFailed title="가게를 불러오지 못했어요" desc={error} />;
  if (!value) return <div className={s.page}><Waiting><Skeleton h="200px" radius="16" /><h1 className={s.name}><Skeleton w="6em" /></h1></Waiting></div>;
  return <Detail key={value.shop.id} found={value} />;
}
