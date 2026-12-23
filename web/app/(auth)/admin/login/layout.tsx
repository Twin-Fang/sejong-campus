import type { Metadata } from "next";

// 화면 틀은 (auth)의 AuthShell을 쓰고, 옆 메뉴가 있는 app/admin의 틀은 타지 않는다
export const metadata: Metadata = { title: "세종캠퍼스 관리자", robots: { index: false, follow: false } };

export default function AdminLoginLayout({ children }: { children: React.ReactNode }) {
  return children;
}
