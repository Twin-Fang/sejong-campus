import type { AvatarCode, PromotionKind } from "@/lib/api";
import s from "./promotion.module.css";

const CHARACTERS: Record<PromotionKind, AvatarCode[]> = { RAFFLE: ["S", "J"], FIRST_COME: ["G", "E"], CREDIT: ["N"] };

/** 이벤트의 그림. 관리자가 올리지 않았으면 캐릭터를 보인다. 옆의 글이 같은 내용이라 읽지 않는다 */
export function Art({ kind, imageUrl, small }: { kind: PromotionKind; imageUrl: string | null; small?: boolean }) {
  return (
    <span className={small ? `${s.art} ${s.small}` : s.art} data-kind={kind} data-photo={imageUrl ? "" : undefined}>
      {/* eslint-disable-next-line @next/next/no-img-element */}
      {imageUrl ? <img src={imageUrl} alt="" /> : CHARACTERS[kind].map((it) => <img key={it} src={`/avatars/${it}.webp`} width={240} height={240} alt="" />)}
    </span>
  );
}
