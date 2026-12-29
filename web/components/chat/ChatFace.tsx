import type { CSSProperties } from "react";
import { Face } from "@/components/Face";
import { Logo } from "@/components/Logo";
import type { AvatarCode, ChatRoom } from "@/lib/api";
import s from "./chat.module.css";

/** 채팅의 얼굴. 다른 화면보다 더 둥글어서, 캐릭터가 잘리지 않게 안쪽을 띄운다 */
export const ChatFace = ({ size, ...face }: Parameters<typeof Face>[0]) => <span className={s.portrait} style={{ "--size": `${size}px` } as CSSProperties}><Face {...face} size={size} /></span>;

/** 방의 얼굴. 단체 방은 다른 사람 두 명까지 겹쳐 보이고, 세종캠퍼스와의 방은 로고다 */
export function RoomFace({ room: { kind, peer, peerAvatar, peerPhotoUrl, avatars, photoUrls }, size }: { room: ChatRoom; size: number }) {
  if (kind === "SUPPORT_GROUP") return <Logo size={size} />;
  if (avatars.length < 2) return <ChatFace code={peerAvatar ?? avatars[0] ?? null} photo={peerPhotoUrl ?? photoUrls[0]} size={size} icon={peer === null ? "people" : "person"} />;
  return <span className={s.pair} style={{ width: size, height: size }}>{avatars.map((it: AvatarCode, i) => <ChatFace key={i} code={it} photo={photoUrls[i]} size={Math.round(size * .66)} />)}</span>;
}
