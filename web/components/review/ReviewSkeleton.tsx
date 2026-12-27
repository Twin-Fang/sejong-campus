import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import c from "./courseReview.module.css";
import { ReviewTop } from "./ReviewTop";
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
      <ReviewTop>{title}</ReviewTop>
      <Waiting><CourseRowsSkeleton /></Waiting>
    </div>
  );
}

/** 한 강의의 강의평 */
export function CourseReviewsSkeleton() {
  return (
    <div className={s.page} aria-busy="true">
      <ReviewTop><Skeleton w="8em" /></ReviewTop>
      <Waiting>
        <ul className={c.reviews}>
          {THREE.map((i) => <li key={i}><div className={c.item}><Skeleton w="5em" h="10px" /><small><Skeleton w="7em" /></small><p><Skeleton /><Skeleton w="70%" /></p></div></li>)}
        </ul>
      </Waiting>
    </div>
  );
}
