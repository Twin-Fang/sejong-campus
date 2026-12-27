import Link from "next/link";
import { Icon } from "@/components/Icon";
import type { CourseReview } from "@/lib/api";
import { coursePath, termLabel } from "@/lib/courseReview";
import { StarRow } from "./StarRow";
import s from "./courseReview.module.css";

/** 최근 강의평 하나. 누르면 그 과목의 강의평으로 간다. */
export function RecentReview({ review }: { review: CourseReview }) {
  return (
    <li>
      <Link className={s.recent} href={coursePath(review.courseNumber, review.instructor)}>
        <strong>{review.courseName}</strong><span>{review.instructor} 교수님</span>
        <StarRow value={review.rating} />
        {review.term || review.likeCount ? <small>{review.term ? termLabel(review.term) : null}{review.likeCount ? <span data-on="" aria-label={`좋아요 ${review.likeCount}개`}><Icon name="heart" size={13} />{review.likeCount}</span> : null}</small> : null}
        <p>{review.content}</p>
      </Link>
    </li>
  );
}
