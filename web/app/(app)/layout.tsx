import { Suspense } from "react";
import { ChatLive } from "@/components/chat/ChatLive";
import { Footer } from "@/components/Footer";
import { Header } from "@/components/Header";
import { pageClass, TabBar } from "@/components/Nav";
import { ScreenAnalytics } from "@/components/ScreenAnalytics";
import { ScreenMemory } from "@/components/ScreenMemory";
import { ServiceMove } from "@/components/ServiceMove";
import { ShareBar } from "@/components/ShareBar";
import { MeGate } from "@/lib/me";

// 머리줄, 화면, 바닥줄, 아래 탭(760px 이하). 서비스 주소에서는 머리줄과 아래 탭이 그 서비스의 것으로 바뀐다. 홈은 로그인하지 않아도 보이고 나머지는 로그인 화면으로 간다(MeGate).
export default function AppLayout({ children }: { children: React.ReactNode }) {
  return (
    <MeGate>
      <Header />
      <main className={pageClass}><ShareBar />{children}</main>
      <Footer />
      <TabBar />
      <Suspense><ServiceMove /></Suspense>
      <ChatLive />
      <ScreenMemory />
      <ScreenAnalytics />
    </MeGate>
  );
}
