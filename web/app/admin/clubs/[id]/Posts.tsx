import { adminFileUrl } from "@/lib/api";
import { Deleted } from "../../members/Deleted";
import s from "../../members/members.module.css";
import { Panel, type TabProps } from "./parts";
import { PostTable } from "./PostTable";

/** 소식과, 모집 글까지 합친 지운 글 */
export function Posts({ club, reload }: TabProps) {
  const { deletedPosts } = club;
  return (
    <>
      <PostTable club={club} reload={reload} type="NEWS" empty="소식을 올리면 여기에 보여요" />
      {deletedPosts.length ? (
        <Panel title={`지운 글 ${deletedPosts.length}개`}>
          <ul className={s.list}>
            {deletedPosts.map(({ post, deletedAt }) => (
              <li key={post.id}>
                {post.type === "RECRUIT" ? "모집" : "소식"} · {post.title}<br /><small className={s.answer}>{post.content}</small>
                {post.image ? <div><a href={adminFileUrl(post.image.url)} target="_blank" rel="noopener noreferrer">이미지 보기</a></div> : null}
                <div className={s.meta}><Deleted at={deletedAt} /></div>
              </li>
            ))}
          </ul>
        </Panel>
      ) : null}
    </>
  );
}
