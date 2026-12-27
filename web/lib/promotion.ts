import type { MyPromotion, Promotion, PromotionCondition, PromotionKind, PromotionPrize, PromotionStage, PromotionSummary } from "./api";
import { atText, people } from "./event";
import { md } from "./notice";
import { daysFromToday, seoulTime } from "./when";

export const PROMOTIONS = "/promotions";
export const KIND_LABEL: Record<PromotionKind, string> = { RAFFLE: "경품 추첨", FIRST_COME: "경품 선착순", CREDIT: "크레딧 받기" };
/** 참여하기 전에 할 일과 하러 갈 곳 */
export const CONDITIONS: Record<Exclude<PromotionCondition, "NONE">, { label: string; href: string }> = {
  SAVE_NOTICE: { label: "공지 하나 저장하기", href: "/#open" },
  WRITE_POST: { label: "게시판에 글 쓰기", href: "/community/boards" },
  MAKE_MEET: { label: "약속 하나 정하기", href: "/meets" },
};

/** 화면을 열어 둔 사이에 시각이 지나면 다시 받지 않아도 옮겨 간다 */
export function stageAt({ stage, startsAt, endsAt }: Pick<PromotionSummary, "stage" | "startsAt" | "endsAt">, now: number): PromotionStage {
  if (stage === "ENDED" || now >= Date.parse(endsAt)) return "ENDED";
  return now >= Date.parse(startsAt) ? "NOW" : "SOON";
}
export const prizeText = (prizes: PromotionPrize[]) => prizes.map((it) => `${it.name} ${people(it.quantity)}`).join(", ");

const day = (iso: string) => md(seoulTime(iso));
const MINE: Record<MyPromotion["state"], (mine: MyPromotion) => string> = {
  APPLIED: () => "응모했어요",
  // 실물의 claimedAt은 받을 곳을 알려 준 때라 아직 받은 것이 아니다
  WON: ({ prizeName, delivery, claimedAt, sentAt }) => (sentAt ? `${prizeName}, ${day(sentAt)}에 보냈어요` : claimedAt ? `${prizeName}, ${delivery === "SHIPPING" ? "받을 곳을 알려 줬어요" : "받았어요"}` : `${prizeName}에 당첨됐어요`),
  LOST: () => "이번에는 당첨되지 않았어요", CANCELED: () => "당첨이 취소됐어요", CLAIM_ENDED: () => "받는 기한이 지났어요",
};
/** 목록 한 줄의 말. hot이면 앞의 말을 대표색으로 쓴다 */
export function rowOf(it: PromotionSummary, now: number): { when: string; hot: boolean; about: string; mine: string } {
  const stage = stageAt(it, now), left = daysFromToday(it.endsAt, now);
  const when = it.stopped ? "지금은 멈췄어요" : it.soldOut ? "모두 나갔어요"
    : stage === "SOON" ? `${atText(it.startsAt, now)}에 열려요`
    : stage === "NOW" ? (left > 0 ? `${left}일 남았어요` : `${atText(it.endsAt, now)}까지예요`)
    : it.announceAt && now < Date.parse(it.announceAt) ? `${atText(it.announceAt, now)}에 발표해요` : `${day(it.announceAt ?? it.endsAt)}에 ${it.announceAt ? "발표했어요" : "끝났어요"}`;
  const about = it.credit ? `${it.credit.amount.toLocaleString("ko-KR")} 크레딧 · 먼저 받는 ${people(it.credit.claimLimit)}` : prizeText(it.prizes);
  const mine = it.credit ? { CLAIMED: "크레딧을 받았어요", READY: "크레딧을 받을 수 있어요", TODO: "", ENDED: "", SOLD_OUT: "" }[it.credit.state] : it.mine ? MINE[it.mine.state](it.mine) : "";
  return { when, hot: stage !== "ENDED", about, mine };
}
/** 추첨을 발표할 때가 됐는데 아직 결과를 받지 못했다 */
export const isAwaiting = ({ kind, stopped, result, announceAt }: Promotion) => kind === "RAFFLE" && !stopped && !result && announceAt !== null;
