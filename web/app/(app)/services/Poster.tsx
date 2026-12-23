import type { Showcase } from "@/lib/api";
import { inkOn } from "@/lib/showcase";
import s from "./services.module.css";

/** 색 바탕에 올린 이미지, 이미지가 없으면 이름을 적는다 */
export function Poster({ showcase: { name, color, image }, className }: { showcase: Pick<Showcase, "name" | "color" | "image">; className?: string }) {
  return (
    <div className={className ? `${s.poster} ${className}` : s.poster} data-image={image ? "" : undefined} style={{ background: color, color: inkOn(color) }} aria-hidden={!image}>
      {/* eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */}
      {image ? <img src={image.url} alt={`${name} 소개 이미지`} /> : name}
    </div>
  );
}
