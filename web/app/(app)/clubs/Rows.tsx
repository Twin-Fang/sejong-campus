import Link from "next/link";
import type { ReactNode } from "react";
import type { ClubEvent, ClubNotice, ClubPoll } from "@/lib/api";
import { eventState, eventTime, pollEnd, pollWaits } from "@/lib/club";
import { ago } from "@/lib/community";
import s from "./clubs.module.css";

/** 눌러서 여는 한 줄. state는 제목 아래의 굵은 글이고, todo면 대표색이다 */
export const Row = ({ href, title, about, state, todo, lead }: { href: string; title: string; about?: ReactNode; state?: string; todo?: boolean; lead?: ReactNode }) => (
  <li><Link href={href} className={s.club}>{lead}<span><strong>{title}</strong>{about ? <small>{about}</small> : null}{state ? <em className={todo ? s.hot : undefined}>{state}</em> : null}</span></Link></li>
);

const base = (clubId: string) => `/clubs/${encodeURIComponent(clubId)}`;

export const NoticeRow = ({ clubId, notice: it }: { clubId: string; notice: ClubNotice }) => (
  <Row href={`${base(clubId)}/notices/${it.id}`} title={it.title} about={[ago(it.createdAt), it.total === null ? "" : `${it.total}명 중 ${it.readCount}명이 읽었어요`].filter(Boolean).join(" · ")} state={it.read ? undefined : "새 공지"} todo />
);

export function EventRow({ clubId, event: it }: { clubId: string; event: ClubEvent }) {
  const { label, todo } = eventState(it);
  return <Row href={`${base(clubId)}/events/${it.id}`} title={it.name} about={[eventTime(it), it.place, it.clubs.length > 1 || it.status !== "HOST" ? `${it.clubs[0].name}에서 열어요` : ""].filter(Boolean).join(" · ")} state={label} todo={todo} />;
}

export const PollRow = ({ clubId, poll: it }: { clubId: string; poll: ClubPoll }) => (
  <Row href={`${base(clubId)}/polls/${it.id}`} title={it.question} about={`${pollEnd(it)} · ${it.total}명 중 ${it.answered}명이 답했어요`} state={pollWaits(it) ? "투표에 답해 주세요" : undefined} todo />
);
