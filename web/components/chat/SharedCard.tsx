import Link from "next/link";
import { Photo } from "@/components/feed/Photo";
import { OfficialLogo } from "@/components/official/OfficialLogo";
import type { ChatShared } from "@/lib/api";
import { ChatFace } from "./ChatFace";
import s from "./shared.module.css";

/** 채팅으로 보낸 피드의 글이나 스토리. 누르면 열리고, 볼 수 없으면 까닭만 보인다 */
export function SharedCard({ shared }: { shared: ChatShared }) {
  const story = shared.type === "STORY";
  if (!shared.id) return <p className={s.gone}><b>볼 수 없는 {story ? "스토리예요" : "게시물이에요"}</b>{story ? "스토리는 24시간 동안만 보여요." : "지웠거나 일부 학생에게만 보이는 글이에요."}</p>;
  const { id, memberId, name, avatar, photoUrl, official, logoUrl, photoPath, content } = shared;
  const by = <span className={s.by}>{official ? <OfficialLogo name={name} url={logoUrl} size={24} /> : <ChatFace code={avatar} photo={photoUrl} size={24} />}<b>{name}</b></span>;
  const photo = <span className={s.photo}><Photo photo={{ id, path: photoPath }} alt="" /></span>;
  return story ? (
    <div className={s.story}><p>스토리를 보냈어요</p><Link href={`/community/stories/${memberId}?story=${id}`} scroll={false} aria-label={`${name}의 스토리 보기`}>{photo}{by}</Link></div>
  ) : (
    <Link href={`/community/feed/${id}`} className={s.post} aria-label={`${name}의 게시물 보기${content ? `. ${content}` : ""}`}>{by}{photo}{content ? <span className={s.text}><b>{name}</b> {content}</span> : null}</Link>
  );
}
