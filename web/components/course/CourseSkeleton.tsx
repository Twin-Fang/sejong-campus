import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import s from "./course.module.css";

/** 내 과목 화면들이 함께 쓰는 자리 */
export const CourseSkeleton = () => (
  <Waiting><div className={s.page}><h1><Skeleton w="5em" /></h1><ul className={s.rows}>{THREE.map((i) => <li key={i}><div className={s.waiting}><span><strong><Skeleton w="50%" /></strong><small><Skeleton w="30%" /></small></span></div></li>)}</ul></div></Waiting>
);
