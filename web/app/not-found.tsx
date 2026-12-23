import Link from "next/link";
import { Icon } from "@/components/Icon";
import ui from "@/components/ui.module.css";
import s from "./(app)/account.module.css";

/** 없는 주소. 로그인 확인(MeGate) 밖이라 머리줄과 아래 탭 없이 홈으로 가는 길만 둔다. */
export default function NotFound() {
  return (
    <main className={s.page}>
      <div className={s.empty}>
        <span className={s.ic}><Icon name="search" /></span>
        <h1>화면을 찾지 못했어요</h1>
        <p className={s.sub}>주소를 다시 확인하거나 홈에서 시작해 보세요.</p>
        <div className={s.bottom}>
          <Link href="/" className={`${ui.btn} ${ui.main}`}>홈으로 가기</Link>
        </div>
      </div>
    </main>
  );
}
