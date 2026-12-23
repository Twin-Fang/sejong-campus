import { photoSrc } from "@/lib/api";
import { Icon } from "./Icon";
import s from "./profilePhoto.module.css";

/** 둥근 프로필 사진. 사진이 없으면 사람 아이콘을 보인다. */
export function ProfilePhoto({ url, size }: { url: string | null; size: number }) {
  return (
    <span className={s.photo} style={{ width: size, height: size }}>
      {/* 로그인 쿠키가 있어야 받을 수 있어서 next/image의 서버 최적화를 거치지 않는다 */}
      {/* eslint-disable-next-line @next/next/no-img-element */}
      {url ? <img src={photoSrc(url)} width={size} height={size} alt="프로필 사진" /> : <Icon name="person" size={size / 2} />}
    </span>
  );
}
