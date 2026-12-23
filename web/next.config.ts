import type { NextConfig } from "next";

// 고정 응답은 개발용이다. 운영 빌드에 켜진 채 나가지 않게 막는다.
if (process.env.NODE_ENV === "production" && process.env.NEXT_PUBLIC_MOCK === "1") {
  throw new Error("NEXT_PUBLIC_MOCK=1 로는 운영 빌드를 만들 수 없어요. 고정 응답은 개발에서만 써요.");
}

const nextConfig: NextConfig = {
  output: "standalone",
};
export default nextConfig;
