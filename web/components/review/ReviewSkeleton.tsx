import { BackLink } from "@/components/BackLink";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import s from "./review.module.css";

const ROWS = [...THREE, 3, 4];

/** 강의평과 족보의 목록 줄. tail은 오른쪽 끝의 별점이나 종류다 */
export function CourseRowsSkeleton({ lines = 1, tail }: { lines?: number; tail?: string }) {
  return (
    <ul className={s.list} inert>
      {ROWS.map((i) => (
        <li key={i}>
          <div className={s.course}>
            <span><b><Skeleton w="55%" /></b>{Array.from({ length: lines }, (_, n) => <small key={n}><Skeleton w={n ? "60%" : "40%"} /></small>)}</span>
            {tail ? <Skeleton w={tail} /> : null}
          </div>
        </li>
      ))}
    </ul>
  );
}

/** 들은 과목을 고르는 화면 */
export function CoursePickSkeleton({ title }: { title: string }) {
  return (
    <div className={s.page} aria-busy="true">
      <BackLink className={`${s.back} hit`} />
      <h1>{title}</h1>
      <Waiting><CourseRowsSkeleton /></Waiting>
    </div>
  );
}

/** 한 강의의 강의평 */
export function CourseReviewsSkeleton() {
  return (
    <div className={s.page} aria-busy="true">
      <BackLink className={`${s.back} hit`} />
      <Waiting>
        <h1><Skeleton w="60%" /><small><Skeleton w="6em" /></small></h1>
        <p className={s.count}><Skeleton w="5em" /></p>
        <ul className={s.list}>
          {THREE.map((i) => <li key={i}><span className={s.stars}><Skeleton w="7em" h="1em" /></span><p className={s.facts}><Skeleton w="11em" /></p><p className={s.content}><Skeleton /><Skeleton w="70%" /></p></li>)}
        </ul>
      </Waiting>
    </div>
  );
}
