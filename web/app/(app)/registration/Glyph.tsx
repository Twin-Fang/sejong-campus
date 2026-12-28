import type { ReactNode } from "react";

// 학사정보시스템의 가는 선 아이콘. 우리 아이콘(components/Icon)과 모양이 달라 이 화면에서만 쓴다
const PATHS = {
  star: <path d="M8 1.6l1.9 4.2 4.5.5-3.4 3 1 4.5L8 11.5l-4 2.3 1-4.5-3.4-3 4.5-.5z" />,
  search: <><circle cx="6.6" cy="6.6" r="4.4" /><path d="M10 10l4.4 4.4" /></>,
  look: <><circle cx="7" cy="7" r="5" /><path d="M10.8 10.8L14 14" /></>,
  write: <path d="M13.5 8v5.5h-11v-11H8M6 10l.6-2.4L13 1.4" />,
  back: <path d="M14 8H3M7.5 3.5L3 8l4.5 4.5" />,
  down: <path d="M2.5 5L8 10.5 13.5 5" />,
  up: <path d="M2.5 11L8 5.5 13.5 11" />,
  right: <path d="M5 3.5L10 8l-5 4.5" />,
  minus: <path d="M3 8h10" />,
  plus: <path d="M2 8h12M8 2v12" />,
  close: <path d="M2 2l12 12M14 2L2 14" />,
  home: <path d="M1.5 7.5L8 1.5l6.5 6V15h-13zM6 15v-4h4v4" />,
  out: <path d="M6 2H2v12h4M6 8h9M11.5 4.5L15 8l-3.5 3.5" />,
  top: <path d="M2 1.5h12M8 15V5M3.5 9L8 4.5 12.5 9" />,
  calendar: <path d="M1.5 3h13v11.5h-13zM1.5 6.5h13M4.5 1v3M11.5 1v3M4 9h1.5M7.3 9h1.5M10.5 9H12M4 12h1.5M7.3 12h1.5M10.5 12H12" />,
} satisfies Record<string, ReactNode>;

export function Glyph({ name, size, stroke = 1.5, className }: { name: keyof typeof PATHS; size: number; stroke?: number; className?: string }) {
  return <svg className={className} width={size} height={size} viewBox="0 0 16 16" fill="none" stroke="currentColor" strokeWidth={stroke} aria-hidden="true">{PATHS[name]}</svg>;
}
