import Link from "next/link";
import { Icon } from "@/components/Icon";
import { readEcampusPost, type EcampusPost } from "@/lib/api";
import { COURSES, postedLabel } from "@/lib/ecampus";

/** 과목의 공지나 자료 한 줄. 여기에서 볼 수 없는 자료는 집현캠퍼스에서 새 창으로 연다 */
export function PostRow({ post }: { post: EcampusPost }) {
  const when = postedLabel(post.postedOn);
  const inside = (
    <>
      <span><strong>{post.title}{post.unread ? <i role="img" aria-label=", 새 글" /> : null}</strong><small>{[when, post.readable ? "" : "집현캠퍼스에서 열기"].filter(Boolean).join(" · ")}</small></span>
      <Icon name="next" size={20} />
    </>
  );
  // 읽었다고 알리지 못해도 여는 데는 지장이 없다
  return post.readable ? <Link href={`${COURSES}/${post.courseId}/posts/${post.id}`}>{inside}</Link>
    : <a href={post.url} target="_blank" rel="noopener noreferrer" onClick={() => { readEcampusPost(post.id).catch(() => {}); }}>{inside}</a>;
}
