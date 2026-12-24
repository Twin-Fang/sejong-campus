"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { Button } from "@/components/Button";
import s from "@/components/community/community.module.css";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { getCommunityNotifications, readAllNotifications, readNotification, type CommunityNotification, type PageOf } from "@/lib/api";
import { setTabDot } from "@/components/service";
import { ago, attempt, reasonOf } from "@/lib/community";
import { ACTIVITY } from "../service";

export default function ActivityPage() {
  const [found, setFound] = useState<PageOf<CommunityNotification> | null>(null), [error, setError] = useState(""), [pages, setPages] = useState(1);
  useEffect(() => { getCommunityNotifications(0).then(setFound, (err) => setError(reasonOf(err))); }, []);
  if (error) return <LoadFailed title="알림을 불러오지 못했어요" desc={error} />;
  const rows = found?.content ?? [];
  const more = () => attempt(async () => {
    const next = await getCommunityNotifications(pages);
    setFound({ ...next, content: [...rows, ...next.content.filter((n) => !rows.some((r) => r.id === n.id))] });
    setPages(pages + 1);
  });
  async function readAll() {
    if (!(await attempt(readAllNotifications))) return;
    setTabDot(ACTIVITY, false);
    setFound((now) => now && { ...now, content: now.content.map((n) => ({ ...n, read: true })) });
  }
  return (
    <div className={s.notices}>
      <header><h1>내 활동</h1>{rows.some((n) => !n.read) ? <Button variant="link" onClick={readAll}>모두 읽기</Button> : null}</header>
      {found && !rows.length ? <p className={s.none}>내 글이나 댓글에 답이 달리면 여기에 모여요.</p> : null}
      {found ? null : <Waiting><ul>{[...THREE, 3, 4].map((i) => <li key={i}><a><strong><Skeleton w="65%" /></strong><p><Skeleton w="85%" /></p><small><Skeleton w="10em" /></small></a></li>)}</ul></Waiting>}
      <ul>
        {rows.map((n) => (
          <li key={n.id} data-new={n.read ? undefined : ""}>
            <Link href={`/community/${n.postId}`} onClick={() => { if (!n.read) void readNotification(n.id).catch(() => {}); }}>
              <strong>{n.author} 님이 {n.type === "REPLY" ? "내 댓글에 답글을" : "내 글에 댓글을"} 남겼어요</strong>
              <p>{n.content}</p>
              <small>{n.postTitle} · {ago(n.createdAt)}</small>
            </Link>
          </li>
        ))}
      </ul>
      {found && pages * 20 < found.page.totalElements ? <div className={s.more}><Button onClick={more}>알림 더 보기</Button></div> : null}
    </div>
  );
}
