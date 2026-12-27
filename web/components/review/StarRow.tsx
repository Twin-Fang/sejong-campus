import s from "./courseReview.module.css";

const STAR = "M5 0 6.35 3.35 10 3.7 7.25 6.1 8.1 9.7 5 7.75 1.9 9.7 2.75 6.1 0 3.7 3.65 3.35Z", PITCH = 12;

/** 별 다섯 개. size는 별 하나의 크기다. 점수는 화면 낭독기만 읽는다. */
export const StarRow = ({ value, size = 10 }: { value: number; size?: number }) => (
  <svg className={s.stars} width={size * 5.8} height={size} viewBox="0 0 58 10" role="img" aria-label={`${value}점`}>
    {Array.from({ length: 5 }, (_, i) => <path key={i} d={STAR} transform={`translate(${i * PITCH})`} data-on={i < Math.round(value) ? "" : undefined} />)}
  </svg>
);
/** 별점을 고르는 별 하나 */
export const Star = ({ size }: { size: number }) => <svg className={s.star} width={size} height={size} viewBox="0 0 10 10" aria-hidden="true"><path d={STAR} /></svg>;
