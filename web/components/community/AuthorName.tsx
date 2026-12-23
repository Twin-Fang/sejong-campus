import Link from "next/link";
import s from "./community.module.css";

/** 글쓴이 이름. 이름과 프로필을 모두 공개한 학생이면 누르면 프로필로 간다. */
export function AuthorName({ name, profileId }: { name: string | null; profileId: string | null }) {
  return profileId ? <Link className={s.profile} href={`/members/${profileId}`}>{name}</Link> : name;
}
