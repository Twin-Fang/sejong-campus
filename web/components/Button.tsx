import type { ButtonHTMLAttributes } from "react";
import s from "./ui.module.css";

type Variant = "neutral" | "main" | "danger" | "link";
const CLASS: Record<Variant, string> = {
  neutral: s.btn,
  main: `${s.btn} ${s.main}`,
  danger: `${s.btn} ${s.danger}`,
  link: `${s.btn} ${s.link}`,
};

export function Button({ variant = "neutral", type = "button", className, ...rest }: ButtonHTMLAttributes<HTMLButtonElement> & { variant?: Variant }) {
  return <button type={type} className={className ? `${CLASS[variant]} ${className}` : CLASS[variant]} {...rest} />;
}
