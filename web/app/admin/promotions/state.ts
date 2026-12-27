import type { AdminPromotionSummary } from "@/lib/api";

/** 관리자가 보는 이벤트의 지금 상태 */
export const stateOf = ({ stopped, drawn, soldOut, stage, kind }: Pick<AdminPromotionSummary, "stopped" | "drawn" | "soldOut" | "stage" | "kind">) =>
  stopped ? "멈췄어요" : drawn ? "발표했어요" : soldOut ? "모두 나갔어요" : stage === "SOON" ? "시작 전이에요" : stage === "NOW" ? "진행 중이에요" : kind === "RAFFLE" ? "발표를 기다려요" : "끝났어요";
