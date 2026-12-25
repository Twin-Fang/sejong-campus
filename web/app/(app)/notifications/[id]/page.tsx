"use client";

import Link from "next/link";
import { use, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { receivedAt } from "@/components/notifications/NotificationList";
import s from "@/components/notifications/notifications.module.css";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getInboxItem } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { INBOX, markRead } from "@/lib/inbox";
import { leftLabel } from "@/lib/notice";
import { localDate } from "@/lib/saves";

type Detail = Awaited<ReturnType<typeof getInboxItem>>;

/** 공지 여러 개를 묶은 알림과 그 공지들. 열면 읽음이 된다 */
export default function NotificationPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const [found, setFound] = useState<Detail | null>(null), [error, setError] = useState<unknown>(null);
  useEffect(() => {
    let alive = true;
    getInboxItem(id).then((detail) => {
      if (alive) setFound(detail);
      if (!detail.notification.read) markRead(id);
    }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [id]);
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="알림을 찾지 못했어요" />;
  if (error) return <LoadFailed title="알림을 불러오지 못했어요" desc={reasonOf(error)} />;
  const today = localDate();
  return (
    <article className={s.page}>
      <BackLink className={`${c.back} hit`} label="알림" home={INBOX} />
      {found ? (
        <>
          <h1>{found.notification.title}</h1>
          <p className={s.body}>{found.notification.body}</p>
          <small className={s.when}>{receivedAt(found.notification.createdAt)}</small>
          <ul className={s.notices}>
            {found.notices.map((n) => (
              <li key={n.id}>
                <Link href={`/notices/${n.id}`}>
                  <strong>{n.title}</strong><small>{n.organization}</small>
                  {n.applyEnd || n.status !== "CURRENT" ? <em data-off={n.status === "CURRENT" ? undefined : ""}>{leftLabel(n.applyEnd, today, n.status)}</em> : null}
                </Link>
              </li>
            ))}
          </ul>
        </>
      ) : (
        <Waiting>
          <h1><Skeleton w="60%" /></h1>
          <p className={s.body}><Skeleton w="90%" /></p>
          <ul className={s.notices}>{THREE.map((i) => <li key={i}><a><strong><Skeleton w="80%" /></strong><small><Skeleton w="35%" /></small></a></li>)}</ul>
        </Waiting>
      )}
    </article>
  );
}
