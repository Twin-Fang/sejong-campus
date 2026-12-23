"use client";

import { isDark } from "@/lib/theme";
import ErrorPage from "./error";
import "./globals.css";

/** 맨 바깥 틀(layout.tsx)에서 난 오류. 틀을 통째로 갈아 끼우므로 html과 전역 스타일을 직접 둔다. */
export default function GlobalError() {
  // 틀이 바뀌면 theme.js가 정한 속성이 지워져서 여기서 다시 적는다
  const dark = typeof document !== "undefined" && isDark();
  return (
    <html lang="ko" data-seed-color-mode={dark ? "dark-only" : "light-only"}>
      <body>
        <title>세종캠퍼스</title>
        {/* 틀 안에서 다시 그리면 색 설정을 잃어 새로 읽는다 */}
        <ErrorPage retry={() => location.reload()} />
      </body>
    </html>
  );
}
