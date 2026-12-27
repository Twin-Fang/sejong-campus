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
  close: <path d="m3.5 3.5 17 17M20.5 3.5l-17 17" />,
  pause: <path fill="currentColor" strokeWidth="1" d="M4 2.5h5v19H4ZM15 2.5h5v19h-5Z" />,
  play: <path fill="currentColor" d="M5 3v18l15-9Z" />,
} satisfies Record<string, ReactNode>;

/** 작을수록 선을 조금 굵게 그린다 */
export function Glyph({ name, size = 24 }: { name: keyof typeof GLYPHS; size?: number }) {
  return <svg viewBox="0 0 24 24" width={size} height={size} preserveAspectRatio="xMidYMid slice" fill="none" stroke="currentColor" strokeWidth={size < 20 ? 2.6 : 2} strokeLinecap="round" strokeLinejoin="round" style={{ display: "block", flex: "none" }} aria-hidden="true">{GLYPHS[name]}</svg>;
}
