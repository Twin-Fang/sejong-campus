import { Icon } from "@/components/Icon";
import type { MarketItem } from "@/lib/api";
import { gathered, typeOf } from "@/lib/market";
import s from "./trade.module.css";

/** 글의 첫 사진. 없으면 종류 그림을 보인다 */
export function Thumb({ item, icon = 28 }: { item: MarketItem; icon?: number }) {
  // eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다
  return <span className={s.pic}>{item.imageUrl ? <img src={item.imageUrl} alt="" loading="lazy" /> : <Icon name={typeOf(item.type).icon} size={icon} />}</span>;
}

/** 모인 인원. 칸이 너무 많으면 모인 만큼만 이어서 칠한다 */
export function Bar({ item }: { item: MarketItem }) {
  const goal = item.capacity ?? 1, count = Math.min(item.participantCount, goal);
  return (
    <span className={s.bar} role="img" aria-label={gathered(item)}>
      {goal > 20 ? <><i data-on="" style={{ flex: count }} /><i style={{ flex: goal - count }} /></> : Array.from({ length: goal }, (_, i) => <i key={i} data-on={i < count ? "" : undefined} />)}
    </span>
  );
}
