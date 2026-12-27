"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import { SaveButton } from "@/components/SaveButton";
import { FactsSkeleton, Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { NewsFacts } from "@/components/studentNews/NewsFacts";
import { Posters } from "@/components/studentNews/Posters";
import { ReportSheet } from "@/components/studentNews/ReportSheet";
import s from "@/components/studentNews/studentNews.module.css";
import ui from "@/components/ui.module.css";
import { ApiError, createTodo, getStudentNews, getTodoDay, setStudentNewsSave, type StudentNews } from "@/lib/api";
import { attempt } from "@/lib/community";
import { hasStarted, hostRole, kindLabel, MY_NEWS, NEWS_LIST } from "@/lib/studentNews";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { seoulDate } from "@/lib/when";

const save = async (id: string, saved: boolean) => { await setStudentNewsSave(id, saved); };

/** 하기 전이면 시작하는 날에, 하고 있으면 끝나는 날에 첫 분류로 넣는다 */
async function addTodo(news: StudentNews) {
  const date = seoulDate(hasStarted(news) ? news.endsAt : news.startsAt), { categories: [first] } = await getTodoDay(date);
  await createTodo({ content: news.title, categoryId: first.id, date, repeatDays: [] });
}

function Detail({ news }: { news: StudentNews }) {
  const router = useRouter(), [step, setStep] = useState<"menu" | "report" | null>(null), [reported, setReported] = useState(news.reported), [added, setAdded] = useState(false), [busy, setBusy] = useState(false);
  async function add() {
    setBusy(true);
    if (await attempt(() => addTodo(news))) { setAdded(true); toast("할 일에 넣었어요"); }
    setBusy(false);
  }
  const mine = `${MY_NEWS}/${news.id}`;
  return (
    <div className={s.page}>
      <div className={s.top}>
        <BackLink className={`${c.back} hit`} home={NEWS_LIST} />
        <span className={s.phoneOnly}><button type="button" className={c.iconButton} aria-label="더 보기" onClick={() => setStep("menu")}><Icon name="more" size={20} /></button></span>
      </div>
      <div className={s.one}>
        <Posters news={news} />
        <div>
          <p className={s.kind}>{kindLabel(news.kind)}</p>
          <div className={s.title}><h1>{news.title}</h1><SaveButton documentId={news.id} initial={news.saved} change={save} /></div>
          <NewsFacts news={news} host={news.host} />
          <p className={s.text}>{news.description}</p>
          <div className={s.acts}>
            <Button variant="danger" className={s.todo} disabled={busy || added || news.ended} onClick={() => void add()}>{news.ended ? "끝난 소식이에요" : added ? "할 일에 넣었어요" : "할 일에 넣기"}</Button>
            {news.linkUrl ? <a href={news.linkUrl} target="_blank" rel="noopener noreferrer nofollow" className={ui.btn}><Icon name="link" size={18} />링크 열기</a> : null}
            {news.mine ? <Link href={mine} className={`${ui.btn} ${s.wideOnly}`}>고치거나 내리기</Link> : <Button className={s.wideOnly} disabled={reported} onClick={() => setStep("report")}>{reported ? "신고한 소식이에요" : "신고하기"}</Button>}
          </div>
          {news.host.club || news.host.group || news.host.member ? <p className={s.source}>{hostRole(news.host)}{news.host.member ? "이" : "가"} 올린 소식이에요. 학교 공지와는 달라요.</p> : null}
        </div>
      </div>
      {step === "menu" ? (
        <Sheet key="menu" title="무엇을 할까요?" onClose={() => setStep(null)}>
          {news.mine ? <button type="button" onClick={() => router.push(mine)}>고치거나 내리기</button> : <button type="button" disabled={reported} onClick={() => setStep("report")}>{reported ? "신고한 소식이에요" : "신고하기"}</button>}
        </Sheet>
      ) : null}
      {step === "report" ? <ReportSheet id={news.id} onClose={() => setStep(null)} onDone={() => { setReported(true); setStep(null); }} /> : null}
    </div>
  );
}

export default function StudentNewsPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { value, error, failure } = useLoad(useCallback(() => getStudentNews(id), [id]));
  if (failure instanceof ApiError && (failure.status === 404 || failure.status === 400)) return <Missing title="소식을 찾지 못했어요" />;
  if (error) return <LoadFailed title="소식을 불러오지 못했어요" desc={error} />;
  if (!value) return <Waiting><div className={s.page}><div className={s.top} /><div className={s.one}><div className={s.posters}><div className={s.poster} /></div><div><h1><Skeleton w="70%" /></h1><FactsSkeleton className={s.facts} count={2} /></div></div></div></Waiting>;
  return <Detail news={value} />;
}
