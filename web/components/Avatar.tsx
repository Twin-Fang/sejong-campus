import type { AvatarCode } from "@/lib/api";
import s from "./avatar.module.css";

/** 프로필 캐릭터. 원으로 자르면 N, E, 정문이 잘려서 둥근 사각형으로 보인다. */
export function Avatar({ code, size }: { code: AvatarCode; size: number }) {
  // eslint-disable-next-line @next/next/no-img-element -- 화면 크기에 맞춰 줄여 둔 정적 그림이다
  return <img className={s.avatar} src={`/avatars/${code}.webp`} width={size} height={size} alt={`${code === "GATE" ? "정문" : code} 캐릭터`} />;
}
