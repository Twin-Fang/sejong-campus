import type { ButtonHTMLAttributes } from "react";
import s from "./Chip.module.css";

/** 알약 모양 칩. 여러 값 중에서 고를 때는 selected를 준다. 늘어놓는 간격은 감싸는 쪽이 정한다. */
export function Chip({ selected, ...rest }: Omit<ButtonHTMLAttributes<HTMLButtonElement>, "type" | "className"> & { selected?: boolean }) {
  return <button type="button" className={s.chip} aria-pressed={selected} {...rest} />;
}
