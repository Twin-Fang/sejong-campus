"use client";

import Link from "next/link";
import { Icon } from "@/components/Icon";
import { Thumb } from "@/components/market/Items";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getMarketItems, type MarketItem } from "@/lib/api";
import { summaryOf, won } from "@/lib/market";
import { useLoad } from "@/lib/useLoad";
import community from "../community.module.css";
import { Head } from "./Head";
import h from "./home.module.css";

const MAX = 6, FEW = 3;
// 칸에 사진과 값만 보이므로 둘 다 있는 종류만 받는다. 같이 먹기는 만날 시각, 심부름은 마감까지 봐야 고를 수 있어 장터에서 본다
const load = () => getMarketItems({ types: ["USED_GOODS", "GROUP_BUY"] }, 0, MAX).then((page) => page.content);
const valueOf = (item: MarketItem) => (item.type === "GROUP_BUY" ? `1명에 ${won(item.price)}` : summaryOf(item));

/** 장터에 새로 올라온 물건과 공동구매. 적으면 넓은 화면에서 동아리 아래로 간다. */
export function Market() {
  const { value, error, retry } = useLoad(load), few = !!value && value.length < FEW;
  return (
    <section className={few || error ? h.side : h.wide}>
      <Head title="장터" more="둘러보기" href="/market" />
      {error ? <SectionFailed className={community.none} message={`장터 글을 불러오지 못했어요. ${error}`} onRetry={retry} />
        : !value ? <ul className={h.items} inert>{THREE.map((i) => <li key={i}><div><span className={h.blank} /><strong><Skeleton w="80%" /></strong><b><Skeleton w="50%" /></b></div></li>)}</ul>
        : (
          <ul className={h.items}>
            {value.map((it) => <li key={it.id}><Link href={`/market/${it.id}`}><Thumb item={it} icon={40} /><strong>{it.title}</strong><b>{valueOf(it)}</b></Link></li>)}
            {few ? <li><Link href="/market/write"><span className={h.blank}><Icon name="plus" size={40} /></span><strong>내 물건 올리기</strong></Link></li> : null}
          </ul>
        )}
    </section>
  );
}

/** 이용 규칙에 동의하기 전의 장터 자리. 장터를 열면 동의 화면이 먼저 나온다. */
export const MarketLocked = () => <section className={h.side}><Head title="장터" more="이용 규칙 보기" href="/market" desc="이용 규칙에 동의하면 볼 수 있어요" /></section>;
