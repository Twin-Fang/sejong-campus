import Link from "next/link";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";

/** 없는 주소. 로그인 확인(MeGate) 밖이라 머리줄과 아래 탭 없이 홈으로 가는 길만 둔다. */
export default function NotFound() {
  return (
    <main>
      <StateScreen
        art="lost" title="화면을 찾지 못했어요" desc="주소를 다시 확인하거나 홈에서 시작해 보세요."
        main={<Link href="/" className={`${ui.btn} ${ui.main}`}>홈으로 가기</Link>}
      />
    </main>
  );
}
