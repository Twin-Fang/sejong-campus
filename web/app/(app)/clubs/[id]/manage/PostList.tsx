import Link from "next/link";
import { useState } from "react";
import { Button } from "@/components/Button";
import ui from "@/components/ui.module.css";
import { clubApi, type Club, type ClubPost, type ClubPostType } from "@/lib/api";
import { postAbout, seoulToday } from "@/lib/club";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import s from "../../clubs.module.css";
import { useConfirm } from "../../useConfirm";

const TEXTS: Record<ClubPostType, { empty: string; write: string }> = {
  RECRUIT: { empty: "모집 글을 올리면 동아리 목록 맨 위에 보여요.", write: "모집 글 쓰기" },
  NEWS: { empty: "공연, 전시, 행사를 알려 보세요.", write: "소식 쓰기" },
};

/** 운영진이 보는 모집 글이나 소식. leader(회장과 부회장)가 아니면 쓰고 지울 수 없다 */
export function PostList({ club, setClub, type, leader = true }: { club: Club; setClub: (club: Club) => void; type: ClubPostType; leader?: boolean }) {
  const [today] = useState(seoulToday), { ask, dialog } = useConfirm(), base = `/clubs/${club.id}/manage`, posts = club.posts.filter((it) => it.type === type);
  const drop = (post: ClubPost) => ask({
    title: "이 글을 지울까요?", desc: "지우면 되돌릴 수 없어요.", label: "지우기",
    run: () => attempt(async () => { await clubApi.deletePost(club.id, post.id); setClub({ ...club, posts: club.posts.filter((it) => it.id !== post.id) }); toast("글을 지웠어요"); }),
  });
  return (
    <>
      {posts.length ? (
        <ul className={s.rows}>
          {posts.map((it) => (
            <li key={it.id}>
              <div className={s.post}>
                <strong>{it.title}</strong>
                <small>{postAbout(it, today)}</small>
                {it.hidden ? <small>지금은 부원에게 보이지 않아요.</small> : null}
                <div className={s.acts} style={{ marginBottom: 0 }}>{it.applyType === "IN_APP" ? <Link href={`${base}/recruits/${it.id}`} className={ui.btn}>지원서 보기</Link> : null}<Link href={`${base}/posts/${it.id}`} className={ui.btn}>고치기</Link>{leader ? <Button onClick={() => drop(it)}>지우기</Button> : null}</div>
              </div>
            </li>
          ))}
        </ul>
      ) : <p className={s.note}>{TEXTS[type].empty}</p>}
      {leader ? <div className={s.acts}><Link href={`${base}/posts/new?type=${type}`} className={ui.btn}>{TEXTS[type].write}</Link></div> : <p className={s.note}>모집 글은 회장과 부회장이 쓰고 지울 수 있어요.</p>}
      {dialog}
    </>
  );
}
