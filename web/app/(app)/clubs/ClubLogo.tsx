import type { UploadedImage } from "@/lib/api";
import s from "./clubs.module.css";

/** 로고. 아직 올리지 않았으면 이름 첫 글자를 보인다 */
export function ClubLogo({ name, logo, large }: { name: string; logo: Pick<UploadedImage, "url"> | null; large?: boolean }) {
  return (
    <span className={s.logo} data-large={large ? "" : undefined} aria-hidden="true">
      {/* eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */}
      {logo ? <img src={logo.url} alt="" width={64} height={64} loading="lazy" /> : name[0]}
    </span>
  );
}
