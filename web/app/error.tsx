"use client";

import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import ui from "@/components/ui.module.css";
import s from "./(app)/account.module.css";

/** 화면을 그리다 난 오류. */
export default function ErrorPage({ retry }: { retry: () => void }) {
  return (
    <main className={s.page}>
      <div className={s.empty}>
        <span className={s.ic}><Icon name="unknown" /></span>
        <h1>화면을 보여 드리지 못했어요</h1>
        <p className={s.sub}>다시 시도하거나 홈에서 시작해 보세요.</p>
        <div className={s.bottom}>
          {/* eslint-disable-next-line @next/next/no-html-link-for-pages -- Link는 홈에서 난 오류를 풀지 못한다(주소가 그대로라서). 새로 읽는다 */}
          <a href="/" className={`${ui.btn} ${ui.main}`}>홈으로 가기</a>
          <Button variant="link" onClick={retry}>다시 시도하기</Button>
        </div>
      </div>
    </main>
  );
}
