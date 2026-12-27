import Link from "next/link";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import type { PromotionSummary } from "@/lib/api";
import { PROMOTIONS, rowOf } from "@/lib/promotion";
import { Art } from "./Art";
import s from "./promotion.module.css";

export function PromotionRows({ promotions, now }: { promotions: PromotionSummary[]; now: number }) {
  return (
    <ul className={s.rows}>
      {promotions.map((it) => {
        const { when, hot, about, mine } = rowOf(it, now);
        return <li key={it.id}><Link href={`${PROMOTIONS}/${it.id}`}><Art small kind={it.kind} imageUrl={it.imageUrl} /><span><em data-hot={hot || undefined}>{when}</em><strong>{it.title}</strong><small>{about}</small>{mine ? <small data-mine="">{mine}</small> : null}</span></Link></li>;
      })}
    </ul>
  );
}

export const PromotionRowsSkeleton = () => <Waiting><ul className={s.rows}>{THREE.map((i) => <li key={i}><div><Skeleton w="76px" h="76px" radius="16" /><span><em><Skeleton w="40%" /></em><strong><Skeleton w="70%" /></strong><small><Skeleton w="50%" /></small></span></div></li>)}</ul></Waiting>;
