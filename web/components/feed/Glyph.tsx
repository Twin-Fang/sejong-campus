import type { ReactNode } from "react";

// 피드와 스토리의 아이콘. 다른 화면의 Icon보다 크고 가늘게 24 칸을 채운다
const GLYPHS = {
  heart: <path d="M12 21 3.7 12.7a5.4 5.4 0 0 1 0-7.6 5.3 5.3 0 0 1 7.5 0l.8.9.8-.9a5.3 5.3 0 0 1 7.5 0 5.4 5.4 0 0 1 0 7.6Z" />,
  comment: <path d="M20.2 16.6A9.4 9.4 0 1 0 16.6 20.2L21.4 21.4Z" />,
  bookmark: <path d="M19.5 21 12 13.8 4.5 21V3h15Z" />,
  more: <path strokeWidth="3" d="M6 12v.01M12 12v.01M18 12v.01" />,
  plus: <path d="M12 3.5v17M3.5 12h17" />,
  back: <path d="M15.5 3.5 7.5 12l8 8.5" />,
  close: <path strokeWidth="2.6" d="m3.5 3.5 17 17M20.5 3.5l-17 17" />,
  pause: <path fill="currentColor" strokeWidth="1" d="M4 2.5h5v19H4ZM15 2.5h5v19h-5Z" />,
  play: <path fill="currentColor" d="M5 3v18l15-9Z" />,
} satisfies Record<string, ReactNode>;

export function Glyph({ name, size = 24 }: { name: keyof typeof GLYPHS; size?: number }) {
  return <svg viewBox="0 0 24 24" width={size} height={size} fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" style={{ display: "block", flex: "none" }} aria-hidden="true">{GLYPHS[name]}</svg>;
}
