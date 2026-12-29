import type { Metadata, Viewport } from "next";
import { Toaster } from "@/components/Toaster";
import "./globals.css";

export const metadata: Metadata = {
  // 링크 미리보기 이미지 주소는 절대 주소여야 해서 운영 주소를 적는다
  metadataBase: new URL("https://www.sejong-campus.chuseok22.com"),
  title: "세종캠퍼스",
  description: "세종대 생활에 필요한 모든 것, 세종캠퍼스 하나로",
};
export const viewport: Viewport = { width: "device-width", initialScale: 1, viewportFit: "cover" };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="ko" data-seed-color-mode="light-only">
      <body>
        {children}
        <Toaster />
      </body>
    </html>
  );
}
