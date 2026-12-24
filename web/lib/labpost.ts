import type { LabPost, LabPostType, LabTarget } from "./api";
import { periodLabel } from "./notice";

/** 연구실 모집 게시판. 서버의 마이그레이션이 만든 번호다 */
export const LAB_BOARD_ID = "5e1f0a3c-7b24-4c1d-9a60-174000000001";
export const RECRUITS = "/graduate/recruits";
export const TYPES: { value: LabPostType; label: string }[] = [{ value: "RECRUIT", label: "모집" }, { value: "PROMOTION", label: "홍보" }];
export const TARGETS: { value: LabTarget; label: string }[] = [
  { value: "UNDERGRADUATE", label: "학부연구생" }, { value: "MASTER", label: "석사" }, { value: "DOCTOR", label: "박사" },
];
/** 마감일이 없는 모집은 상시 모집이다. 상태는 서버가 서울 날짜로 정한다 */
export const stateLabel = (post: LabPost) =>
  post.state === null ? "홍보" : post.state === "NOT_YET" ? "모집 전" : post.state === "CLOSED" ? "마감" : post.endsOn ? "모집 중" : "상시 모집";
export const targetLabel = (targets: LabTarget[]) => TARGETS.filter((it) => targets.includes(it.value)).map((it) => it.label).join(", ");
export const recruitPeriod = (post: LabPost) => periodLabel(post.startsOn, post.endsOn) || "상시 모집";
