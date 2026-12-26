import s from "./official.module.css";

/** 단체의 동그란 로고. 아직 없으면 이름 첫 글자를 보인다. 학생의 네모난 캐릭터와 모양으로 구별한다 */
export function OfficialLogo({ name, url, size }: { name: string; url: string | null; size: number }) {
  return (
    <span className={s.logo} style={{ width: size, height: size, fontSize: size * 0.44 }} aria-hidden="true">
      {/* eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */}
      {url ? <img src={url} alt="" /> : name[0]}
    </span>
  );
}

/** 세종캠퍼스가 확인한 단체라는 표시 */
export const OfficialMark = ({ size = 16 }: { size?: number }) => (
  <svg className={s.mark} viewBox="0 0 24 24" width={size} height={size} role="img" aria-label="공식 계정">
    <path fill="currentColor" d="m12 1.5 2.9 2.2 3.6-.2 1 3.5 3 2-1.2 3.4 1.2 3.4-3 2-1 3.5-3.6-.2L12 23.3l-2.9-2.2-3.6.2-1-3.5-3-2 1.2-3.4L1.5 9l3-2 1-3.5 3.6.2Z" />
    <path className={s.tick} d="m7.8 12.3 2.9 2.9 5.5-5.7" />
  </svg>
);
