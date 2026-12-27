"use client";

import Link from "next/link";
import { use } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import e from "@/components/event/event.module.css";
import { About, RuleNote } from "@/components/promotion/About";
import { Art } from "@/components/promotion/Art";
import { CreditJoin } from "@/components/promotion/CreditJoin";
import { FirstComeDock, FirstComePanel } from "@/components/promotion/FirstCome";
import { Join } from "@/components/promotion/Join";
import { Prize } from "@/components/promotion/Prize";
import { MyResult, Winners } from "@/components/promotion/Result";
import s from "@/components/promotion/promotion.module.css";
import { FactsSkeleton, Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { PROMOTIONS, rowOf } from "@/lib/promotion";
import { usePromotion } from "@/lib/usePromotion";

/** 이벤트 하나: 응모하고, 선착순으로 받고, 결과와 경품을 본다. 여는 순간에 새로 받을 코드가 없게 모두 한 번에 받는다 */
export default function PromotionPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { promotion, now, failure, pressing, problem, press, change, refresh } = usePromotion(id);
  if (failure instanceof ApiError && (failure.status === 404 || failure.status === 400)) return <Missing title="이벤트를 찾지 못했어요" />;
  if (failure) return <LoadFailed title="이벤트를 불러오지 못했어요" desc={reasonOf(failure)} />;
  const back = <BackLink className={`${c.back} hit`} label="이벤트" home={PROMOTIONS} />;
  if (!promotion) return <div className={`${e.page} ${e.tall}`}>{back}<Waiting><div className={s.cols}><section><Skeleton h="220px" radius="16" /><h1><Skeleton w="70%" /></h1><FactsSkeleton className={s.facts} count={4} /></section><section><h2><Skeleton w="6em" /></h2></section></div></Waiting></div>;
  const { kind, title, imageUrl, mine, result } = promotion, won = mine?.state === "WON", firstCome = kind === "FIRST_COME";
  if (won || (result && !firstCome)) {
    return (
      <div className={`${e.page} ${e.tall}`}>
        {back}
        <h1>{title}</h1>
        <div className={s.cols}>
          <section>
            <MyResult promotion={promotion} now={now} />
            {won ? <Prize promotion={promotion} now={now} change={change} /> : <div className={s.act}><Link href={PROMOTIONS} className={`${ui.btn} ${ui.main}`}>열려 있는 이벤트 보기</Link></div>}
          </section>
          <section>{result ? <Winners promotion={promotion} now={now} /> : null}{result ? null : <About promotion={promotion} now={now} />}<RuleNote /></section>
        </div>
      </div>
    );
  }
  if (firstCome) {
    return (
      <div className={`${e.page} ${e.tall}`}>
        {back}
        <div className={e.detail}>
          <div className={e.title}><p>세종캠퍼스가 열어요 · 경품 선착순</p><h1>{title}</h1></div>
          <FirstComePanel promotion={promotion} now={now} pressing={pressing} />
          <div className={e.info}><Art kind={kind} imageUrl={imageUrl} />{result ? <div className={s.sec}><Winners promotion={promotion} now={now} /></div> : null}<About promotion={promotion} now={now} /><RuleNote /></div>
          <div className={e.dock}><FirstComeDock promotion={promotion} now={now} pressing={pressing} problem={problem} onPress={() => void press()} change={change} /></div>
        </div>
      </div>
    );
  }
  const { when, hot } = rowOf(promotion, now);
  return (
    <div className={`${e.page} ${e.tall}`}>
      {back}
      <div className={s.cols}>
        <section><Art kind={kind} imageUrl={imageUrl} /><p className={s.when} data-hot={hot || undefined}>{when}</p><h1>{title}</h1><About promotion={promotion} now={now} /></section>
        <section>
          {kind === "CREDIT" ? <CreditJoin promotion={promotion} now={now} change={change} refresh={refresh} /> : <Join promotion={promotion} now={now} change={change} />}
          <RuleNote />
        </section>
      </div>
    </div>
  );
}
