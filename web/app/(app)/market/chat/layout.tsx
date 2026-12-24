import Link from "next/link";
import { ChatFrame } from "@/components/chat/ChatFrame";
import ui from "@/components/ui.module.css";
import { MARKET_CHAT } from "../service";

// 방을 바꿔도 왼쪽 목록은 그대로 있다
export default function MarketChatLayout({ children }: { children: React.ReactNode }) {
  return (
    <ChatFrame home={MARKET_CHAT} empty={<><h2>거래하면서 나눈 이야기가 여기에 모여요</h2><p>마음에 드는 물건을 찾아 말을 걸어 보세요.</p><Link href="/market" className={ui.btn}>새로 올라온 글 보기</Link></>}>
      {children}
    </ChatFrame>
  );
}
