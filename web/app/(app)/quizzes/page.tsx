"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { MakeWithAi } from "@/components/ai/MakeWithAi";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import { Dialog } from "@/components/Dialog";
import { CodeSheet } from "@/components/game/CodeSheet";
import { Icon } from "@/components/Icon";
import { MenuIcon } from "@/components/MenuIcon";
import { Hosting } from "@/components/quiz/Hosting";
import s from "@/components/quiz/quiz.module.css";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { createQuiz, deleteQuiz, findQuizRoom, getQuiz, getQuizzes, type QuizSummary } from "@/lib/api";
import { attempt } from "@/lib/community";
import { aboutQuiz, blankQuestion, QUIZ_RESULTS, quizRoomPath, QUIZZES, TITLE_LENGTH, toBody } from "@/lib/quiz";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

const FILTERS = [{ value: "all", label: "전체" }, { value: "done", label: "다 만든 퀴즈" }, { value: "draft", label: "만드는 중" }] as const, COPY = " 복사본";

/** 퀴즈 첫 화면: 진행하던 방, 코드로 들어가기, 지난 결과, 내 퀴즈 */
export default function QuizzesPage() {
  const router = useRouter(), { value: quizzes, error, retry } = useLoad(getQuizzes), [filter, setFilter] = useState<(typeof FILTERS)[number]["value"]>("all");
  const [entering, setEntering] = useState(false), [chosen, setChosen] = useState<QuizSummary | null>(null), [deleting, setDeleting] = useState(false), [busy, setBusy] = useState(false);
  const shown = quizzes?.filter((it) => filter === "all" || (filter === "done") === it.completed), close = () => { setChosen(null); setDeleting(false); };
  async function run(action: () => Promise<unknown>) {
    setBusy(true);
    await attempt(action);
    setBusy(false);
  }
  const make = () => run(async () => router.push(`${QUIZZES}/${(await createQuiz(toBody({ title: "", questions: [blankQuestion()] }))).id}`));
  const copy = ({ id }: QuizSummary) => run(async () => {
    const { title, questions } = await getQuiz(id);
    await createQuiz({ title: title.slice(0, TITLE_LENGTH - COPY.length) + COPY, questions });
    close();
    toast("복사했어요");
    retry();
  });
  const remove = ({ id }: QuizSummary) => run(async () => {
    await deleteQuiz(id);
    close();
    toast("퀴즈를 지웠어요", "undone");
    retry();
  });
  return (
    <div className={`${s.page} ${s.docked}`} data-own-bar="">
      <BackLink className={s.back} home="/study" label="수업" />
      <div className={s.head}><h1 className={s.title}>퀴즈</h1><div className={s.dock}><Button variant="main" disabled={busy} onClick={() => void make()}>퀴즈 만들기</Button></div></div>
      <Hosting />
      <button type="button" className={s.row} onClick={() => setEntering(true)}><Icon name="door" /><span>코드로 들어가기<small>방장이 알려 준 네 글자로 바로 들어가요</small></span><Icon name="next" size={20} /></button>
      <Link href={QUIZ_RESULTS} className={s.row}><Icon name="clock" /><span>지난 결과<small>내가 만들거나 푼 퀴즈의 순위와 해설을 다시 봐요</small></span><Icon name="next" size={20} /></Link>
      <MakeWithAi className={s.row} />
      {error ? <SectionFailed message={`내 퀴즈를 불러오지 못했어요. ${error}`} onRetry={retry} />
        : !quizzes ? <Waiting>{THREE.map((it) => <div key={it} className={s.quiz}><span><Skeleton w="50%" /><small><Skeleton w="30%" /></small></span></div>)}</Waiting>
        : !quizzes.length ? <div className={s.empty}><MenuIcon name="quiz" size={72} /><h2>첫 퀴즈를 만들어 보세요</h2><p>O/X, 객관식, 단답형 문제를 섞을 수 있어요</p></div>
        : (
          <section>
            <h2>내 퀴즈</h2>
            <div className={s.tabs} role="group" aria-label="볼 퀴즈">{FILTERS.map((it) => <button key={it.value} type="button" aria-pressed={it.value === filter} onClick={() => setFilter(it.value)}>{it.label}</button>)}</div>
            {shown!.length ? (
              <ul className={s.list}>
                {shown!.map((it) => (
                  <li key={it.id} className={s.quiz}>
                    <Link href={`${QUIZZES}/${it.id}`}>{it.title || "제목 없는 퀴즈"}<small>{it.hiddenReason ? `신고로 숨겨진 퀴즈예요. 내용을 고치면 확인한 뒤 다시 쓸 수 있어요. 까닭: ${it.hiddenReason}` : aboutQuiz(it)}</small></Link>
                    {it.hiddenReason ? null : it.completed ? <Link href={`${QUIZZES}/${it.id}/open`} className={ui.btn}>방 열기</Link> : <em className={ui.state} data-on="">만드는 중</em>}
                    <button type="button" className={s.icon} aria-label={`${it.title || "제목 없는 퀴즈"} 더 보기`} onClick={() => setChosen(it)}><Icon name="more" size={20} /></button>
                  </li>
                ))}
              </ul>
            ) : <p className={s.sub}>아직 여기에 넣을 퀴즈가 없어요</p>}
          </section>
        )}
      {entering ? <CodeSheet title="방 코드를 적어 주세요" desc="방장의 화면에 있는 네 글자예요." enter={async (code) => router.push(quizRoomPath((await findQuizRoom(code)).id))} onClose={() => setEntering(false)} /> : null}
      {chosen && !deleting ? (
        <Sheet title={chosen.title || "제목 없는 퀴즈"} onClose={close}>
          <Link href={`${QUIZZES}/${chosen.id}`}>고치기</Link>
          <button type="button" disabled={busy} onClick={() => void copy(chosen)}><span>복사해서 새로 만들기<small>문제를 그대로 가져와요</small></span></button>
          <button type="button" onClick={() => setDeleting(true)}>지우기</button>
        </Sheet>
      ) : null}
      <Dialog open={deleting} onClose={close} title="퀴즈를 지울까요?" actions={<><Button onClick={close}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => chosen && void remove(chosen)}>지우기</Button></>}>{chosen?.questionCount ?? 0}문제가 함께 사라져요. 이미 만든 방의 지난 결과는 그대로 남아요.</Dialog>
    </div>
  );
}
