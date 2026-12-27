"use client";

import Link from "next/link";
import { useEffect, type ReactNode } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import type { InboxItem } from "@/lib/api";
import { INBOX, loadInbox, markAllRead, markRead, useInbox, useOnReturn } from "@/lib/inbox";
import { md } from "@/lib/notice";
import { clock, seoulTime } from "@/lib/when";
import s from "./notifications.module.css";

/** 받은 때: "12월 25일 11:20" */
export const receivedAt = (iso: string) => `${md(seoulTime(iso))} ${clock(iso)}`;

// 관리자 알림의 주소(/admin)는 앱의 관리 화면이라 웹에서는 열지 않는다
const opens = (path: string) => path !== "/admin" && !path.startsWith("/admin/");

// 열 화면이 있으면 그 화면을, 공지가 여럿이면 그 공지들을 연다. 둘 다 없는 안내는 읽음으로만 바꾼다
function Row({ item }: { item: InboxItem }) {
  const inside = <><strong>{item.title}</strong><p>{item.body}</p><small>{receivedAt(item.createdAt)}</small></>;
  const read = () => { if (!item.read) markRead(item.id); };
  const href = item.path && opens(item.path) ? item.path : (item.noticeCount > 0 ? `${INBOX}/${item.id}` : null);
  return (
    <li data-new={item.read ? undefined : ""}>
      {href ? <Link href={href} onClick={read}>{inside}</Link> : item.read ? <div>{inside}</div> : <button type="button" onClick={read}>{inside}</button>}
    </li>
  );
}

/** 알림 화면과 작은 창이 함께 쓰는 목록. limit이 있으면 최근 것 몇 개만 보인다. failed는 받지 못했을 때 보일 것이다 */
export function NotificationList({ title, limit, failed }: { title: ReactNode; limit?: number; failed: (error: string) => ReactNode }) {
  const { items, error } = useInbox();
  useEffect(loadInbox, []);
  useOnReturn(loadInbox);
  if (!items && error) return failed(error);
  return (
    <>
      <header>{title}{items?.some((it) => !it.read) ? <Button variant="link" onClick={() => void markAllRead()}>모두 읽음</Button> : null}</header>
      {!items ? <Waiting><ul className={`${c.alerts} ${s.rows}`}>{THREE.map((i) => <li key={i}><div><strong><Skeleton w="65%" /></strong><p><Skeleton w="85%" /></p><small><Skeleton w="7em" /></small></div></li>)}</ul></Waiting>
        : items.length ? <ul className={`${c.alerts} ${s.rows}`}>{items.slice(0, limit).map((it) => <Row key={it.id} item={it} />)}</ul>
          : <p className={s.empty}>마감과 새 공지를 알려 드리면<br />여기에 30일 동안 모여요.</p>}
    </>
  );
}
