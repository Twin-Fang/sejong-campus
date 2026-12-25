"use client";

import Link from "next/link";
import { useCallback, useEffect, useState, type FormEvent } from "react";
import s from "@/app/(app)/account.module.css";
import { Icon, type IconName } from "@/components/Icon";
import { SectionFailed } from "@/components/state/AppStates";
import { ApiError, claimMission, enterMissionCode, getMe, openMissionLink, type Mission, type MissionBoard } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { flyCoins } from "@/lib/flyCoins";
import { useSetMe } from "@/lib/me";
import { loadMissions, setMissionBoard, useMissionBoard } from "@/lib/missions";
import { toast, toastError } from "@/lib/toast";
import c from "./missions.module.css";

const number = (n: number) => n.toLocaleString("ko-KR");
const day = (iso: string) => new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", month: "long", day: "numeric" }).format(new Date(iso));
const LATER = "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.";
const fail = (err: unknown) => toastError(err instanceof ApiError ? err.message : LATER);

const ICONS: Record<string, IconName> = { visit: "door", ask: "search", save: "bookmark", profile: "person", timetable: "calendar", review: "star", courses: "book", friend: "people", feed: "photo", board: "board", chat: "talk", club: "flag" };
// 아직 하지 않은 미션을 하러 갈 곳. #으로 시작하면 내 정보의 탭이다
const GO: Record<string, string> = { ask: "/search", save: "/#open", profile: "#profile", timetable: "#time", review: "/reviews/write", courses: "/courses", friend: "/friends", feed: "/community", board: "/community/boards", chat: "/chat", club: "/clubs" };

type Actions = { busy: boolean; claim: (id: string | null, from: DOMRect) => void; reload: () => Promise<void> };

/** 크레딧 탭의 미션: 연속 출석, 오늘의 미션, 처음 한 번, 이벤트. 받을 수 있는 것은 "받기"를 눌러야 들어온다. */
export function MissionSection() {
  const board = useMissionBoard(), setMe = useSetMe();
  const [busy, setBusy] = useState(false);
  const [failed, setFailed] = useState("");
  const reload = useCallback(() => loadMissions().then(() => setFailed(""), (err) => setFailed(reasonOf(err))), []);
  useEffect(() => { void reload(); }, [reload]);

  async function claim(id: string | null, from: DOMRect) {
    setBusy(true);
    try {
      const { amount, board: next } = await claimMission(id);
      if (amount) await flyCoins(from);
      setMissionBoard(next);
      toast(amount ? `${number(amount)} 크레딧을 받았어요.` : "이미 받았거나 끝난 미션이에요.", amount ? "done" : "undone");
      // 남은 크레딧과 받고 쓴 내역을 다시 받는다
      const me = await getMe();
      if (me) setMe(me);
    } catch (err) {
      fail(err);
    } finally {
      setBusy(false);
    }
  }

  if (!board) {
    return failed ? <section className={s.sec}><h2>오늘의 미션</h2><SectionFailed message={`미션을 불러오지 못했어요. ${failed}`} onRetry={() => void reload()} /></section> : null;
  }
  const actions = { busy, claim: (id: string | null, from: DOMRect) => void claim(id, from), reload };
  const readyCount = [board.daily, board.once, board.events, board.streak.milestones].flat().filter((it) => it.state === "READY").length;
  const running = board.events.filter((it) => it.state !== "ENDED" && it.state !== "SOLD_OUT").length;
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
      <List title="이벤트" note={running ? `${running}개 진행 중` : ""} missions={board.events} actions={actions} />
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
  const { id, title, description, amount, state, method, endsAt } = mission;
  const [open, setOpen] = useState(false);
  const detail = [description, endsAt && state !== "ENDED" ? `${day(endsAt)}까지` : "", `+${number(amount)}`].filter(Boolean).join(" · ");
  return (
    <li data-state={state}>
      <Icon name={method === "LINK" ? "flag" : method === "CODE" ? "grid" : ICONS[id] ?? "star"} size={28} />
      <div><b>{title}</b><small>{detail}</small></div>
      <Act mission={mission} actions={actions} open={open} toggle={() => setOpen(!open)} />
      {open && state === "TODO" ? <CodeForm id={id} reload={actions.reload} /> : null}
    </li>
  );
}

function Act({ mission: { id, state, method, url }, actions, open, toggle }: { mission: Mission; actions: Actions; open: boolean; toggle: () => void }) {
  if (state === "CLAIMED") return <span className={c.done}><Icon name="check" size={18} />받았어요</span>;
  if (state === "ENDED") return <span className={c.done}>끝났어요</span>;
  if (state === "SOLD_OUT") return <span className={c.done}>마감됐어요</span>;
  if (state === "READY") {
    return <button type="button" className={c.act} data-ready disabled={actions.busy} onClick={(e) => actions.claim(id, e.currentTarget.getBoundingClientRect())}>받기</button>;
  }
  if (method === "CODE") return <button type="button" className={c.act} aria-expanded={open} onClick={toggle}>코드 넣기</button>;
  if (method === "LINK") {
    // 새 창이 막히지 않게 a로 열고, 열었다는 것만 서버에 남긴다
    return <a className={c.act} href={url ?? undefined} target="_blank" rel="noopener noreferrer" onClick={() => void openMissionLink(id).then(actions.reload, fail)}>링크 열기</a>;
  }
  const to = GO[id];
  if (!to) return <span />;
  // next/link는 #만 바뀌면 hashchange를 내지 않아 a를 쓴다
  return to.startsWith("#") ? <a className={c.act} href={to}>하러 가기</a> : <Link className={c.act} href={to}>하러 가기</Link>;
}

function CodeForm({ id, reload }: { id: string; reload: () => Promise<void> }) {
  const [code, setCode] = useState("");
  const [busy, setBusy] = useState(false);

  async function submit(e: FormEvent) {
    e.preventDefault();
    if (!code.trim()) return toastError("코드를 적어 주세요.");
    setBusy(true);
    try {
      await enterMissionCode(id, code.trim());
      toast("확인했어요. 받기를 눌러 주세요.");
      await reload();
    } catch (err) {
      fail(err);
    } finally {
      setBusy(false);
    }
  }
  return (
    <form className={c.code} onSubmit={(e) => void submit(e)}>
      <input aria-label="행사 코드" placeholder="현장에서 받은 코드" autoComplete="off" maxLength={20} value={code} onChange={(e) => setCode(e.target.value)} />
      <button type="submit" className={c.act} data-ready disabled={busy}>넣기</button>
    </form>
  );
}
