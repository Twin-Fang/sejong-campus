import type { Promotion } from "@/lib/api";
import { atText, people } from "@/lib/event";
import s from "./promotion.module.css";

/** 나의 결과. 응모하지 않았으면 발표했다고만 말한다 */
export function MyResult({ promotion: { title, kind, mine, stopped }, now }: { promotion: Promotion; now: number }) {
  const won = mine?.state === "WON", by = mine?.claimBy ? atText(mine.claimBy, now) : "";
  // 실물은 받을 곳을 알려 줬는지와 보냈는지를 바로 아래(Prize)에서 말한다
  const shipping = mine?.delivery === "SHIPPING";
  const [big, note] = !mine ? ["당첨한 학생을 뽑았어요", "응모하지 않은 이벤트예요"]
    : won && kind === "FIRST_COME" ? [`${mine.number}번째로 ${shipping ? "당첨됐어요" : "받았어요"}`, !shipping ? `${atText(mine.wonAt!, now)}에 받았어요` : mine.claimedAt ? "" : `${by}까지 받을 곳을 알려 주세요`]
    : won ? [`${mine.prizeName}에 당첨됐어요`, !mine.claimedAt ? `${by}까지 받아 주세요` : shipping ? "" : `${atText(mine.claimedAt, now)}에 받았어요`]
    : mine.state === "CANCELED" ? ["당첨이 취소됐어요", "까닭은 다시 뽑은 기록에 있어요"]
    : mine.state === "CLAIM_ENDED" ? ["받는 기한이 지났어요", `${by}까지 받을 수 있었어요`]
    : ["이번에는 당첨되지 않았어요", stopped ? "" : "받지 않은 경품이 있으면 다시 뽑고 알려 드려요"];
  return (
    <div className={s.said} data-won={won || undefined} role="status">
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img src={`/avatars/${won ? "S" : "J"}.webp`} width={84} height={84} alt="" />
      <p>{title}</p><h2>{big}</h2>{note ? <p>{note}</p> : null}
    </div>
  );
}

/** 받은 학생과 뽑은 과정. 이름은 서버가 가려서 준다 */
export function Winners({ promotion: { kind, result, mine }, now }: { promotion: Promotion; now: number }) {
  const { decidedAt, applicantCount, prizes, redraws } = result!, raffle = kind === "RAFFLE";
  const rows = raffle ? [["응모한 학생", people(applicantCount)], ["뽑은 때", atText(decidedAt!, now)], ["뽑은 방법", "서버가 무작위로 뽑았어요"]] : [["누른 학생", people(applicantCount)], ["정한 방법", "서버에 먼저 닿은 순서로 줬어요"]];
  if (mine?.appliedAt) rows.push(["내가 응모한 때", atText(mine.appliedAt, now)]);
  return (
    <>
      <div className={s.people}>
        <h2>{raffle ? "당첨한 학생" : "받은 학생"}</h2>
        {prizes.map((it, i) => (
          <div key={i}><h3>{it.name} {people(it.people.length)}</h3>{it.people.length ? <ul>{it.people.map(({ label, me }, n) => <li key={n} data-me={me || undefined}>{label}{me ? " (나)" : ""}</li>)}</ul> : null}</div>
        ))}
      </div>
      <div className={s.sec}><h2>{raffle ? "이렇게 뽑았어요" : "이렇게 정했어요"}</h2><dl className={s.facts}>{rows.map(([name, value]) => <div key={name}><dt>{name}</dt><dd>{value}</dd></div>)}</dl></div>
      {redraws.length ? <div className={s.sec}><h2>다시 뽑은 기록</h2><ul className={s.redraw}>{redraws.map((it) => <li key={it.drawnAt}><b>{it.prizeName} {people(it.count)}</b>{atText(it.drawnAt, now)} · {it.reason}</li>)}</ul></div> : null}
    </>
  );
}
