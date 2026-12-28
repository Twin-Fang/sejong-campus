import { Avatar } from "@/components/Avatar";
import { Icon } from "@/components/Icon";
import type { FeedMember, Uploader } from "@/lib/api";
import { OfficialLogo, OfficialMark } from "./OfficialLogo";
import s from "./official.module.css";

/** 피드에 올린 학생의 캐릭터나 단체의 로고 */
export const AuthorFace = ({ author, size }: { author: FeedMember; size: number }) => (author.official ? <OfficialLogo name={author.name} url={author.official.logoUrl} size={size} /> : <Avatar code={author.avatar} photo={author.photoUrl} size={size} />);

export const AuthorName = ({ author }: { author: FeedMember }) => (author.official ? <span className={s.name}><span>{author.name}</span><OfficialMark /></span> : author.name);

/** 단체 이름으로 실제로 올린 학생. 서버가 같은 단체를 맡은 학생에게만 준다. 줄이 짧은 댓글에는 누가 남겼는지만 적는다 */
export function UploadedBy({ uploader, comment = false }: { uploader: Uploader | null; comment?: boolean }) {
  return uploader ? <p className={s.by}><Icon name="lock" size={16} />{uploader.me ? "내가" : `${uploader.name} 님이`} {comment ? "남겼어요" : "올렸어요 · 다른 학생에게는 보이지 않아요"}</p> : null;
}
