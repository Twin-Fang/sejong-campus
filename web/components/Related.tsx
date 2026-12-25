import type { ReactNode } from "react";
import h from "./community/home/home.module.css";
import s from "./Related.module.css";

/** 화면 끝에서 관련 있는 것으로 이어 주는 구역. 보일 것이 없으면 부르는 쪽에서 구역째 그리지 않는다. 줄은 커뮤니티 첫 화면의 것을 쓴다. */
export function Related({ title, columns, children }: { title?: string; /** 넓은 화면에서 세 칸으로 놓는다 */ columns?: boolean; children: ReactNode }) {
  return <section className={`${h.home} ${s.related} ${columns ? s.columns : ""}`}>{title ? <h2>{title}</h2> : null}{children}</section>;
}
