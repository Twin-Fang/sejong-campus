import Link from "next/link";
import type { MarketDetail } from "@/lib/api";
import { gathered, priceText, stateOf, typeOf, untilLabel, won } from "@/lib/market";
import { whenLabel } from "@/lib/when";
import { Bar, Thumb } from "./Items";
import s from "./trade.module.css";

/** 채팅방 위에 붙는 글 요약. 누르면 글로 간다 */
export function ChatStrip({ detail: { item, images } }: { detail: MarketDetail }) {
  const kind = typeOf(item.type).label, group = item.capacity !== null;
  const title = item.type === "GROUP_BUY" ? untilLabel(item.deadline!) : item.type === "MEAL" ? whenLabel(item.deadline!) : item.title;
  const state = stateOf(item), about = item.type === "GROUP_BUY" ? `1명에 ${won(item.price)}` : item.type === "MEAL" ? item.place : state.on ? "" : state.label;
  return (
    <Link href={`/market/${item.id}`} className={s.chatStrip} aria-label={`${item.title} 글 보기`}>
      <Thumb item={{ ...item, imageUrl: images[0]?.url ?? null }} />
      <span><small>{about ? `${kind} · ${about}` : kind}</small><strong>{title}</strong></span>
      <span>{group ? <><b>{gathered(item)}</b><Bar item={item} /></> : <b>{item.type === "ERRAND" ? won(item.price) : priceText(item.price)}</b>}</span>
    </Link>
  );
}
