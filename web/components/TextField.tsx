import type { InputHTMLAttributes, Ref } from "react";
import s from "./ui.module.css";

/** 이름표가 위에 붙은 입력칸. 이름표가 곧 입력칸의 이름이다. */
export function TextField({ label, className, ref, ...rest }: InputHTMLAttributes<HTMLInputElement> & { label: string; ref?: Ref<HTMLInputElement> }) {
  return (
    <label className={className ? `${s.field} ${className}` : s.field}>
      {label}
      <input ref={ref} {...rest} />
    </label>
  );
}
