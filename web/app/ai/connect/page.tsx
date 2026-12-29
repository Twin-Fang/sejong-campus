import type { Metadata } from "next";
import { Suspense } from "react";
import { Connect } from "./Connect";

export const metadata: Metadata = { title: "AI 연결 - 세종캠퍼스", robots: { index: false } };

/** 외부 AI 앱의 연결을 허용한다. 주소에 연결 요청이 들어 있어 머리줄과 이용 통계(ScreenAnalytics)를 두지 않는다 */
export default function AiConnectPage() {
  return <Suspense><Connect /></Suspense>;
}
