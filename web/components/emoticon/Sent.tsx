/* eslint-disable @next/next/no-img-element -- 파일 서버가 주는 그림이라 Next 이미지 서버를 거치지 않는다 */
import Link from "next/link";
import type { Emoticon, SentEmoticon } from "@/lib/api";
import { EMOTICONS } from "@/lib/emoticon";
import s from "./emoticon.module.css";

/** 채팅에 보이는 크기의 그림 */
export const Picture = ({ emoticon: { name, url } }: { emoticon: Pick<Emoticon, "name" | "url"> }) => <span className={s.sent}><img src={url} alt={`${name} 이모티콘`} width={150} height={150} draggable={false} /></span>;

/** 메시지로 보낸 이모티콘. 누르면 그 묶음이 열린다. home은 묶음 화면이 있는 곳이다 */
export function Sent({ emoticon, home = EMOTICONS }: { emoticon: SentEmoticon; home?: string }) {
  if (!emoticon.url) return <span className={s.gone}>지금은 볼 수 없는 이모티콘이에요</span>;
  return <Link href={`${home}/${emoticon.packId}`} className={s.sentLink} draggable={false}><Picture emoticon={emoticon} /></Link>;
}
