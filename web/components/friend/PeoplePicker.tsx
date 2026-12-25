"use client";

import Link from "next/link";
import { useCallback, useState, type ReactNode } from "react";
import { Segment } from "@/components/Segment";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getMeetCandidates, getTeamCandidates, type MeetCandidates, type TeamCandidate, type TeamCandidates } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";
import { PersonRow } from "./PersonRow";
import s from "./friend.module.css";

const TABS = [{ value: "FRIEND", label: "친구" }, { value: "COURSE", label: "과목 채팅방" }, { value: "TEAM", label: "팀 채팅방" }] as const;
const STATE: Partial<Record<TeamCandidate["state"], string>> = { JOINED: "함께 있어요", LEFT: "초대 링크로 들어올 수 있어요" };

/** 팀 채팅방이나 약속에 부를 학생 고르기. 친구와, 과목 채팅방에 함께 있는 학생이 나온다. 약속에는 팀 채팅방 학생도 부른다. children은 아래에 붙는 버튼이다 */
export function PeoplePicker({ roomId, meetId, picked, onChange, children }: { /** 이미 있는 방에 부를 때 */ roomId?: string; /** 약속에 부를 때 */ meetId?: string; picked: TeamCandidate[]; onChange: (picked: TeamCandidate[]) => void; children: ReactNode }) {
  const { value, error, retry } = useLoad<TeamCandidates & Partial<MeetCandidates>>(useCallback(() => (meetId ? getMeetCandidates(meetId) : getTeamCandidates(roomId)), [meetId, roomId]));
  const [tab, setTab] = useState<(typeof TABS)[number]["value"]>("FRIEND"), [query, setQuery] = useState("");
  const ids = new Set(picked.map((it) => it.memberId));
  const toggle = (person: TeamCandidate) => onChange(ids.has(person.memberId) ? picked.filter((it) => it.memberId !== person.memberId) : [...picked, person]);
  const list = (people: TeamCandidate[]) => (
    <ul className={s.people}>
      {people.filter((it) => it.name.includes(query.trim())).map((it) => (
        <li key={it.memberId}><label><PersonRow person={it}>{STATE[it.state] ? <small>{STATE[it.state]}</small> : <input type="checkbox" checked={ids.has(it.memberId)} onChange={() => toggle(it)} />}</PersonRow></label></li>
      ))}
    </ul>
  );
  const groups = tab === "COURSE" ? value?.courses.map((it) => ({ title: `${it.name} · ${it.section}분반`, members: it.members })) : value?.teams?.map((it) => ({ title: it.name, members: it.members }));
  const everyone = value ? (tab === "FRIEND" ? value.friends : (groups ?? []).flatMap((it) => it.members)) : [];
  return (
    <>
      <div className={s.tabs}><Segment label="부를 학생이 있는 곳" options={meetId ? TABS : TABS.slice(0, 2)} value={tab} onChange={setTab} /></div>
      {error ? <SectionFailed message={`부를 수 있는 학생을 불러오지 못했어요. ${error}`} onRetry={retry} />
        : !value ? <Waiting>{THREE.map((i) => <div key={i} className={s.person}><Skeleton w="48px" h="48px" radius="16" /><span><strong><Skeleton w="30%" /></strong><small><Skeleton w="50%" /></small></span></div>)}</Waiting>
        : !everyone.length ? tab === "FRIEND" ? <p className={s.note}>친구를 추가하면 여기에서 바로 부를 수 있어요. <Link href="/friends" className={`${ui.btn} ${ui.link}`}>친구 추가하기</Link></p> : <p className={s.note}>{tab === "COURSE" ? "과목" : "팀"} 채팅방에 함께 있는 학생이 여기에 보여요.</p>
        : (
          <>
            <div className={s.find} style={{ margin: "16px 0 8px" }}><input type="search" aria-label="이름" placeholder="이름으로 찾아보세요" value={query} onChange={(e) => setQuery(e.target.value)} /></div>
            {tab === "FRIEND" ? list(value.friends) : groups?.map((it, i) => <section key={i}><h2 className={s.course}>{it.title}</h2>{list(it.members)}</section>)}
          </>
        )}
      {children ? <div className={s.dock}>{children}</div> : null}
    </>
  );
}
