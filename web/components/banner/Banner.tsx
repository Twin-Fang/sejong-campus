import type { AvatarCode, BannerArt, BannerItem } from "@/lib/api";
import s from "./banner.module.css";

export const BANNER_ARTS: Record<BannerArt, { label: string; characters: AvatarCode[] }> = {
  PINK: { label: "분홍 바탕의 S와 J", characters: ["S", "J"] }, YELLOW: { label: "노란 바탕의 G와 S와 N", characters: ["G", "S", "N"] },
  BLUE: { label: "파란 바탕의 G와 E", characters: ["G", "E"] }, PURPLE: { label: "보라 바탕의 O와 N", characters: ["O", "N"] },
};
/** 배너 하나의 바탕. 링크와 관리자의 미리 보기가 같은 모양을 쓴다 */
export const bannerProps = ({ art, imageUrl }: Pick<BannerItem, "art" | "imageUrl">) => ({ className: s.banner, "data-art": art, "data-photo": imageUrl ? "" : undefined });

/** 배너의 글과 그림. 그림은 글을 꾸밀 뿐이라 읽지 않는다 */
export function BannerFace({ banner: { smallText, title, art, imageUrl } }: { banner: Pick<BannerItem, "smallText" | "title" | "art" | "imageUrl"> }) {
  return (
    <>
      <span className={s.text}>{smallText ? <small>{smallText}</small> : null}<strong>{title}</strong></span>
      {/* eslint-disable @next/next/no-img-element */}
      {imageUrl ? <img className={s.photo} src={imageUrl} alt="" /> : <span className={s.art}>{BANNER_ARTS[art].characters.map((it) => <img key={it} src={`/avatars/${it}.webp`} width={64} height={64} alt="" />)}</span>}
      {/* eslint-enable @next/next/no-img-element */}
    </>
  );
}
