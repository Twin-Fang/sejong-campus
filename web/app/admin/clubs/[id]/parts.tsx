import { Button, Group, Paper, Stack } from "@mantine/core";
import type { ReactNode } from "react";
import type { AdminClub, ClubName } from "@/lib/api";
import { seoulToday } from "@/lib/club";
import s from "../../members/members.module.css";

/** 상세 페이지의 탭이 받는 값. item은 주소에 남긴, 열어 본 것 하나다 */
export type TabProps = { club: AdminClub; reload: () => Promise<void>; item: string | null; open: (item: string | null) => void };

export const Panel = ({ title, children }: { title: string; children: ReactNode }) => <Paper withBorder component="section" className={s.panel}><h2>{title}</h2>{children}</Paper>;

/** 자료를 읽는 동안과 읽지 못했을 때 */
export const Waiting = ({ error, onBack }: { error: string; onBack?: () => void }) => error
  ? <div role="alert"><p>{error}</p>{onBack ? <Button variant="default" onClick={onBack}>목록으로</Button> : null}</div>
  : <p role="status">불러오고 있어요</p>;

/** 접어 둔 이름 목록. 아무도 없으면 그리지 않는다. about은 이름 옆에 적는다(다른 동아리) */
export const Names = ({ title, people }: { title: string; people: (ClubName & { about?: string })[] }) => people.length ? (
  <details style={{ marginTop: 8 }}>
    <summary>{title} {people.length}명</summary>
    <ul className={s.list}>{people.map((it, i) => <li key={i}>{it.name}{it.about ? ` · ${it.about}` : ""}</li>)}</ul>
  </details>
) : null;

/** 읽지 않았거나 답하지 않은 사람에게 하루 한 번 다시 알린다. 기다리는 사람이 없으면 그리지 않는다 */
export function Remind({ waiting, remindedOn, busy, onRemind }: { waiting: number; remindedOn: string | null; busy: boolean; onRemind: () => void }) {
  const done = remindedOn === seoulToday();
  return waiting ? <Button variant="default" disabled={busy || done} onClick={onRemind}>{done ? "오늘 다시 알렸어요" : `${waiting}명에게 다시 알리기`}</Button> : null;
}

/** 쓰고 고치는 칸의 틀 */
export const Form = ({ title, about, submit, busy, ready, onSubmit, onClose, children }: { title: string; about?: string; submit: string; busy: boolean; ready: boolean; onSubmit: () => void; onClose: () => void; children: ReactNode }) => (
  <form onSubmit={(e) => { e.preventDefault(); if (ready) onSubmit(); }}>
    <Stack maw={560}>
      <div><h2>{title}</h2>{about ? <p>{about}</p> : null}</div>
      {children}
      <Group><Button type="submit" loading={busy} disabled={!ready}>{submit}</Button><Button variant="default" onClick={onClose}>닫기</Button></Group>
    </Stack>
  </form>
);
