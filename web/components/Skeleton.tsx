import { skeleton } from "@seed-design/css/recipes/skeleton";
import s from "./Skeleton.module.css";

/** 몇 건이 올지 모르는 목록은 세 줄만 그린다 */
export const THREE = [0, 1, 2];

/** 서버에서 올 것의 자리를 채우는 덩어리(빛이 지나감). 실제 글자가 들어갈 태그 안에 두면 줄 높이와 글자 크기를 따라간다. */
export function Skeleton({ w = "100%", h = ".8em", radius = "8", style }: { w?: string; h?: string; radius?: "8" | "16" | "full"; style?: React.CSSProperties }) {
  return <span className={`${skeleton({ radius })} ${s.bar}`} style={{ width: w, height: h, ...style }} aria-hidden="true" />;
}
