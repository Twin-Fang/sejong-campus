"use client";

import Link from "next/link";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import ui from "@/components/ui.module.css";
import p from "./SectionFailed.module.css";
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

/** 화면 전체를 받아 오지 못했다. 설명에는 서버가 알려 준 까닭을 그대로 보인다. */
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

type SectionProps = { message: string; /** 없으면 화면을 새로 연다 */ onRetry?: () => void; /** 둘레 여백과 글자 크기를 바꿀 때 쓴다 */ className?: string; /** 버튼이 자리를 가득 채운다 */ wide?: boolean };

/** 화면의 한 구역만 받아 오지 못했다. 그 자리에 무엇을 왜 못 받았는지와 다시 시도하기를 보인다. */
export function SectionFailed({ message, onRetry = () => location.reload(), className = "", wide }: SectionProps) {
  return (
    <div className={`${p.part} ${wide ? p.wide : ""} ${className}`} role="alert">
      <p>{message}</p>
      <Button onClick={onRetry}>다시 시도하기</Button>
    </div>
  );
}
