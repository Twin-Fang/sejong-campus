import { Footer } from "@/components/Footer";
import { Header } from "@/components/Header";
import { pageClass, TabBar } from "@/components/Nav";
import { MeGate } from "@/lib/me";

// 머리줄, 화면, 바닥줄, 아래 탭(760px 이하). 홈은 로그인하지 않아도 보이고 나머지는 로그인 화면으로 간다(MeGate).
export default function AppLayout({ children }: { children: React.ReactNode }) {
  return (
    <MeGate>
      <Header />
      <main className={pageClass}>{children}</main>
      <Footer />
      <TabBar />
    </MeGate>
  );
}
