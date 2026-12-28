import type { AvatarCode } from "@/lib/api";
import { Avatar } from "./Avatar";
import s from "./avatar.module.css";
import { Icon, type IconName } from "./Icon";

/** 캐릭터. 익명이거나 탈퇴해서 캐릭터가 없으면 그림(icon)으로 자리를 채운다 */
export const Face = ({ code, photo, size, icon = "person" }: { code: AvatarCode | null; photo: string | null | undefined; size: number; icon?: IconName }) =>
  code ? <Avatar code={code} photo={photo ?? null} size={size} /> : <span className={s.face} style={{ width: size, height: size }}><Icon name={icon} size={size / 2} /></span>;
