import type { ReactNode } from "react";

// 피드와 스토리의 아이콘. 다른 화면의 Icon보다 크고 가늘게 24 칸을 채운다
const GLYPHS = {
  heart: <path d="M12 21 3.7 12.7a5.4 5.4 0 0 1 0-7.6 5.3 5.3 0 0 1 7.5 0l.8.9.8-.9a5.3 5.3 0 0 1 7.5 0 5.4 5.4 0 0 1 0 7.6Z" />,
  comment: <path d="M20.2 16.6A9.4 9.4 0 1 0 16.6 20.2L21.4 21.4Z" />,
  plane: <path d="M4.2 3.5h15.6a1.4 1.4 0 0 1 1.2 2.1l-7.9 14.2a1.4 1.4 0 0 1-2.6-.4L8.9 11.3 3.2 5.9a1.4 1.4 0 0 1 1-2.4ZM8.9 11.3l6-3.5" />,
  share: <path d="M12 15.5V3M7.5 7 12 2.8 16.5 7M6 11H4.5v10h15V11H18" />,
  check: <path d="m4 12.5 5.5 5.5L20 6.5" />,
  bookmark: <path d="M19.5 21 12 13.8 4.5 21V3h15Z" />,
  more: <path strokeWidth="3" d="M6 12v.01M12 12v.01M18 12v.01" />,
  plus: <path d="M12 3.5v17M3.5 12h17" />,
  back: <path d="M15.5 3.5 7.5 12l8 8.5" />,
  arrow: <path d="M21 12H3M10 5l-7 7 7 7" />,
  // 올리기: 비율, 확대, 여러 장, 사진 고르기
  ratio: <path d="M14 4h6v6M10 20H4v-6" />,
  zoom: <path d="M10.5 3a7.5 7.5 0 1 0 0 15a7.5 7.5 0 1 0 0-15M16 16l5 5M10.5 7.5v6M7.5 10.5h6" />,
  stack: <path d="M7 3h9a4 4 0 0 1 4 4v9M4 7h10a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2Z" />,
  photos: <path strokeWidth=".5" d="M9 4.5 3 5a1.6 1.6 0 0 0-1.5 1.7l.6 8A1.6 1.6 0 0 0 3.8 16.2l5.7-.4M2 13.5l2.8-2.9 2.2 2.2 2-2.3M5 8.3v.01M11 7.5h9.5A1.7 1.7 0 0 1 22.2 9.2v9a1.7 1.7 0 0 1-1.7 1.7H11a1.7 1.7 0 0 1-1.7-1.7v-9A1.7 1.7 0 0 1 11 7.5ZM9.5 17l3.5-3.5 3 3 2-2 4 4M18.5 11v.01M15.5 7l-.3-1.2A1.6 1.6 0 0 0 13.5 4.2L9 4.5" />,
  // 프로필의 사진과 소개
  grid: <path fill="currentColor" stroke="none" d="M3 3h5v5H3zM9.5 3h5v5h-5zM16 3h5v5h-5zM3 9.5h5v5H3zM9.5 9.5h5v5h-5zM16 9.5h5v5h-5zM3 16h5v5H3zM9.5 16h5v5h-5zM16 16h5v5h-5z" />,
  card: <path d="M8 4H6a3 3 0 0 0-3 3v11a3 3 0 0 0 3 3h12a3 3 0 0 0 3-3V7a3 3 0 0 0-3-3h-2l-4-2.5ZM12 8a3 3 0 1 0 0 6a3 3 0 1 0 0-6M6.5 20.5a5.5 5.5 0 0 1 11 0" />,
  // 스토리 꾸미기
  sticker: <path d="M21 13V7.5A4.5 4.5 0 0 0 16.5 3h-9A4.5 4.5 0 0 0 3 7.5v9A4.5 4.5 0 0 0 7.5 21H13ZM21 13h-4a4 4 0 0 0-4 4v4M8.5 9v1M15 9v1M8 14c1 1 2 1.5 3 1.600" />,
  sparkle: <path fill="currentColor" strokeWidth="1" d="M9 7.5c.7 3.600 1.700 4.700 5.5 5.5-3.800.8-4.800 1.900-5.5 5.5-.7-3.600-1.700-4.700-5.5-5.5 3.800-.8 4.800-1.900 5.5-5.5ZM17.5 2.5c.4 2.200 1.100 2.900 3.5 3.5-2.400.6-3.100 1.300-3.5 3.5-.4-2.200-1.100-2.900-3.5-3.5 2.400-.6 3.100-1.300 3.5-3.5ZM18 15c.3 1.5.8 2 2.5 2.5-1.700.5-2.200 1-2.5 2.5-.3-1.5-.8-2-2.5-2.5 1.700-.5 2.200-1 2.5-2.5Z" />,
  scribble: <path d="M4 17.5c3-4 6.5-10.5 9-9.5s-4 7.5-1.5 8.5 5.5-6 7.5-5-1.5 5 .5 5.5M13 8c1.5-2 4-4 6-3.5" />,
  download: <path d="M12 3v12.5M7 11l5 5 5-5M4 20.5h16" />,
  fill: <path d="M4 4h16v16H4ZM4 14 14 4M4 20 20 4M10 20 20 10" />,
  up: <path d="m5 15 7-7 7 7" />,
  down: <path d="m5 9 7 7 7-7" />,
  bin: <path d="M4 6.5h16M9 6V3.5h6V6M6 6.5 7 21h10l1-14.5M10 10.5v6.5M14 10.5v6.5" />,
  center: <path d="M3 5h18M6 12h12M9 19h6" />,
  left: <path d="M3 5h18M3 12h12M3 19h8" />,
  right: <path d="M3 5h18M9 12h12M13 19h8" />,
  dropper: <path d="m13 7 4 4M15 9l3.5-3.5a2.100 2.100 0 0 0-3-3L12 6M12.5 8 4.5 16 4 20l4-.5 8-8" />,
  pen: <path fill="currentColor" d="M12 4 8.5 13v7h7v-7Z" />,
  arrowUp: <path d="M12 20V4.5M6 10l6-6 6 6" />,
  marker: <path fill="currentColor" d="m9.5 9 5-3.5V11M8 13h8v7H8ZM9.5 11h5" />,
  neon: <path d="M12 11v9M12 4v.01M7.5 6v.01M16.5 6v.01M5.5 10.5v.01M18.5 10.5v.01M6.5 15v.01M17.5 15v.01" />,
  eraser: <path d="M8 4h8v16H8ZM8 12h8M10 16h4" />,
  picture: <path d="M7 3h10a4 4 0 0 1 4 4v10a4 4 0 0 1-4 4H7a4 4 0 0 1-4-4V7a4 4 0 0 1 4-4ZM3.5 17 9 11.5l4 4 3-2.5 4.5 4M15.5 8v.01" />,
  frame: <path d="M4 3h16v18H4ZM7.5 6.5h9v9h-9Z" />,
  clock: <path d="M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M12 7.5V12l3 2" />,
  at: <path d="M16 8v5.5a2.7 2.7 0 0 0 5.4 0V12a9.4 9.4 0 1 0-3.700 7.500M12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8" />,
  bars: <path d="M4 6h9M4 12h16M4 18h6" />,
  ask: <path d="M12 3a9 9 0 0 0-7.700 13.600L3.500 21l4.500-1A9 9 0 1 0 12 3ZM9.500 9.700a2.500 2.500 0 1 1 3.700 2.200c-.8.4-1.200.9-1.200 1.700M12 16.500v.01" />,
  link: <path d="M10 14a4.500 4.500 0 0 0 6.500.3l3-3a4.500 4.500 0 0 0-6.400-6.400l-1.200 1.200M14 10a4.500 4.500 0 0 0-6.500-.3l-3 3a4.500 4.500 0 0 0 6.400 6.400l1.200-1.200" />,
  day: <path d="M4 5h16v15.5H4ZM4 10h16M8.5 2.5v4M15.5 2.5v4" />,
  close: <path d="m3.5 3.5 17 17M20.5 3.5l-17 17" />,
  pause: <path fill="currentColor" strokeWidth="1" d="M4 2.5h5v19H4ZM15 2.5h5v19h-5Z" />,
  play: <path fill="currentColor" d="M5 3v18l15-9Z" />,
} satisfies Record<string, ReactNode>;

/** 작을수록 선을 조금 굵게 그린다 */
export function Glyph({ name, size = 24 }: { name: keyof typeof GLYPHS; size?: number }) {
  return <svg viewBox="0 0 24 24" width={size} height={size} preserveAspectRatio="xMidYMid slice" fill="none" stroke="currentColor" strokeWidth={size < 20 ? 2.6 : 2} strokeLinecap="round" strokeLinejoin="round" style={{ display: "block", flex: "none" }} aria-hidden="true">{GLYPHS[name]}</svg>;
}
