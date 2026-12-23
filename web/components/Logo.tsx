import s from "./ui.module.css";

/** 파비콘과 같은 표시: 점 다섯 개로 그린 흰 C. */
export function Logo({ size = 28 }: { size?: number }) {
  return (
    <svg className={s.logo} viewBox="0 0 64 64" width={size} height={size} aria-hidden="true">
      <rect width="64" height="64" rx="15" />
      <path d="M44.7 19.3A18 18 0 1 0 44.7 44.7" />
      <circle cx="44.7" cy="19.3" r="5.5" /><circle cx="25.8" cy="15.1" r="5.5" /><circle cx="14" cy="32" r="5.5" />
      <circle cx="25.8" cy="48.9" r="5.5" /><circle cx="44.7" cy="44.7" r="5.5" />
    </svg>
  );
}
