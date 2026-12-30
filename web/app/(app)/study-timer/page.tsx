"use client";

import Link from "next/link";
import { useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { GroupBoard, MyFace, StudentBoard, Trio } from "@/components/studyTimer/Boards";
import { InApp } from "@/components/studyTimer/InApp";
import s from "@/components/studyTimer/studyTimer.module.css";
import { getStudyGroupRanking, getStudyRanking, setStudyRankingJoined, type StudyPeriod, type StudyRanking } from "@/lib/api";
import { attempt } from "@/lib/community";
import { boardsOf, FRIENDS, PERIODS, STUDY_RECORDS } from "@/lib/studyTimer";
import { useLoad } from "@/lib/useLoad";

/** 공부 순위. 위의 탭에서 기간을, 제목을 눌러 어떤 순위인지를 고른다. 참여하지 않았으면 참여를 안내한다 */
export default function StudyRankingPage() {
  const [period, setPeriod] = useState<StudyPeriod>("DAY"), [board, setBoard] = useState(FRIENDS), [choosing, setChoosing] = useState(false), [leaving, setLeaving] = useState(false), [busy, setBusy] = useState(false);
  // 학과와 학년의 이름은 학생 순위에만 온다
  const [who, setWho] = useState<Pick<StudyRanking, "myMajor" | "myGrade">>({ myMajor: null, myGrade: null });
  const { value, error, retry } = useLoad(useCallback(async () => {
    if (board.by) return { period, board, groups: await getStudyGroupRanking(period, board.by) };
    const students = await getStudyRanking(period, board.scope);
    setWho(students);
    return { period, board, students };
  }, [period, board]));
  // 다른 순위를 고르면 새로 받을 때까지 앞의 순위를 보이지 않는다
  const shown = value?.period === period && value.board === board ? value : undefined, found = value?.students ?? value?.groups;
  const boards = boardsOf(who), name = boards.find((it) => it.board.scope === board.scope && it.board.by === board.by)?.name;
  const change = async (joined: boolean) => {
    setBusy(true);
    if (await attempt(() => setStudyRankingJoined(joined))) retry();
    setBusy(false);
    setLeaving(false);
  };
  return (
    <div className={s.page} data-own-bar="">
      <BackLink className={s.back} home="/study" label="수업" />
      <div className={s.head}><h1>공부 순위</h1><Link href={STUDY_RECORDS} className={s.link}>내 기록<Icon name="next" size={16} /></Link></div>
      <InApp />
      {found && !found.joined ? (
        <>
          <div className={s.hero}><Trio /><h2>순위에 참여할까요?</h2><p className={s.sub}>이름, 학과, 학년, 학번 앞 두 자리, 공부한 시간이 순위에 보여요. 언제든 그만둘 수 있어요.</p></div>
          <Button variant="main" disabled={busy} onClick={() => void change(true)}>참여하기</Button>
        </>
      ) : (
        <>
          <div className={s.tabs} role="group" aria-label="기간">{PERIODS.map((it) => <button key={it.value} type="button" aria-pressed={it.value === period} onClick={() => setPeriod(it.value)}>{it.label}</button>)}</div>
          <h2><button type="button" className={s.choose} aria-haspopup="dialog" onClick={() => setChoosing(true)}>{name} 순위<Icon name="down" size={20} /></button></h2>
          {error ? <SectionFailed message={`순위를 불러오지 못했어요. ${error}`} onRetry={retry} />
            : !shown || !found ? <Waiting>{THREE.map((it) => <div key={it} className={s.line}><Skeleton w="36px" h="36px" /><span><Skeleton w="50%" /></span></div>)}</Waiting>
            : (
              <>
                {!found.entries.length ? (
                  <div className={s.hero}>
                    <MyFace size={112} />
                    <h2>{!shown.groups ? "첫 기록을 남겨 보세요" : shown.groups.mine ? `우리 ${board.by === "MAJOR" ? "학과를" : "학년을"} 첫 순위에 올려 보세요` : "첫 순위를 기다리고 있어요"}</h2>
                    {shown.groups ? <p className={s.sub}>{shown.groups.requiredCount}명이 공부하면 순위에 올라가요</p> : null}
                  </div>
                ) : shown.groups ? <GroupBoard ranking={shown.groups} by={board.by!} /> : <StudentBoard ranking={shown.students} friends={board.scope === "FRIEND"} />}
                <div className={s.end}><p className={s.sub}>하루는 새벽 5시에 바뀌어요</p><button type="button" className={s.link} onClick={() => setLeaving(true)}>순위 참여 그만두기</button></div>
              </>
            )}
        </>
      )}
      {choosing ? (
        <Sheet title="어떤 순위를 볼까요?" onClose={() => setChoosing(false)}>
          {boards.map((it) => { const on = it.name === name; return <button key={it.name} type="button" aria-pressed={on} onClick={() => { if (!on) setBoard(it.board); setChoosing(false); }}><span>{it.name}{it.about ? <small>{it.about}</small> : null}</span>{on ? <Icon name="check" /> : null}</button>; })}
        </Sheet>
      ) : null}
      <Dialog open={leaving} onClose={() => setLeaving(false)} title="순위 참여를 그만둘까요?" actions={<><Button onClick={() => setLeaving(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void change(false)}>그만두기</Button></>}>공부 기록은 그대로 남아요.</Dialog>
    </div>
  );
}
