import type { NextConfig } from "next";

// 고정 응답은 개발용이다. 운영 빌드에 켜진 채 나가지 않게 막는다.
if (process.env.NODE_ENV === "production" && process.env.NEXT_PUBLIC_MOCK === "1") {
  throw new Error("NEXT_PUBLIC_MOCK=1 로는 운영 빌드를 만들 수 없어요. 고정 응답은 개발에서만 써요.");
}

const isDev = process.env.NODE_ENV === "development";
const API = process.env.NEXT_PUBLIC_API_BASE_URL || (isDev ? "http://localhost:8080" : "https://api.sejong-campus.chuseok22.com");
const TOSS = "https://*.tosspayments.com";
const GA = "https://*.google-analytics.com https://*.analytics.google.com https://www.googletagmanager.com";
// 화면을 미리 만들어 두어 요청마다 바뀌는 nonce를 쓸 수 없다. 그래서 Next가 넣는 인라인 스크립트를 허용한다
const CSP = [
  "default-src 'self'",
  `script-src 'self' 'unsafe-inline' ${TOSS} https://www.googletagmanager.com${isDev ? " 'unsafe-eval'" : ""}`,
  "style-src 'self' 'unsafe-inline'",
  `img-src 'self' data: blob: ${API} ${GA}`,
  "font-src 'self' data:",
  `connect-src 'self' ${API} ${API.replace(/^http/, "ws")} ${TOSS} ${GA}${isDev ? " ws:" : ""}`,
  // 채팅이 연결을 지키는 신호를 blob으로 만든 워커에서 보낸다
  "worker-src 'self' blob:",
  `frame-src ${TOSS}`,
  `form-action 'self' ${TOSS}`,
  "frame-ancestors 'none'",
  "object-src 'none'",
  "base-uri 'self'",
].join("; ");

const nextConfig: NextConfig = {
  output: "standalone",
  headers: async () => [{
    source: "/:path*",
    headers: [
      { key: "Content-Security-Policy", value: CSP },
      { key: "X-Frame-Options", value: "DENY" },
      { key: "X-Content-Type-Options", value: "nosniff" },
      { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
    ],
  }, {
    // 초대 링크를 앱으로 여는 확인 파일. 확장자가 없어 형식을 직접 알려야 한다
    source: "/.well-known/apple-app-site-association",
    headers: [{ key: "Content-Type", value: "application/json" }],
  }],
  // 화면을 탭으로 나누기 전의 주소. 고른 조건은 그대로 따라간다
  redirects: async () => [
    ...["d", "k"].map((key) => ({ source: "/clubs", has: [{ type: "query" as const, key }], destination: "/clubs/find", permanent: false })),
    ...["board", "q"].map((key) => ({ source: "/community", has: [{ type: "query" as const, key }], destination: "/community/boards", permanent: false })),
    { source: "/community/notifications", destination: "/community/mine", permanent: false },
  ],
};
export default nextConfig;
