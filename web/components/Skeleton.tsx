import { skeleton } from "@seed-design/css/recipes/skeleton";
import type { ReactNode } from "react";
import s from "./Skeleton.module.css";

/** 몇 건이 올지 모르는 목록은 세 줄만 그린다 */
export const THREE = [0, 1, 2];

/** 서버에서 올 것의 자리를 채우는 덩어리(빛이 지나감). 실제 글자가 들어갈 태그 안에 두면 줄 높이와 글자 크기를 따라간다. */
export function Skeleton({ w = "100%", h = ".8em", radius = "8", style }: { w?: string; h?: string; radius?: "8" | "16" | "full"; style?: React.CSSProperties }) {
  return <span className={`${skeleton({ radius })} ${s.bar}`} style={{ width: w, height: h, ...style }} aria-hidden="true" />;
}

/** 스켈레톤만 있는 화면을 감싼다. 화면 낭독기는 덩어리 대신 불러오고 있다는 말을 읽는다. */
export function Waiting({ children }: { children: ReactNode }) {
  return <><p className={s.status} role="status">불러오고 있어요</p><div inert>{children}</div></>;
}

/** 이름표와 값이 나란한 줄. 쓰는 화면의 dl 모양을 그대로 받는다. */
export function FactsSkeleton({ className, count }: { className: string; count: number }) {
  return <dl className={className}>{Array.from({ length: count }, (_, i) => <div key={i}><dt><Skeleton w="3.5em" /></dt><dd><Skeleton w={i % 2 ? "45%" : "65%"} /></dd></div>)}</dl>;
}
