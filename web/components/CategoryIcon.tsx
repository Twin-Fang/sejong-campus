import { interestIcon } from "@/lib/interests";

/** 분류의 색 아이콘. 꺼진 상태는 쓰는 곳에서 흑백으로 옅게 만든다. 모르는 분류는 그리지 않는다. 앱의 assets/icons/category와 같은 그림이다 */
export function CategoryIcon({ code, className = "gi" }: { code: string; className?: string }) {
  // eslint-disable-next-line @next/next/no-img-element
  return interestIcon(code) ? <img className={className} src={`/icons/category/${code.toLowerCase()}.svg`} alt="" /> : null;
}
