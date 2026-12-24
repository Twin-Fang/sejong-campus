import type { ReactNode } from "react";
import { BackLink } from "@/components/BackLink";
import m from "@/components/market/market.module.css";
import { FactsSkeleton, Skeleton, THREE, Waiting } from "@/components/Skeleton";
import c from "./community.module.css";

/** 글 하나를 읽는 화면. top은 제목 위의 사진, facts는 이름표와 값이 나란한 줄 수다 */
export function PostSkeleton({ top, facts }: { top?: ReactNode; facts: number }) {
  return (
    <div className={c.post} aria-busy="true">
      <BackLink className={`${c.back} hit`} />
      <Waiting>
        {top}
        <p className={c.board}><Skeleton w="4em" /></p>
        <h1><Skeleton w="70%" /></h1>
        <p className={c.author}><Skeleton w="12em" /></p>
        <FactsSkeleton className={m.facts} count={facts} />
        <p className={c.content}><Skeleton /><Skeleton /><Skeleton w="60%" /></p>
      </Waiting>
    </div>
  );
}

/** 올린 글을 고치는 화면 */
export function FormSkeleton() {
  return (
    <div className={c.form} aria-busy="true">
      <BackLink className={`${c.back} hit`} />
      <Waiting>
        <h1><Skeleton w="7em" /></h1>
        <div className={m.form}>
          {THREE.map((i) => <label key={i} className={m.area}><Skeleton w="5em" /><Skeleton h="52px" style={{ marginTop: 8 }} /></label>)}
          <label className={m.area}><Skeleton w="5em" /><Skeleton h="150px" style={{ marginTop: 8 }} /></label>
        </div>
      </Waiting>
    </div>
  );
}
