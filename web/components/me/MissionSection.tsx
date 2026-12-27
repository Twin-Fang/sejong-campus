"use client";

import Link from "next/link";
import { useCallback, useEffect, useState } from "react";
import s from "@/app/(app)/account.module.css";
import { Icon, type IconName } from "@/components/Icon";
import { SectionFailed } from "@/components/state/AppStates";
import { getPromotions, type Mission, type MissionBoard } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { loadMissions, useMissionBoard } from "@/lib/missions";
import { PROMOTIONS } from "@/lib/promotion";
import { useLoad } from "@/lib/useLoad";
import { useMissionClaim } from "@/lib/useMissionClaim";
import c from "./missions.module.css";

const number = (n: number) => n.toLocaleString("ko-KR");

const ICONS: Record<string, IconName> = { visit: "door", ask: "search", save: "bookmark", profile: "person", timetable: "calendar", review: "star", courses: "book", friend: "people", feed: "photo", board: "board", chat: "talk", club: "flag" };
// 아직 하지 않은 미션을 하러 갈 곳. #으로 시작하면 내 정보의 탭이다
const GO: Record<string, string> = { ask: "/search", save: "/#open", profile: "#profile", timetable: "#time", review: "/reviews/write", courses: "/courses", friend: "/friends", feed: "/community", board: "/community/boards", chat: "/chat", club: "/clubs" };

type Actions = { busy: boolean; claim: (id: string | null, from: DOMRect) => void };

/** 크레딧 탭의 미션: 연속 출석, 오늘의 미션, 처음 한 번, 이벤트로 가는 줄. 받을 수 있는 것은 "받기"를 눌러야 들어온다. */
export function MissionSection() {
  const board = useMissionBoard(), { busy, claim } = useMissionClaim();
  const [failed, setFailed] = useState("");
  const reload = useCallback(() => loadMissions().then(() => setFailed(""), (err) => setFailed(reasonOf(err))), []);
  useEffect(() => { void reload(); }, [reload]);

  if (!board) {
    return failed ? <section className={s.sec}><h2>오늘의 미션</h2><SectionFailed message={`미션을 불러오지 못했어요. ${failed}`} onRetry={() => void reload()} /></section> : null;
  }
  const actions = { busy, claim: (id: string | null, from: DOMRect) => void claim(id, from) };
  const readyCount = [board.daily, board.once, board.events, board.streak.milestones].flat().filter((it) => it.state === "READY").length;
  return (
    <>
      <Streak streak={board.streak} />
      {board.claimable ? (
        <button type="button" className={c.all} disabled={busy} onClick={(e) => actions.claim(null, e.currentTarget.getBoundingClientRect())}>
          {number(board.claimable)} 크레딧 {readyCount > 1 ? "한 번에 " : ""}받기
        </button>
      ) : null}
      <List title="오늘의 미션" note="밤 12시에 새로 열려요" missions={board.daily} actions={actions} />
      <List title="처음 한 번" note="한 번만 받아요" missions={board.once} actions={actions} />
      <PromotionLink />
    </>
  );
}

function Streak({ streak: { days, cycleDay, milestones } }: { streak: MissionBoard["streak"] }) {
  const ready = milestones.some((it) => it.state === "READY");
  const next = milestones.find((it) => it.day > cycleDay);
  const first = Math.max(1, cycleDay - 4);
  return (
    <section className={s.sec}>
      <h2 className={c.head}>연속 출석<small>{days}일째</small></h2>
      <p className={c.note}>
        {ready ? `${cycleDay}일을 채웠어요. 보상을 받아 보세요.`
          : next ? <>{next.day - cycleDay}일 더 들어오면 <b>{number(next.amount)} 크레딧</b>을 받아요.</>
          : "내일도 들어오면 연속 출석이 이어져요."}
      </p>
      <ol className={c.week} aria-label={`연속 출석 ${days}일째`}>
        {Array.from({ length: 7 }, (_, i) => first + i).map((d) => {
          const goal = milestones.find((it) => it.day === d), on = d <= cycleDay;
          return (
            <li key={d} data-on={on ? "" : undefined} data-goal={goal ? "" : undefined} data-today={d === cycleDay ? "" : undefined}>
              <i>{on ? <Icon name="check" size={18} /> : goal ? `+${goal.amount}` : null}</i>
              {d === cycleDay ? "오늘" : `${d}일`}
            </li>
          );
        })}
      </ol>
    </section>
  );
}

function List({ title, note, missions, actions }: { title: string; note: string; missions: Mission[]; actions: Actions }) {
  if (!missions.length) return null;
  return (
    <section className={s.sec}>
      <h2 className={c.head}>{title}<small>{note}</small></h2>
      <ul className={c.rows}>{missions.map((it) => <Row key={it.id} mission={it} actions={actions} />)}</ul>
    </section>
  );
}

function Row({ mission, actions }: { mission: Mission; actions: Actions }) {
  const { id, title, description, amount, state } = mission;
  return (
    <li data-state={state}>
      <Icon name={ICONS[id] ?? "star"} size={28} />
      <div><b>{title}</b><small>{[description, `+${number(amount)}`].filter(Boolean).join(" · ")}</small></div>
      <Act mission={mission} actions={actions} />
    </li>
  );
}

function Act({ mission: { id, state }, actions }: { mission: Mission; actions: Actions }) {
  if (state === "CLAIMED") return <span className={c.done}><Icon name="check" size={18} />받았어요</span>;
  if (state === "READY") {
    return <button type="button" className={c.act} data-ready disabled={actions.busy} onClick={(e) => actions.claim(id, e.currentTarget.getBoundingClientRect())}>받기</button>;
  }
  const to = GO[id];
  if (!to) return <span />;
  // next/link는 #만 바뀌면 hashchange를 내지 않아 a를 쓴다
  return to.startsWith("#") ? <a className={c.act} href={to}>하러 가기</a> : <Link className={c.act} href={to}>하러 가기</Link>;
}

const loadRunning = () => getPromotions().then(({ promotions }) => promotions.filter((it) => it.stage === "NOW").length);
/** 이벤트는 이벤트 화면에 모여 있다. 수를 받지 못해도 갈 수 있게 한다 */
function PromotionLink() {
  const { value } = useLoad(loadRunning);
  return (
    <section className={s.sec}>
      <Link className={`${c.promotion} hit`} href={PROMOTIONS}><Icon name="gift" size={28} /><span><b>이벤트</b><small>{value ? `지금 ${value}개가 열려 있어요` : "추첨과 선착순 경품, 크레딧을 받아요"}</small></span><Icon name="next" size={20} /></Link>
    </section>
  );
}
