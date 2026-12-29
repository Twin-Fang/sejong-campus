import Link from "next/link";
import { Icon } from "@/components/Icon";
import { AI_GUIDE } from "@/lib/aiConnect";

/** 퀴즈 첫 화면과 비어 있는 새 퀴즈에서 AI 연결 안내로 가는 줄 */
export function MakeWithAi({ className }: { className: string }) {
  return <Link href={AI_GUIDE} className={className}><Icon name="link" /><span>AI로 문제 만들기<small>쓰던 AI에 강의 자료를 주고 초안을 받아요</small></span><Icon name="next" size={20} /></Link>;
}
