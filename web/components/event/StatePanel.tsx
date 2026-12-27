import type { EntryEvent } from "@/lib/api";
import { atText, leftText, people, shortAt } from "@/lib/event";
import s from "./event.module.css";

type Said = { small?: string; big: React.ReactNode; note?: string };

/** 내 신청의 지금 상태. 신청하지 않았거나 끝난 행사면 행사의 상태를 말한다 */
function said(event: EntryEvent, now: number): Said {
  const { entry, canceled, resultAt, capacity, applicantCount, receiveEndsAt, receiveStartsAt } = event, ended = Date.parse(receiveEndsAt) <= now;
  if (canceled) return { big: "취소된 행사예요", note: entry ? "신청도 함께 취소했어요." : undefined };
  if (entry?.state === "RECEIVED") return { small: entry.receivedAt ? `${atText(entry.receivedAt, now)}에 받았어요` : undefined, big: "잘 받았어요", note: "한 사람에 하나씩 받을 수 있어요." };
  if (ended) return { big: "끝난 행사예요" };
  switch (entry?.state) {
    case "APPLIED": return Date.parse(event.closesAt) > now || (resultAt && Date.parse(resultAt) > now)
      ? { small: "신청했어요", big: "결과를 기다리고 있어요", note: `${shortAt(resultAt!, now)}까지 알려 드려요.` }
      : { small: "신청했어요", big: "받을 사람을 정하고 있어요", note: "정하면 바로 알려 드려요." };
    case "WAITING": return resultAt
      ? { small: applicantCount ? `${people(applicantCount)} 가운데 ${people(Math.min(capacity, applicantCount))}을 뽑았어요` : undefined, big: "이번에는 뽑히지 않았어요", note: `다음 순번 ${entry.waitingOrder}번째예요. 자리가 나면 알려 드려요.` }
      : { small: `${people(capacity)}이 모두 찼어요`, big: <>다음 순번 <span className={s.brand}>{entry.waitingOrder}번째</span>예요</>, note: "오지 않은 사람이 있으면 순서대로 알려 드려요. 알림을 받고 10분 안에 오면 받을 수 있어요." };
    case "WON": return { small: "당첨됐어요", big: <span className={s.brand}>{entry.number}번째</span>, note: Date.parse(receiveStartsAt) > now ? `${atText(receiveStartsAt, now)}부터 받을 수 있어요.` : "지금 받을 수 있어요." };
    case "CANCELED": return { big: "신청을 취소했어요", note: "한 번 취소한 행사에는 다시 신청할 수 없어요." };
    case "MISSED": return { big: "다음 순번에게 넘어갔어요", note: "정한 시간까지 오지 않아 자리를 넘겼어요." };
    case "EXCLUDED": return { big: "이번에는 받을 수 없어요" };
    default: return { small: `${atText(event.closesAt, now)}까지 신청받았어요`, big: "신청이 마감됐어요" };
  }
}

/** 여는 시각까지의 카운트다운, 신청받는 동안의 수량, 신청한 뒤의 결과 */
export function StatePanel({ event, now }: { event: EntryEvent; now: number }) {
  const { entry, canceled, capacity, method, resultAt, eligibility } = event, opensAt = Date.parse(event.opensAt);
  const status = (text: string) => <span className={s.hidden} role="status">{text}</span>;
  if (!entry && !canceled && now < opensAt) {
    const left = leftText(opensAt - now);
    return (
      <section className={s.panel} aria-label="신청">
        {status("")}
        <p>{shortAt(event.opensAt, now)}에 열려요</p>
        <p className={s.big} data-long={left.length > 8 || undefined} role="timer" aria-live="off">{left}</p>
        <p>시각은 서버에 맞췄어요.{eligibility === "OK" ? " 로그인은 확인했으니 그대로 기다리면 돼요." : ""}</p>
      </section>
    );
  }
  if (!entry && !canceled && now < Date.parse(event.closesAt)) {
    return (
      <section className={s.panel} aria-label="신청">
        {status(eligibility === "OK" ? "지금 신청할 수 있어요" : "")}
        <p>{shortAt(event.closesAt, now)}까지 신청받아요</p>
        <p className={s.big}>{people(capacity)}</p>
        <p>{resultAt ? `${method === "LOTTERY" ? "먼저 눌러도 확률은 같아요." : "마감한 뒤에 정해요."} ${shortAt(resultAt, now)}까지 알려 드려요.` : "먼저 누른 순서로 정해요."}</p>
      </section>
    );
  }
  const { small, big, note } = said(event, now);
  return <section className={s.panel} aria-label="신청 결과" role="status">{small ? <p>{small}</p> : null}<h2>{big}</h2>{note ? <p>{note}</p> : null}</section>;
}

