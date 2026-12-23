import s from "./review.module.css";

/** 별점. 글자로도 읽을 수 있게 점수를 함께 적는다. */
export function Stars({ value }: { value: number }) {
  return (
    <span className={s.stars}>
      <span aria-hidden="true">{Array.from({ length: 5 }, (_, i) => <i key={i} data-on={i < Math.round(value) ? "" : undefined}>★</i>)}</span>
      <b>{value.toFixed(value % 1 ? 1 : 0)}<span className={s.hide}>점</span></b>
    </span>
  );
}
