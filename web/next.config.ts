import type { NextConfig } from "next";

// 고정 응답은 개발용이다. 운영 빌드에 켜진 채 나가지 않게 막는다.
if (process.env.NODE_ENV === "production" && process.env.NEXT_PUBLIC_MOCK === "1") {
  throw new Error("NEXT_PUBLIC_MOCK=1 로는 운영 빌드를 만들 수 없어요. 고정 응답은 개발에서만 써요.");
}

const nextConfig: NextConfig = {
  output: "standalone",
  // 동아리 목록이 찾기로 옮겨 가기 전의 주소. 고른 분과와 구분은 그대로 따라간다
  redirects: async () => ["d", "k"].map((key) => ({ source: "/clubs", has: [{ type: "query" as const, key }], destination: "/clubs/find", permanent: false })),
};
export default nextConfig;
