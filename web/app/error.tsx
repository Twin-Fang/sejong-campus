"use client";

import { Button } from "@/components/Button";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";

/** 화면을 그리다 난 오류. */
export default function ErrorPage({ retry }: { retry: () => void }) {
  return (
    <main>
      <StateScreen
        art="crash" title="화면을 보여 드리지 못했어요" desc="다시 시도하거나 홈에서 시작해 보세요."
        // eslint-disable-next-line @next/next/no-html-link-for-pages -- Link는 홈에서 난 오류를 풀지 못한다(주소가 그대로라서). 새로 읽는다
        main={<a href="/" className={`${ui.btn} ${ui.main}`}>홈으로 가기</a>}
        links={<Button variant="link" onClick={retry}>다시 시도하기</Button>}
      />
    </main>
  );
}
