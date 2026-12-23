"use client";

import Link from "next/link";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import ui from "@/components/ui.module.css";
import { StateScreen } from "./StateScreen";

const HOME = <Link href="/" className={`${ui.btn} ${ui.link}`}>홈으로 가기</Link>;

/** 주소는 맞는 모양인데 가리키는 것이 없다. */
export function Missing({ title }: { title: string }) {
  const goBack = useGoBack();
  return (
    <StateScreen
      tabs art="gone" title={title} desc="주소가 바뀌었을 수 있어요. 홈에서 궁금한 것을 물어보세요."
      main={<Link href="/" className={`${ui.btn} ${ui.main}`}>홈으로 가기</Link>}
      links={<Button variant="link" onClick={goBack}>뒤로 가기</Button>}
    />
  );
}

/** 서버에서 받아 오지 못했다. 설명에는 서버가 알려 준 까닭을 그대로 보인다. */
export function LoadFailed({ title, desc }: { title: string; desc: string }) {
  const goBack = useGoBack();
  return (
    <StateScreen
      tabs art="fail" title={title} desc={desc}
      main={<Button variant="main" onClick={() => location.reload()}>다시 시도하기</Button>}
      links={<><Button variant="link" onClick={goBack}>뒤로 가기</Button>{HOME}</>}
    />
  );
}
