import Link from "next/link";
import type { Promotion } from "@/lib/api";
import { atText, people } from "@/lib/event";
import { PROMOTIONS } from "@/lib/promotion";
import s from "./promotion.module.css";

/** 경품과 알아 둘 것 */
export function About({ promotion: { kind, prizes, startsAt, endsAt, announceAt, claimBy, description, credit }, now }: { promotion: Promotion; now: number }) {
  const rows = [["기간", `${atText(startsAt, now)} ~ ${atText(endsAt, now)}`]];
  if (announceAt) rows.push(["발표", atText(announceAt, now)]);
  if (kind === "FIRST_COME") rows.push(["받는 법", "먼저 누른 순서로, 한 사람이 하나"]);
  if (credit) rows.push(["크레딧", `${credit.amount.toLocaleString("ko-KR")} 크레딧`], ["인원", `먼저 받는 ${people(credit.claimLimit)}`]);
  rows.push(["참여", "돈이나 크레딧을 쓰지 않아요"]);
  if (claimBy && (kind === "RAFFLE" || prizes.some((it) => it.delivery === "SHIPPING"))) rows.push(["받는 기한", `${atText(claimBy, now)}까지`]);
  return (
    <>
      {prizes.length ? <div className={s.sec}><h2>경품</h2><dl className={s.facts} data-prize="">{prizes.map((it) => <div key={it.name}><dt>{it.name}</dt><dd>{people(it.quantity)}</dd></div>)}</dl></div> : null}
      <div className={s.sec}><h2>알아 둘 것</h2><dl className={s.facts}>{rows.map(([name, value]) => <div key={name}><dt>{name}</dt><dd>{value}</dd></div>)}</dl></div>
      {description ? <div className={s.sec}><p className={s.about}>{description}</p></div> : null}
    </>
  );
}

/** App Store 심사 지침 5.3.2: 앱 안에 공식 규칙을 두고 Apple이 후원하지 않는다고 분명히 적는다 */
export const RuleNote = () => <p className={s.rule}>이 이벤트는 세종캠퍼스가 열어요. Apple과 Google은 후원하지 않고 관계도 없어요. <Link href={`${PROMOTIONS}/rules`}>공식 규칙 보기</Link></p>;
