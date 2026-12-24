"use client";

import ErrorPage from "./error";
import "./globals.css";

/** 맨 바깥 틀(layout.tsx)에서 난 오류. 틀을 통째로 갈아 끼우므로 html과 전역 스타일을 직접 둔다. */
export default function GlobalError() {
  return (
    <html lang="ko" data-seed-color-mode="light-only">
      <body>
        <title>세종캠퍼스</title>
        <ErrorPage retry={() => location.reload()} />
      </body>
    </html>
  );
}
