import type { AvatarCode } from "@/lib/api";
import s from "./ui.module.css";

/** 서비스 표시: 앱과 같은 캐릭터 그림. 기본은 정문. */
export function Logo({ size = 36, code = "GATE" }: { size?: number; code?: AvatarCode }) {
  // eslint-disable-next-line @next/next/no-img-element -- 화면 크기에 맞춰 줄여 둔 정적 그림이다
  return <img className={s.logo} src={`/avatars/${code}.webp`} width={size} height={size} alt="" />;
}
