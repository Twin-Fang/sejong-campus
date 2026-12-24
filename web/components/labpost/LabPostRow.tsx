import Link from "next/link";
import c from "@/components/community/community.module.css";
import type { LabPost } from "@/lib/api";
import { ago } from "@/lib/community";
import { recruitPeriod, RECRUITS, stateLabel, targetLabel } from "@/lib/labpost";
import s from "./labpost.module.css";
import ui from "@/components/ui.module.css";

export function LabPostRow({ post }: { post: LabPost }) {
  return (
    <li>
      <Link href={`${RECRUITS}/${post.id}`} className={`${c.row} ${s.row}`}>
        <em className={ui.state} data-on={post.state === "OPEN" ? "" : undefined}>{stateLabel(post)}</em>
        <strong>{post.title}</strong>
        <p>{post.professorName} 교수 · {post.departments.join(", ")}</p>
        {post.researchField ? <p>{post.researchField}</p> : null}
        {post.type === "RECRUIT" ? <p>{targetLabel(post.targets)}{post.startsOn || post.endsOn ? ` · ${recruitPeriod(post)}` : ""}</p> : null}
        <span className={c.meta}><span>{post.author} · {ago(post.createdAt)}{post.commentCount ? ` · 댓글 ${post.commentCount}` : ""}</span></span>
      </Link>
    </li>
  );
}
